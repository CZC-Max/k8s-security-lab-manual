set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

# 1) Docker 官方源（提供 containerd.io）
apt-get update -qq
apt-get install -y -qq ca-certificates curl gnupg >/dev/null
install -m 0755 -d /etc/apt/keyrings
if [ ! -s /etc/apt/keyrings/docker.gpg ]; then
  curl -fsSL --retry 3 https://mirrors.tuna.tsinghua.edu.cn/docker-ce/linux/ubuntu/gpg | gpg --dearmor --yes -o /etc/apt/keyrings/docker.gpg
  chmod a+r /etc/apt/keyrings/docker.gpg
fi
echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.gpg] https://mirrors.tuna.tsinghua.edu.cn/docker-ce/linux/ubuntu jammy stable" > /etc/apt/sources.list.d/docker.list
apt-get update -qq

# 2) 装 containerd.io
apt-get install -y -qq containerd.io >/dev/null

# 3) 生成默认配置并改两处：SystemdCgroup=true / sandbox_image 阿里云 pause:3.9
[ -f /etc/containerd/config.toml ] && cp -n /etc/containerd/config.toml /etc/containerd/config.toml.orig || true
containerd config default > /etc/containerd/config.toml
sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
sed -i 's@sandbox_image = "registry.k8s.io/pause:[^"]*"@sandbox_image = "registry.aliyuncs.com/google_containers/pause:3.9"@' /etc/containerd/config.toml

# 4) 启用并重启
systemctl enable containerd >/dev/null 2>&1 || true
systemctl restart containerd
sleep 2

echo "== $(hostname) =="
containerd --version
systemctl is-active containerd
grep -nE 'SystemdCgroup|sandbox_image' /etc/containerd/config.toml | head -6
echo "-- cgroup driver in kubelet context --"
grep -c 'SystemdCgroup = true' /etc/containerd/config.toml
