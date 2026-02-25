FROM ubuntu:24.04

# Prevent interactive dialogs
ENV DEBIAN_FRONTEND=noninteractive
ENV LANG=C.UTF-8
ENV LC_ALL=C.UTF-8

# Prevent starting services during installation
RUN printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d && chmod +x /usr/sbin/policy-rc.d

# Create non-root user
RUN useradd -m -s /bin/bash appuser && \
	mkdir -p /home/appuser/.vnc /workspace && \
	chown -R appuser:appuser /home/appuser /workspace

# Install desktop stack and native Firefox
# FIX: Added required space between 'deb' and '[signed-by...]'
RUN apt-get update && \
	apt-get install -y --no-install-recommends ca-certificates curl wget gnupg && \
	install -d -m 0755 /etc/apt/keyrings && \
	wget -q https://packages.mozilla.org/apt/repo-signing-key.gpg -O- | tee /etc/apt/keyrings/packages.mozilla.org.asc > /dev/null && \
	echo "deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.asc] https://packages.mozilla.org/apt mozilla main" > /etc/apt/sources.list.d/mozilla.list && \
	printf "Package: *\nPin: origin packages.mozilla.org\nPin-Priority: 1000\n" > /etc/apt/preferences.d/mozilla && \
	apt-get update && \
	apt-get install -y --no-install-recommends \
	xfce4 xfce4-terminal thunar \
	dbus-x11 dbus-user-session \
	xvfb x11vnc novnc websockify supervisor \
	procps net-tools iproute2 \
	fonts-dejavu-core fonts-liberation \
	firefox && \
	dbus-uuidgen --ensure && \
	apt-get purge -y --auto-remove wget gnupg && \
	apt-get clean && \
	rm -rf /var/lib/apt/lists/*

COPY start.sh /usr/local/bin/start.sh
COPY supervisord.conf /etc/supervisor/supervisord.conf

RUN chmod +x /usr/local/bin/start.sh && \
	chown -R appuser:appuser /etc/supervisor

USER appuser
ENV HOME=/home/appuser
ENV USER=appuser
ENV LOGNAME=appuser
WORKDIR /home/appuser

LABEL name="novnc-xfce-poc"

EXPOSE 6901

CMD ["/usr/local/bin/start.sh"]
