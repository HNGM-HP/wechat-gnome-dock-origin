#!/bin/bash
# WeChat launcher: restore window from tray via D-Bus if already running
WECHAT_PID=$(pgrep -x wechat -o 2>/dev/null)
if [ -n "$WECHAT_PID" ]; then
    # Find the StatusNotifierItem D-Bus interface for the WeChat process
    SNI_SERVICE=$(dbus-send --session --type=method_call --print-reply \
        --dest=org.freedesktop.DBus /org/freedesktop/DBus \
        org.freedesktop.DBus.ListNames 2>/dev/null \
        | grep "org.kde.StatusNotifierItem-${WECHAT_PID}-" | head -1 | sed 's/.*"\(.*\)".*/\1/')
    if [ -n "$SNI_SERVICE" ]; then
        # End startup notification to prevent busy cursor
        if [ -n "$DESKTOP_STARTUP_ID" ]; then
            python3 -c "
import gi
gi.require_version('Gdk', '3.0')
from gi.repository import Gdk
display = Gdk.Display.get_default()
if display:
    Gdk.notify_startup_complete_with_id('$DESKTOP_STARTUP_ID')
" 2>/dev/null
        fi
        dbus-send --session --type=method_call --dest="$SNI_SERVICE" \
            /StatusNotifierItem org.kde.StatusNotifierItem.Activate \
            int32:0 int32:0 2>/dev/null
        exit 0
    fi
fi
# Not running or no SNI found — launch normally
exec /usr/bin/wechat "$@"
