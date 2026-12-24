FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y \
    openssh-server sudo curl nano git htop \
    iproute2 iputils-ping util-linux \
    systemd systemd-sysv dbus \
    && mkdir -p /run/sshd \
    && rm -rf /var/lib/apt/lists/* \
    && systemctl enable ssh \
    && systemctl mask getty.target console-getty.service \
       systemd-udevd.service systemd-udev-trigger.service \
       systemd-networkd-wait-online.service

RUN sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config \
 && sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config

COPY start.sh /start.sh
RUN chmod +x /start.sh

CMD ["/start.sh"]
