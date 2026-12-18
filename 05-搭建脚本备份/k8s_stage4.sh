# 已脱敏：先替换 <MASTER1_IP> 占位符（advertiseAddress / node-ip / controlPlaneEndpoint）
set -euo pipefail
cat > /tmp/kubeadm-init.yaml <<'EOF'
apiVersion: kubeadm.k8s.io/v1beta3
kind: InitConfiguration
localAPIEndpoint:
  advertiseAddress: <MASTER1_IP>
  bindPort: 6443
nodeRegistration:
  criSocket: unix:///run/containerd/containerd.sock
  imagePullPolicy: IfNotPresent
  kubeletExtraArgs:
    node-ip: <MASTER1_IP>
---
apiVersion: kubeadm.k8s.io/v1beta3
kind: ClusterConfiguration
kubernetesVersion: v1.30.14
imageRepository: registry.aliyuncs.com/google_containers
controlPlaneEndpoint: <MASTER1_IP>:6443
networking:
  podSubnet: 10.244.0.0/16
  serviceSubnet: 10.96.0.0/12
---
apiVersion: kubelet.config.k8s.io/v1beta1
kind: KubeletConfiguration
cgroupDriver: systemd
EOF

kubeadm init --config /tmp/kubeadm-init.yaml --upload-certs > /tmp/kubeadm-init.log 2>&1 || { echo "INIT FAILED"; tail -30 /tmp/kubeadm-init.log; exit 1; }
echo "INIT OK"
tail -12 /tmp/kubeadm-init.log
