#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Automated Qt6/QML verification and behavior tests for Kontrollzentrum."""

import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")

from PyQt6.QtCore import QObject, QUrl, pyqtProperty, pyqtSignal, pyqtSlot
from PyQt6.QtGui import QGuiApplication
from PyQt6.QtQml import QQmlComponent, QQmlEngine
from PyQt6.QtQuick import QQuickItem  # registers QQuickItem metatype with PyQt6

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UI_DIR = os.path.join(REPO_ROOT, "package", "contents", "ui")
METADATA_PATH = os.path.join(REPO_ROOT, "package", "metadata.json")


class _MockDevice(QObject):
    volumeChanged = pyqtSignal()
    mutedChanged = pyqtSignal()

    def __init__(self, volume=100, muted=False):
        super().__init__()
        self._volume = volume
        self._muted = muted

    @pyqtProperty(int, notify=volumeChanged)
    def volume(self):
        return self._volume

    @volume.setter
    def volume(self, val):
        if self._volume != val:
            self._volume = val
            self.volumeChanged.emit()

    @pyqtProperty(bool, notify=mutedChanged)
    def muted(self):
        return self._muted

    @muted.setter
    def muted(self, val):
        if self._muted != val:
            self._muted = val
            self.mutedChanged.emit()


class _MockPlasmoid(QObject):
    expandedChanged = pyqtSignal()

    def __init__(self, expanded=False):
        super().__init__()
        self._expanded = expanded

    @pyqtProperty(bool, notify=expandedChanged)
    def expanded(self):
        return self._expanded

    @expanded.setter
    def expanded(self, val):
        if self._expanded != val:
            self._expanded = val
            self.expandedChanged.emit()


class KontrollzentrumTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.app = QGuiApplication.instance() or QGuiApplication(sys.argv)
        cls.engine = QQmlEngine()

    def test_metadata_valid(self):
        with open(METADATA_PATH, encoding="utf-8") as f:
            data = json.load(f)
        self.assertEqual(data["KPlugin"]["Id"], "com.dominik.kontrollzentrum")
        self.assertEqual(data["KPlugin"]["Version"], "1.1.4")

    def test_all_qml_files_compile_and_pass_qmllint(self):
        qml_files = [
            os.path.join(UI_DIR, f)
            for f in sorted(os.listdir(UI_DIR))
            if f.endswith(".qml")
        ]
        for path in qml_files:
            with self.subTest(file=os.path.basename(path)):
                comp = QQmlComponent(self.engine, QUrl.fromLocalFile(path))
                self.assertFalse(comp.isError(), [e.toString() for e in comp.errors()])

        qmllint = shutil.which("qmllint6") or "/usr/lib/qt6/bin/qmllint"
        if os.path.exists(qmllint):
            non_backend = [p for p in qml_files if os.path.basename(p) != "Backend.qml"]
            res = subprocess.run(
                [qmllint, "-I", "/usr/lib/qt6/qml"] + non_backend,
                capture_output=True, text=True, check=False,
            )
            self.assertNotIn("[unqualified]", res.stdout + res.stderr)

    def test_mac_slider_step_and_icon_contrast(self):
        comp = QQmlComponent(self.engine, QUrl.fromLocalFile(os.path.join(UI_DIR, "MacSlider.qml")))
        self.assertFalse(comp.isError(), [e.toString() for e in comp.errors()])
        slider = comp.create()
        self.assertIsInstance(slider, QQuickItem)
        self.addCleanup(slider.deleteLater)

        moves = []
        slider.moved.connect(moves.append)

        # Above 100 %: stepping up must not clamp down to 100 %
        slider.setProperty("value", 1.25)
        slider.step(0.05)
        self.assertEqual(moves, [])
        slider.step(-0.05)
        self.assertAlmostEqual(moves[-1], 1.20, places=4)

        # Icon stays in highlightedTextColor even at 0 % because fill covers the icon
        slider.setProperty("value", 0.0)
        glyph = next(
            (c for c in slider.childItems() if c.metaObject().indexOfProperty("isMask") >= 0),
            None,
        )
        self.assertIsNotNone(glyph)
        self.assertTrue(glyph.property("isMask"))
        slider.setProperty("iconMask", False)
        self.assertFalse(glyph.property("isMask"))

    def test_night_light_shell_script_preserves_prior_active_state(self):
        with tempfile.TemporaryDirectory() as tmpdir:
            cfg_file = os.path.join(tmpdir, "kwinrc")
            with open(cfg_file, "w", encoding="utf-8") as f:
                f.write("[NightColor]\nActive=true\nMode=Times\n")

            comp = QQmlComponent(self.engine, QUrl.fromLocalFile(os.path.join(UI_DIR, "Backend.qml")))
            self.assertFalse(comp.isError(), [e.toString() for e in comp.errors()])
            backend = comp.create()
            self.addCleanup(backend.deleteLater)
            # The real commands, pointed at the temporary file.
            enable_cmd, disable_cmd = (
                backend.nightLightCommand(on).replace("--file kwinrc", f"--file {cfg_file}").replace("--notify ", "")
                for on in (True, False)
            )
            self.assertIn(cfg_file, enable_cmd)
            self.assertNotIn("kwinrc ", enable_cmd.replace(cfg_file, ""))

            subprocess.run(["sh", "-c", enable_cmd], check=True)
            self.assertEqual(
                subprocess.check_output(
                    ["kreadconfig6", "--file", cfg_file, "--group", "NightColor", "--key", "Mode"],
                    text=True,
                ).strip(),
                "Constant",
            )
            self.assertEqual(
                subprocess.check_output(
                    ["kreadconfig6", "--file", cfg_file, "--group", "NightColor", "--key", "Active"],
                    text=True,
                ).strip(),
                "true",
            )

            subprocess.run(["sh", "-c", disable_cmd], check=True)
            self.assertEqual(
                subprocess.check_output(
                    ["kreadconfig6", "--file", cfg_file, "--group", "NightColor", "--key", "Mode"],
                    text=True,
                ).strip(),
                "Times",
            )
            self.assertEqual(
                subprocess.check_output(
                    ["kreadconfig6", "--file", cfg_file, "--group", "NightColor", "--key", "Active"],
                    text=True,
                ).strip(),
                "true",
            )

    def test_backend_volume_and_ui_pages_instantiate(self):
        b_comp = QQmlComponent(self.engine, QUrl.fromLocalFile(os.path.join(UI_DIR, "Backend.qml")))
        self.assertFalse(b_comp.isError(), [e.toString() for e in b_comp.errors()])
        backend = b_comp.create()
        self.addCleanup(backend.deleteLater)

        normal = backend.property("normalVolume")
        dev = _MockDevice(volume=int(round(normal * 1.3)), muted=True)
        backend.setVolume(dev, 1.1)
        self.assertEqual(dev.volume, int(round(normal * 1.1)))
        self.assertFalse(dev.muted)

        # Instantiate FullView (loads Overview) and all DetailPages with bound ComponentBehavior
        fv_comp = QQmlComponent(self.engine, QUrl.fromLocalFile(os.path.join(UI_DIR, "FullView.qml")))
        self.assertFalse(fv_comp.isError(), [e.toString() for e in fv_comp.errors()])
        plasmoid_stub = _MockPlasmoid(False)
        full_view = fv_comp.createWithInitialProperties({"backend": backend, "plasmoidItem": plasmoid_stub})
        self.assertIsNotNone(full_view)
        self.addCleanup(full_view.deleteLater)

        for page_name in ("AudioPage.qml", "BluetoothPage.qml", "WifiPage.qml", "KdeConnectPage.qml"):
            with self.subTest(page=page_name):
                p_comp = QQmlComponent(self.engine, QUrl.fromLocalFile(os.path.join(UI_DIR, page_name)))
                self.assertFalse(p_comp.isError(), [e.toString() for e in p_comp.errors()])
                page = p_comp.createWithInitialProperties({"backend": backend, "view": full_view})
                self.assertIsNotNone(page)
                self.addCleanup(page.deleteLater)
                if page_name == "AudioPage.qml":
                    ports = [{"description": "Speaker"}]
                    self.assertEqual(page.portSubtitle(ports, 4294967295), "")
                    self.assertEqual(page.portSubtitle(ports, -1), "")
                    self.assertEqual(page.portSubtitle([], 0), "")
                    self.assertEqual(page.portSubtitle(ports, 0), "Speaker")

    def test_full_view_height_matches_target(self):
        b_comp = QQmlComponent(self.engine, QUrl.fromLocalFile(os.path.join(UI_DIR, "Backend.qml")))
        self.assertFalse(b_comp.isError(), [e.toString() for e in b_comp.errors()])
        backend = b_comp.create()
        self.addCleanup(backend.deleteLater)

        wrapper_qml = b"""
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Item {
    required property var backend
    required property var plasmoidItem
    readonly property real gridUnit: Kirigami.Units.gridUnit
    readonly property real targetH: fv.targetHeight
    readonly property real maxPopupH: fv.maxPopupHeight
    readonly property real minH: fv.Layout.minimumHeight
    readonly property real prefH: fv.Layout.preferredHeight
    readonly property real maxH: fv.Layout.maximumHeight

    FullView {
        id: fv
        backend: parent.backend
        plasmoidItem: parent.plasmoidItem
    }
}
"""
        comp = QQmlComponent(self.engine)
        comp.setData(wrapper_qml, QUrl.fromLocalFile(os.path.join(UI_DIR, "FullViewTestWrapper.qml")))
        self.assertFalse(comp.isError(), [e.toString() for e in comp.errors()])
        plasmoid_stub = _MockPlasmoid(False)
        wrapper = comp.createWithInitialProperties({"backend": backend, "plasmoidItem": plasmoid_stub})
        self.assertIsNotNone(wrapper)
        self.addCleanup(wrapper.deleteLater)
        self.app.processEvents()

        grid_unit = wrapper.property("gridUnit")
        target_h = wrapper.property("targetH")
        max_popup_h = wrapper.property("maxPopupH")
        self.assertGreaterEqual(target_h, 0)
        self.assertGreaterEqual(max_popup_h, grid_unit * 30)
        self.assertAlmostEqual(wrapper.property("minH"), target_h, places=4)
        self.assertAlmostEqual(wrapper.property("prefH"), target_h, places=4)
        self.assertAlmostEqual(wrapper.property("maxH"), target_h, places=4)

    def test_square_tile_font(self):
        sq_comp = QQmlComponent(self.engine, QUrl.fromLocalFile(os.path.join(UI_DIR, "SquareTile.qml")))
        self.assertFalse(sq_comp.isError(), [e.toString() for e in sq_comp.errors()])
        tile = sq_comp.create()
        self.assertIsNotNone(tile)
        self.addCleanup(tile.deleteLater)
        tile.setProperty("wide", True)
        self.app.processEvents()


if __name__ == "__main__":
    unittest.main()
