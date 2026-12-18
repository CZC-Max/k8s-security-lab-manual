#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get install -y chrony >/dev/null
cat > /etc/chrony/chrony.conf <<'EOF'
server ntp.aliyun.com iburst
server ntp1.aliyun.com iburst
server cn.pool.ntp.org iburst
driftfile /var/lib/chrony/chrony.drift
makestep 1.0 3
rtcsync
logdir /var/log/chrony
EOF
systemctl enable chrony >/dev/null 2>&1 || true
systemctl restart chrony
sleep 4
echo "== $(hostname) =="
systemctl is-active chrony
systemctl is-active systemd-timesyncd 2>/dev/null || true
chronyc tracking 2>&1 | grep -E "Reference ID|Stratum|System time|Leap status" | head -4
chronyc sources 2>&1 | tail -4
