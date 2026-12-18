# 已脱敏：先替换 <MASTER1_IP>~<WORKER1_IP> 占位符（/etc/hosts 四行）
set -uo pipefail

# 1) /etc/hosts：规划中的四台都写进去（.42/.43 建机后自动能用）
for entry in "<MASTER1_IP> lab-master1" "<MASTER2_IP> lab-master2" "<MASTER3_IP> lab-master3" "<WORKER1_IP> lab-worker1"; do
  ip=${entry%% *}; name=${entry##* }
  grep -qE "^${ip}[[:space:]]+${name}" /etc/hosts || echo "$entry" >> /etc/hosts
done

# 2) 时区：Asia/Shanghai
timedatectl set-timezone Asia/Shanghai

# 3) 关 swap + 注释 fstab 里的 swap 行（幂等）
swapoff -a || true
sed -i -E 's@^([^#].*[[:space:]]swap[[:space:]].*)@#\1@' /etc/fstab

# 4) 内核模块：overlay + br_netfilter
printf 'overlay\nbr_netfilter\n' > /etc/modules-load.d/k8s.conf
modprobe overlay
modprobe br_netfilter

# 5) sysctl（k8s.conf）并修正 /etc/sysctl.conf 里 ip_forward=0 的覆盖坑
cat > /etc/sysctl.d/k8s.conf <<'EOF'
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.bridge.bridge-nf-call-arptables = 1
net.ipv4.ip_forward                 = 1
EOF
if grep -qE '^[[:space:]]*net\.ipv4\.ip_forward[[:space:]]*=[[:space:]]*0' /etc/sysctl.conf 2>/dev/null; then
  sed -i -E 's@^([[:space:]]*net\.ipv4\.ip_forward[[:space:]]*=[[:space:]]*)0@\11@' /etc/sysctl.conf
fi
sysctl --system >/dev/null 2>&1

# 6) 验证输出
echo "== $(hostname) $(hostname -I) =="
echo "-- hosts --"; grep -E 'lab-master|lab-worker' /etc/hosts
echo "-- swap --"; swapon --show || true
echo "-- fstab swap lines --"; grep -n swap /etc/fstab || true
echo "-- modules --"; lsmod | grep -E '^(overlay|br_netfilter)'
echo "-- sysctl --"; sysctl net.ipv4.ip_forward net.bridge.bridge-nf-call-iptables
echo "-- time --"; timedatectl | grep -E 'Time zone|synchronized|NTP'
