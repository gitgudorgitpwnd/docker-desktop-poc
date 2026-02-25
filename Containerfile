FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV LANG=C.UTF-8
ENV LC_ALL=C.UTF-8

RUN printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d && chmod +x /usr/sbin/policy-rc.d

# Install desktop + VNC + noVNC stack
RUN apt-get update && apt-get install -y --no-install-recommends \
	xfce4 xfce4-terminal thunar \
	dbus-x11 dbus-user-session \
	xvfb x11vnc novnc websockify supervisor \
	procps net-tools iproute2 curl ca-certificates \
	fonts-dejavu-core \
	firefox \
	&& apt-get clean \
	&& rm -rf /var/lib/apt/lists/*

# Create a non-root user for the desktop session
RUN useradd -m -s /bin/bash appuser && \
	mkdir -p /home/appuser/.vnc /workspace && \
	chown -R appuser:appuser /home/appuser /workspace

# Copy startup and supervisor config
COPY start.sh /usr/local/bin/start.sh
COPY supervisord.conf /etc/supervisor/conf.d/supervisord.conf

RUN chmod +x /usr/local/bin/start.sh

# noVNC static assets path on Ubuntu package:
# /usr/share/novnc
# noVNC web root will be served by websockify command in supervisord

EXPOSE 6901

# Run as root so supervisord can manage processes, but desktop session runs as appuser
CMD ["/usr/local/bin/start.sh"]
