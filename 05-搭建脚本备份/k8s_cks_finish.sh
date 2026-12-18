set -euo pipefail
mkdir -p /root/manifests-bak
mv /etc/kubernetes/manifests/*.bak /root/manifests-bak/ 2>/dev/null || true
touch /etc/kubernetes/manifests/kube-apiserver.yaml /etc/kubernetes/manifests/kube-controller-manager.yaml /etc/kubernetes/manifests/kube-scheduler.yaml
sleep 40
echo "== $(hostname) =="
ls -l /var/log/kubernetes/ 2>&1 | tail -2
kubectl -n kube-system get pod kube-apiserver-$(hostname) -o jsonpath='{.spec.containers[0].command}' 2>&1 | grep -oE 'audit-log-path=[^"]*|profiling=[^"]*|extend-token-expiration=[^"]*' | head -4
kubectl -n kube-system get pod kube-controller-manager-$(hostname) -o jsonpath='{.spec.containers[0].command}' 2>&1 | grep -oE 'profiling=false' | head -1
kubectl -n kube-system get pod kube-scheduler-$(hostname) -o jsonpath='{.spec.containers[0].command}' 2>&1 | grep -oE 'profiling=false' | head -1
kubectl get nodes 2>&1 | tail -5
