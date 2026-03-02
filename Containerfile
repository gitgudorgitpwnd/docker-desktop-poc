FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV LANG=C.UTF-8
ENV LC_ALL=C.UTF-8

RUN printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d && chmod +x /usr/sbin/policy-rc.d

# Install stack and native Firefox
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

# Hardening: Firefox Security Policies
RUN mkdir -p /usr/lib/firefox/distribution && \
	printf '{"policies":{"DisableAppUpdate":true,"DisableFirefoxStudies":true,"DisableTelemetry":true,"DisablePocket":true,"OverrideFirstRunPage":"","DontCheckDefaultBrowser":true}}' > /usr/lib/firefox/distribution/policies.json

# Create user and symlink hardcoded read-only system paths into the writable RAM disk
RUN useradd -m -s /bin/bash appuser && \
	rm -rf /home/appuser /tmp /var/tmp && \
	ln -s /dev/shm/home /home/appuser && \
	ln -s /dev/shm/tmp /tmp && \
	ln -s /dev/shm/tmp /var/tmp

COPY start.sh /usr/local/bin/start.sh
RUN chmod +x /usr/local/bin/start.sh

# Run natively as the standard user.
USER appuser
ENV USER=appuser
ENV LOGNAME=appuser

# Default: do not expose noVNC beyond container loopback
ENV NOVNC_BIND=127.0.0.1

LABEL name="novnc-xfce-poc"
EXPOSE 6901

CMD ["/usr/local/bin/start.sh"]
