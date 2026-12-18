set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

apt-get update -qq
apt-get install -y -qq ca-certificates curl gnupg >/dev/null
install -m 0755 -d /etc/apt/keyrings
curl -fsSL --retry 3 -o /tmp/docker.asc https://mirrors.tuna.tsinghua.edu.cn/docker-ce/linux/ubuntu/gpg
gpg --dearmor --yes -o /etc/apt/keyrings/docker.gpg /tmp/docker.asc
chmod a+r /etc/apt/keyrings/docker.gpg
echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.gpg] https://mirrors.tuna.tsinghua.edu.cn/docker-ce/linux/ubuntu jammy stable" > /etc/apt/sources.list.d/docker.list
apt-get update -qq
apt-get install -y -qq containerd.io >/dev/null

containerd config default > /etc/containerd/config.toml
sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
sed -i "s@sandbox = 'registry.k8s.io/pause:[^']*'@sandbox = 'registry.aliyuncs.com/google_containers/pause:3.9'@" /etc/containerd/config.toml
sed -i 's@sandbox_image = "registry.k8s.io/pause:[^"]*"@sandbox_image = "registry.aliyuncs.com/google_containers/pause:3.9"@' /etc/containerd/config.toml
systemctl enable containerd >/dev/null 2>&1 || true
systemctl restart containerd
sleep 2

echo "== $(hostname) =="
containerd --version
systemctl is-active containerd
grep -nE 'SystemdCgroup|sandbox' /etc/containerd/config.toml | head -5
