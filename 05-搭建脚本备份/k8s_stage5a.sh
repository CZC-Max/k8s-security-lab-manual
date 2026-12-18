set -euo pipefail

# 1) 下载清单
curl -fsSL --retry 3 -o /root/calico.yaml https://raw.githubusercontent.com/projectcalico/calico/v3.26.4/manifests/calico.yaml
echo "downloaded: $(wc -c < /root/calico.yaml) bytes"

# 2) 取消注释并设置 IP pool CIDR（与 kubeadm 的 podSubnet 一致）
sed -i 's@# - name: CALICO_IPV4POOL_CIDR@- name: CALICO_IPV4POOL_CIDR@; s@#   value: "192.168.0.0/16"@  value: "10.244.0.0/16"@' /root/calico.yaml

# 3) 在 IP autodetect 后面插入 IP_AUTODETECTION_METHOD
python3 - <<'PY'
p = '/root/calico.yaml'
s = open(p).read()
old = '            - name: IP\n              value: "autodetect"\n'
new = old + '            - name: IP_AUTODETECTION_METHOD\n              value: "kubernetes-internal-ip"\n'
if 'IP_AUTODETECTION_METHOD' not in s:
    assert old in s, 'IP env block not found'
    s = s.replace(old, new, 1)
    open(p, 'w').write(s)
    print('inserted IP_AUTODETECTION_METHOD')
else:
    print('IP_AUTODETECTION_METHOD already present')
PY
grep -n -B1 -A1 'IP_AUTODETECTION_METHOD\|CALICO_IPV4POOL_CIDR' /root/calico.yaml | head -20

# 4) 拉三个镜像并 retag 成 calico.yaml 里写的 docker.io/calico/*
for img in cni node kube-controllers; do
  if ctr -n k8s.io images ls -q | grep -q "docker.io/calico/$img:v3.26.4"; then
    echo "already have $img"
  else
    timeout 200 ctr -n k8s.io images pull "docker.m.daocloud.io/calico/$img:v3.26.4" >/dev/null 2>&1 && echo "pulled $img" || echo "PULL FAIL $img"
    ctr -n k8s.io images tag "docker.m.daocloud.io/calico/$img:v3.26.4" "docker.io/calico/$img:v3.26.4" >/dev/null 2>&1 && echo "tagged $img" || echo "TAG FAIL $img"
  fi
done
ctr -n k8s.io images ls -q | grep 'calico' || true
