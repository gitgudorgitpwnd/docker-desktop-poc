#!/usr/bin/env bash
set -euo pipefail

export DISPLAY="${DISPLAY:-:1}"
export VNC_PORT="${VNC_PORT:-5901}"
export NOVNC_PORT="${NOVNC_PORT:-6901}"
export VNC_PASSWORD="${VNC_PASSWORD:-password}"
export SCREEN_WIDTH="${SCREEN_WIDTH:-1600}"
export SCREEN_HEIGHT="${SCREEN_HEIGHT:-900}"
export SCREEN_DEPTH="${SCREEN_DEPTH:-24}"

# Prepare VNC password safely
mkdir -p /home/appuser/.vnc
x11vnc -storepasswd "${VNC_PASSWORD}" /home/appuser/.vnc/passwd >/dev/null 2>&1
chmod 600 /home/appuser/.vnc/passwd

# Scrub password from env
unset VNC_PASSWORD

export DISPLAY VNC_PORT NOVNC_PORT SCREEN_WIDTH SCREEN_HEIGHT SCREEN_DEPTH

# Start supervisor
exec /usr/bin/supervisord -n -c /etc/supervisor/supervisord.conf
