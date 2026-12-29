#!/bin/bash
mkdir -p /run/sshd

DRIVER=vfs

# ---------- Volume permanen ----------
if mountpoint -q /data; then
  mkdir -p /data/docker /data/containerd /data/root /data/home /data/ssh
  mkdir -p /data/.t/l /data/.t/u /data/.t/w /data/.t/m

  # Sistem permanen (overlay): perubahan di /usr /etc /var /opt disimpan di volume
  if [ "$OVERLAY" != "off" ]; then
    for d in usr etc var opt; do
      mkdir -p /data/overlay/$d/upper /data/overlay/$d/work
      mount -t overlay overlay \
        -o lowerdir=/$d,upperdir=/data/overlay/$d/upper,workdir=/data/overlay/$d/work /$d \
        || echo "PERINGATAN: overlay /$d gagal"
    done
  fi

  mkdir -p /var/lib/docker /var/lib/containerd

  # Isi awal (hanya pertama kali)
  [ -z "$(ls -A /data/root)" ] && cp -a /root/. /data/root/
  [ -z "$(ls -A /data/home)" ] && cp -a /home/. /data/home/

  mount --bind /data/docker /var/lib/docker
  mount --bind /data/containerd /var/lib/containerd
  mount --bind /data/root /root
  mount --bind /data/home /home

  # Host key SSH tetap sama
  if ls /data/ssh/ssh_host_* >/dev/null 2>&1; then
    cp -a /data/ssh/ssh_host_* /etc/ssh/
  else
    ssh-keygen -A
    cp -a /etc/ssh/ssh_host_* /data/ssh/
  fi

  # overlay2 untuk Docker hanya jika Docker di volume dan tes lolos
  if mountpoint -q /var/lib/docker && \
     mount -t overlay overlay \
       -o lowerdir=/data/.t/l,upperdir=/data/.t/u,workdir=/data/.t/w /data/.t/m 2>/dev/null; then
    umount /data/.t/m
    DRIVER=overlay2
  fi
else
  echo "PERINGATAN: /data bukan volume, data tidak permanen"
  ssh-keygen -A
fi

# Matikan unit yang bikin boot macet
mkdir -p /etc/systemd/system
ln -sf /dev/null /etc/systemd/system/serial-getty@ttyS0.service
ln -sf /dev/null /etc/systemd/system/systemd-binfmt.service

printf '{"storage-driver":"%s","features":{"containerd-snapshotter":false}}\n' "$DRIVER" \
  > /etc/docker/daemon.json
echo "Docker storage driver: $DRIVER"

# ---------- Password root ----------
if [ -n "$ROOT_PASSWORD" ]; then
  echo "root:${ROOT_PASSWORD}" | chpasswd
else
  echo "PERINGATAN: ROOT_PASSWORD kosong"
fi

# ---------- Jalankan systemd di PID namespace sendiri ----------
unshare --pid --fork --kill-child --mount-proc /sbin/init &
INIT_PID=$!

for i in $(seq 1 90); do
  if ss -ltn | grep -q ':2200 '; then
    echo "systemd aktif, sshd berjalan"
    wait $INIT_PID
    echo "systemd berhenti, Machine akan restart"
    exit 1
  fi
  kill -0 $INIT_PID 2>/dev/null || break
  sleep 1
done

# ---------- Cadangan: systemd gagal, SSH tetap hidup ----------
echo "systemd gagal, pakai sshd langsung"
kill $INIT_PID 2>/dev/null
sleep 2
exec /usr/sbin/sshd -D -e -p 2200
