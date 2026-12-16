# Kontrollzentrum

A control center plasmoid for KDE Plasma 6, similar to the quick settings in GNOME and macOS. The user interface is in German.

## Features

- Network: LAN and Wi-Fi in one tile, connecting and disconnecting, VPN lock indicator
- Bluetooth: scan, pair, connect and disconnect devices
- Audio: output and input devices, volume sliders
- Brightness, Night Light, Do Not Disturb, microphone, keep awake, power profile
- Notification history
- Lock, sleep, log out, restart and shut down

## Requirements

Plasma 6 with plasma-nm, plasma-pa, bluedevil and powerdevil. Developed on Plasma 6.8.

## Install

```sh
kpackagetool6 -t Plasma/Applet -i package
```

Update an existing installation:

```sh
kpackagetool6 -t Plasma/Applet -u package
systemctl --user restart plasma-plasmashell
```

Then add "Kontrollzentrum" to a panel.

## License

GPL-2.0-or-later
