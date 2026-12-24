#!/bin/bash
mkdir -p /root/.ssh
cat > /root/.ssh/authorized_keys <<'EOF'
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIF06BeLVmEbDaTXExL8PMdjHlfjMko9w2l0tOT/TmpHJ
EOF
chmod 700 /root/.ssh
chmod 600 /root/.ssh/authorized_keys
ssh-keygen -A
exec /usr/sbin/sshd -D -e
