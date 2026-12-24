#!/bin/bash
if [ -z "$ROOT_PASSWORD" ]; then
  echo "ROOT_PASSWORD kosong, berhenti"; sleep 30; exit 1
fi
echo "root:${ROOT_PASSWORD}" | chpasswd

mkdir -p /root/.ssh
cat > /root/.ssh/authorized_keys <<'EOF'
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIF06BeLVmEbDaTXExL8PMdjHlfjMko9w2l0tOT/TmpHJ
EOF
chmod 700 /root/.ssh
chmod 600 /root/.ssh/authorized_keys

ssh-keygen -A

# Coba jalankan systemd di PID namespace sendiri
unshare --pid --fork --mount-proc /sbin/init &
INIT_PID=$!

# Tunggu, lalu cek apakah port 22 sudah aktif
sleep 20
if ! ss -ltn | grep -q ':22 '; then
  echo "systemd gagal, pakai sshd langsung"
  kill $INIT_PID 2>/dev/null
  exec /usr/sbin/sshd -D -e
fi

wait $INIT_PID
