#!/bin/bash
mkdir -p /run/sshd
ssh-keygen -A

if [ -n "$ROOT_PASSWORD" ]; then
  echo "root:${ROOT_PASSWORD}" | chpasswd
fi

# Mulai SSH utama dulu (cadangan akses, port 2200 -> luar 2222)
/usr/sbin/sshd -p 2200 -E /var/log/sshd-host.log

# cgroup v2 untuk container systemd
mountpoint -q /sys/fs/cgroup || mount -t cgroup2 none /sys/fs/cgroup

# Jalankan Docker tanpa iptables/bridge (container pakai jaringan host)
dockerd --iptables=false --bridge=none > /var/log/dockerd.log 2>&1 &
for i in $(seq 1 30); do
  docker info >/dev/null 2>&1 && break
  sleep 1
done

# Buat container systemd sekali saja (datanya tersimpan di volume)
if ! docker ps -a --format '{{.Names}}' | grep -qx vps; then
  docker run -d --name vps --privileged --network host --cgroupns=host \
    -v /sys/fs/cgroup:/sys/fs/cgroup:rw \
    --tmpfs /run --tmpfs /run/lock --tmpfs /tmp \
    jrei/systemd-ubuntu:24.04
  sleep 5
  docker exec vps bash -c "apt-get update && apt-get install -y openssh-server sudo curl nano git htop \
    && printf 'Port 2201\nPasswordAuthentication yes\nPermitRootLogin yes\nUsePAM yes\n' > /etc/ssh/sshd_config.d/00-vps.conf \
    && systemctl mask ssh.socket && systemctl enable ssh.service"
fi

docker start vps
sleep 5
if [ -n "$ROOT_PASSWORD" ]; then
  echo "root:${ROOT_PASSWORD}" | docker exec -i vps chpasswd
fi
docker exec vps systemctl restart ssh

# Jaga proses utama tetap hidup
exec tail -f /var/log/dockerd.log
