#!/bin/bash
# Starts a virtual screen (:1), a window manager, a VNC server, and noVNC on port 6080.
# Open http://localhost:6080/vnc.html in your browser to see the desktop.
set -e

Xvfb :1 -screen 0 "${RESOLUTION:-1600x900x24}" +extension GLX >/tmp/xvfb.log 2>&1 &
sleep 1
fluxbox >/tmp/fluxbox.log 2>&1 &
# No VNC password: docker-compose publishes this port on 127.0.0.1 only.
x11vnc -display :1 -forever -shared -nopw -rfbport 5900 -quiet >/tmp/x11vnc.log 2>&1 &
websockify --web /usr/share/novnc 6080 localhost:5900 >/tmp/novnc.log 2>&1 &

source /opt/ros/jazzy/setup.bash
exec "$@"
