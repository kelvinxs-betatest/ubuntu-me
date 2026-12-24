#!/bin/bash
mkdir -p /run/sshd
ssh-keygen -A

if [ -n "$ROOT_PASSWORD" ]; then
  echo "root:${ROOT_PASSWORD}" | chpasswd
else
  echo "PERINGATAN: ROOT_PASSWORD kosong"
fi

# Jalankan systemd di PID namespace sendiri
unshare --pid --fork --kill-child --mount-proc /sbin/init &
INIT_PID=$!

# Tunggu sampai sshd (dijalankan systemd) aktif di port 2200, maksimal 60 detik
for i in $(seq 1 60); do
  if ss -ltn | grep -q ':2200 '; then
    echo "systemd aktif, sshd berjalan"
    wait $INIT_PID
    break
  fi
  if ! kill -0 $INIT_PID 2>/dev/null; then
    break
  fi
  sleep 1
done

# Cadangan: kalau systemd gagal atau berhenti, jalankan sshd langsung
echo "systemd gagal, pakai sshd langsung"
kill $INIT_PID 2>/dev/null
sleep 2
exec /usr/sbin/sshd -D -e -p 2200
