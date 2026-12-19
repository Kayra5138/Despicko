# Despicko

A compact virtual desktop indicator and switcher for KDE Plasma 6 panels.
Pure QML: no C++, nothing to compile, so it keeps working across Plasma updates.

- One dot per desktop. The active desktop is a wider pill that slides smoothly
  to the new desktop when you switch.
- Optional styles: dots only (the active dot grows and takes the color), desktop numbers,
  or desktop names with the same sliding pill behind the label.
- Click a dot to switch, scroll to cycle (wraparound follows KWin's setting or can be forced on or off).
- Tooltip shows the desktop name.
- Colors come from your theme: the accent color by default, the selection color,
  or the panel text color (monochrome, matches white or black icon themes).
- Adjustable inactive dot opacity, dot size, active dot size, pill length, spacing and animation duration.
- Works on horizontal and vertical panels.

## Install

```sh
kpackagetool6 -t Plasma/Applet -i package
```

Update after changes:

```sh
kpackagetool6 -t Plasma/Applet -u package
```

Then add "Despicko" to a panel (right click the panel → Add or Manage Widgets).
To try it in a window first: `plasmawindowed despicko`.

## How it works

Desktop data comes from `org.kde.taskmanager`'s `VirtualDesktopInfo`. Switching
calls KWin's `org.kde.KWin.setCurrentDesktop` over D-Bus through
`org.kde.plasma.workspace.dbus`. Both ship with Plasma itself.

## License

GPL-3.0-or-later
