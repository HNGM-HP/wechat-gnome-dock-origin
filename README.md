# WeChat GNOME Dock Fix

Fix WeChat for Linux not restoring from the tray when clicking the Ubuntu/GNOME Dock icon.

让 Linux 版微信关闭到托盘后，也能通过 Ubuntu/GNOME Dock 图标一键恢复窗口。

## Problem

On Ubuntu GNOME, WeChat for Linux can be minimized and restored from the Dock normally.

However, after clicking the window close button, WeChat hides itself in the system tray. At this point, clicking the Dock icon no longer restores the window. The only reliable way to bring it back is to click the tray icon manually.

This happens because WeChat withdraws the window from the window manager instead of using a normal minimized state.

| Action | Window State | Can GNOME Dock Restore It |
| --- | --- | --- |
| Minimize | `Iconic` / `_NET_WM_STATE_HIDDEN` | Yes |
| Close to tray | `Withdrawn` | No |

Re-running `/usr/bin/wechat` while WeChat is already running exits directly and does not restore the withdrawn window.

## Solution

This project provides a small launcher wrapper for WeChat.

When the Dock icon is clicked:

1. If WeChat is not running, it starts WeChat normally.
2. If WeChat is already running, it finds WeChat's `StatusNotifierItem` D-Bus service.
3. It calls `org.kde.StatusNotifierItem.Activate`, which simulates activating the tray icon.
4. WeChat restores its own hidden window.

The fix uses WeChat's existing tray behavior instead of trying to force the window manager to remap a withdrawn window.

## Files

| File | Purpose |
| --- | --- |
| `wechat-launcher.sh` | Launcher used by the Dock desktop entry |
| `wechat-toggle.sh` | Optional command for a global keyboard shortcut |
| `wechat.desktop` | Desktop entry that points the Dock icon to the launcher |

## Installation

Clone or download this repository, then install the scripts and desktop entry:

```bash
mkdir -p ~/.local/bin ~/.local/share/applications
cp wechat-launcher.sh ~/.local/bin/wechat-launcher.sh
cp wechat-toggle.sh ~/.local/bin/wechat-toggle.sh
cp wechat.desktop ~/.local/share/applications/wechat.desktop
chmod +x ~/.local/bin/wechat-launcher.sh ~/.local/bin/wechat-toggle.sh
update-desktop-database ~/.local/share/applications 2>/dev/null || true
```

Then make sure the Dock uses the user desktop entry:

1. Remove the existing WeChat icon from the Dock if it is pinned.
2. Open WeChat from the application launcher.
3. Pin the newly opened WeChat icon to the Dock again.

## Desktop Entry

The desktop entry overrides the system WeChat launcher and points `Exec` to the wrapper script:

```ini
[Desktop Entry]
Name=微信
Name[zh_CN]=微信
Comment=WeChat
Exec=/home/hp/.local/bin/wechat-launcher.sh
Icon=wechat
Terminal=false
Type=Application
Categories=Network;InstantMessaging;
StartupNotify=false
StartupWMClass=wechat
```

If your username is not `hp`, update the `Exec` path in `wechat.desktop` before installing it.

## Keyboard Shortcut

The included `wechat-toggle.sh` script can be used for a global shortcut, such as `Ctrl+Alt+W`.

Example GNOME `dconf` setup:

```bash
dconf write /org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/name "'微信 (WeChat)'"
dconf write /org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/command "'$HOME/.local/bin/wechat-toggle.sh'"
dconf write /org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/binding "'<Ctrl><Alt>w'"
```

If `custom0` is already used, choose another custom keybinding slot in GNOME Settings or adjust the dconf path manually.

## Requirements

- WeChat for Linux installed at `/usr/bin/wechat`
- GNOME Shell with a Dock or Dash-to-Dock style launcher
- `dbus-send`
- `pgrep`
- `python3-gi` for ending startup notification in the Dock launcher

`wmctrl` and `xdotool` are not required.

## Why Not xdotool or wmctrl?

Common window-management tools do not solve this cleanly:

| Attempt | Result |
| --- | --- |
| `xdotool windowactivate` | Cannot restore a withdrawn window |
| `xdotool windowmap` + `windowactivate` | Window may appear with transparent or broken content |
| `wmctrl -a` | Only activates normal windows, not withdrawn ones |
| Re-running `/usr/bin/wechat` | Exits without restoring the window |

Calling WeChat's tray activation path through D-Bus is more reliable because it lets WeChat restore its own window state.

## Troubleshooting

If clicking the Dock icon still does not restore WeChat:

1. Check that the launcher is executable:

```bash
chmod +x ~/.local/bin/wechat-launcher.sh
```

2. Check that the desktop entry points to the correct script path:

```bash
grep '^Exec=' ~/.local/share/applications/wechat.desktop
```

3. Restart GNOME Shell or log out and log back in.

4. Unpin and re-pin WeChat from the Dock.

5. Confirm WeChat exposes a StatusNotifierItem service while running:

```bash
dbus-send --session --type=method_call --print-reply \
  --dest=org.freedesktop.DBus /org/freedesktop/DBus \
  org.freedesktop.DBus.ListNames | grep StatusNotifierItem
```

## Notes

- WeChat updates may reinstall `/usr/share/applications/wechat.desktop`, but the user-level file in `~/.local/share/applications/wechat.desktop` should continue to take priority.
- If the Dock creates a second WeChat icon, verify that `StartupWMClass=wechat` is present.
- The scripts dynamically detect the WeChat process ID, so no hard-coded PID is needed.

## License

MIT
