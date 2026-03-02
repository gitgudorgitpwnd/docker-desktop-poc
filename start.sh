#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# RAM DISK SETUP
# Create the physical folders inside the shared-memory area
# ==============================================================================
export HOME="/dev/shm/home"
export TMPDIR="/dev/shm/tmp"
export XDG_RUNTIME_DIR="/dev/shm/run"

# Populate the empty RAM disk home with standard Ubuntu skeleton files.
# XFCE will hang with a black screen if it starts in a completely blank directory.
mkdir -p "$HOME"
cp -a /etc/skel/. "$HOME/" || true

mkdir -p "$HOME/.vnc" "$TMPDIR/.X11-unix" "$XDG_RUNTIME_DIR"
chmod 1777 "$TMPDIR" "$TMPDIR/.X11-unix"
cd "$HOME"

# ==============================================================================
# ENVIRONMENT SETUP
# ==============================================================================
export DISPLAY="${DISPLAY:-:1}"
export VNC_PORT="${VNC_PORT:-5901}"
export NOVNC_PORT="${NOVNC_PORT:-6901}"
export VNC_PASSWORD="${VNC_PASSWORD:-password}"
export NOVNC_BIND="${NOVNC_BIND:-127.0.0.1}"
export VNC_PASSWORD="${VNC_PASSWORD:-}"
export SCREEN_WIDTH="${SCREEN_WIDTH:-1600}"
export SCREEN_HEIGHT="${SCREEN_HEIGHT:-900}"
export SCREEN_DEPTH="${SCREEN_DEPTH:-24}"

# Require an explicit password (fail closed)
if [[ -z "${VNC_PASSWORD}" ]]; then
	echo "ERROR: VNC_PASSWORD must be set (refusing to start with a default)." >&2
	exit 2
fi

# Prepare VNC Auth
x11vnc -storepasswd "${VNC_PASSWORD}" "$HOME/.vnc/passwd" >/dev/null 2>&1
chmod 600 "$HOME/.vnc/passwd"
unset VNC_PASSWORD

# ==============================================================================
# SUPERVISOR CONFIGURATION
# ==============================================================================
cat <<EOF >"$TMPDIR/supervisord.conf"
[supervisord]
nodaemon=true
logfile=$TMPDIR/supervisord.log
pidfile=$TMPDIR/supervisord.pid

[unix_http_server]
file=$TMPDIR/supervisor.sock

[rpcinterface:supervisor]
supervisor.rpcinterface_factory = supervisor.rpcinterface:make_main_rpcinterface

[supervisorctl]
serverurl=unix://$TMPDIR/supervisor.sock

[program:xvfb]
command=/usr/bin/Xvfb $DISPLAY -screen 0 ${SCREEN_WIDTH}x${SCREEN_HEIGHT}x${SCREEN_DEPTH} -nolisten tcp -ac +extension GLX +render -noreset
priority=10
autorestart=true
stdout_logfile=/dev/fd/1
stdout_logfile_maxbytes=0
stderr_logfile=/dev/fd/2
stderr_logfile_maxbytes=0

[program:xfce]
# 'sleep 2' prevents XFCE from crashing before Xvfb is fully initialized.
# 'dbus-launch' ensures a standalone DBus session since containers lack systemd.
command=/bin/bash -c 'export DISPLAY=$DISPLAY; export HOME=$HOME; export XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR; sleep 2; exec dbus-launch startxfce4'
priority=20
autorestart=true
stdout_logfile=/dev/fd/1
stdout_logfile_maxbytes=0
stderr_logfile=/dev/fd/2
stderr_logfile_maxbytes=0

[program:x11vnc]
command=/usr/bin/x11vnc -display $DISPLAY -rfbport $VNC_PORT -forever -shared -rfbauth $HOME/.vnc/passwd -localhost -xkb -noxrecord -noxfixes -noxdamage
priority=30
autorestart=true
stdout_logfile=/dev/fd/1
stdout_logfile_maxbytes=0
stderr_logfile=/dev/fd/2
stderr_logfile_maxbytes=0

[program:novnc]
command=/usr/bin/websockify --web=/usr/share/novnc/ $NOVNC_PORT localhost:$VNC_PORT
priority=40
autorestart=true
stdout_logfile=/dev/fd/1
stdout_logfile_maxbytes=0
stderr_logfile=/dev/fd/2
stderr_logfile_maxbytes=0
EOF

# ==============================================================================
# START
# ==============================================================================
exec /usr/bin/supervisord -n -c "$TMPDIR/supervisord.conf"
