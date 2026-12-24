FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y \
    systemd systemd-sysv dbus util-linux iproute2 iputils-ping \
    openssh-server sudo curl nano git htop \
    && mkdir -p /run/sshd \
    && rm -rf /var/lib/apt/lists/*

RUN printf 'Port 2200\nPasswordAuthentication yes\nPermitRootLogin yes\nUsePAM yes\n' \
    > /etc/ssh/sshd_config.d/00-vps.conf \
 && systemctl mask ssh.socket getty.target console-getty.service \
    systemd-udevd.service systemd-udev-trigger.service \
    systemd-networkd-wait-online.service \
 && systemctl enable ssh.service

COPY start.sh /start.sh
RUN chmod +x /start.sh

CMD ["/start.sh"]
