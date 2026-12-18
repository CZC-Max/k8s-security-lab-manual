set -euo pipefail
H=$(hostname)
python3 - <<'PY'
import os, shutil
p = '/etc/kubernetes/manifests/kube-apiserver.yaml'
s = open(p).read()
if '--kubelet-certificate-authority' in s:
    print('already patched')
else:
    os.makedirs('/root/manifests-bak', exist_ok=True)
    shutil.copy2(p, '/root/manifests-bak/kube-apiserver.yaml.pre-kca')
    anchor = '    - --kubelet-preferred-address-types=InternalIP,ExternalIP,Hostname\n'
    assert anchor in s
    s = s.replace(anchor, anchor + '    - --kubelet-certificate-authority=/etc/kubernetes/pki/ca.crt\n', 1)
    open(p, 'w').write(s)
    print('patched kubelet-certificate-authority')
PY
touch /etc/kubernetes/manifests/kube-apiserver.yaml

for i in $(seq 1 18); do
  OUT=$(kubectl -n kube-system get pod kube-apiserver-$H -o jsonpath='{.spec.containers[0].command}' 2>/dev/null || true)
  case "$OUT" in
    *kubelet-certificate-authority*) echo "$H converged after $((i*10))s"; break;;
  esac
  sleep 10
done
echo "-- nodes --"
kubectl get nodes 2>&1 | tail -5
echo "-- flag --"
kubectl -n kube-system get pod kube-apiserver-$H -o jsonpath='{.spec.containers[0].command}' 2>/dev/null | grep -o 'kubelet-certificate-authority=[^"]*' || echo "NOT YET"
