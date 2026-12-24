FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y \
    systemd systemd-sysv dbus util-linux iproute2 iputils-ping \
    docker.io openssh-server sudo curl nano git htop procps ca-certificates \
    && mkdir -p /run/sshd /etc/docker \
    && rm -rf /var/lib/apt/lists/*

RUN printf 'Port 2200\nPasswordAuthentication yes\nPermitRootLogin yes\nUsePAM yes\n' \
    > /etc/ssh/sshd_config.d/00-vps.conf \
 && echo 'export SYSTEMD_PAGER=cat' >> /root/.bashrc \
 && systemctl mask systemd-binfmt.service

COPY start.sh /start.sh
RUN chmod +x /start.sh

CMD ["/start.sh"]
