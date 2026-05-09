#!/bin/bash
# WeChat toggle: restore from tray via D-Bus, or launch if not running
WECHAT_PID=$(pgrep -x wechat -o 2>/dev/null)
if [ -n "$WECHAT_PID" ]; then
    SNI_SERVICE=$(dbus-send --session --type=method_call --print-reply \
        --dest=org.freedesktop.DBus /org/freedesktop/DBus \
        org.freedesktop.DBus.ListNames 2>/dev/null \
        | grep "org.kde.StatusNotifierItem-${WECHAT_PID}-" | head -1 | sed 's/.*"\(.*\)".*/\1/')
    if [ -n "$SNI_SERVICE" ]; then
        dbus-send --session --type=method_call --dest="$SNI_SERVICE" \
            /StatusNotifierItem org.kde.StatusNotifierItem.Activate \
            int32:0 int32:0 2>/dev/null
        exit 0
    fi
fi
nohup /usr/bin/wechat >/dev/null 2>&1 &
