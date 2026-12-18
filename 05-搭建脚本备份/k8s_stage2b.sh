set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

apt-get install -y -qq containerd.io >/dev/null

# 生成默认配置并改两处：SystemdCgroup=true / sandbox_image 阿里云 pause:3.9
if [ -f /etc/containerd/config.toml ]; then cp -n /etc/containerd/config.toml /etc/containerd/config.toml.orig || true; fi
containerd config default > /etc/containerd/config.toml
sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
sed -i 's@sandbox_image = "registry.k8s.io/pause:[^"]*"@sandbox_image = "registry.aliyuncs.com/google_containers/pause:3.9"@' /etc/containerd/config.toml

systemctl enable containerd >/dev/null 2>&1 || true
systemctl restart containerd
sleep 2

echo "== $(hostname) =="
containerd --version
systemctl is-active containerd
grep -nE 'SystemdCgroup|sandbox_image' /etc/containerd/config.toml | head -6
