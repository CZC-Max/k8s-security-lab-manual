set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

# 1) 确保 sandbox 指向阿里云 pause（幂等）
sed -i "s@sandbox = 'registry.k8s.io/pause:[^']*'@sandbox = 'registry.aliyuncs.com/google_containers/pause:3.9'@" /etc/containerd/config.toml
systemctl restart containerd
sleep 1

# 2) Kubernetes apt 源（v1.30）
mkdir -p /etc/apt/keyrings
curl -fsSL --retry 3 -o /tmp/k8s.key https://pkgs.k8s.io/core:/stable:/v1.30/deb/Release.key
gpg --dearmor --yes -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg /tmp/k8s.key
chmod a+r /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.30/deb/ /' > /etc/apt/sources.list.d/kubernetes.list

# 3) 安装三件套并 hold
apt-get update -qq
apt-get install -y -qq kubelet kubeadm kubectl >/dev/null
apt-mark hold kubelet kubeadm kubectl >/dev/null

echo "== $(hostname) =="
echo "kubeadm: $(kubeadm version -o short)"
echo "kubelet: $(kubelet --version)"
echo "kubectl: $(kubectl version --client 2>/dev/null | head -1)"
grep -n 'sandbox =' /etc/containerd/config.toml
systemctl is-active containerd kubelet || true
echo "-- hold --"; apt-mark showhold
