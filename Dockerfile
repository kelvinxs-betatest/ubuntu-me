FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y \
    docker.io openssh-server sudo curl nano git htop procps \
    iproute2 iputils-ping ca-certificates \
    && mkdir -p /run/sshd \
    && rm -rf /var/lib/apt/lists/*

RUN printf 'Port 2200\nPasswordAuthentication yes\nPermitRootLogin yes\nUsePAM yes\n' \
    > /etc/ssh/sshd_config.d/00-vps.conf

COPY start.sh /start.sh
RUN chmod +x /start.sh

CMD ["/start.sh"]
