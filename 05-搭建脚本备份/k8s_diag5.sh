export CONTAINER_RUNTIME_ENDPOINT=unix:///run/containerd/containerd.sock
echo "== $(hostname) =="
crictl ps --name kube-apiserver 2>&1 | tail -2
echo "-- mirror pod --"
kubectl -n kube-system get pod kube-apiserver-$(hostname) -o jsonpath='{.metadata.uid} {.metadata.creationTimestamp}{"\n"}' 2>&1
kubectl -n kube-system get pod kube-apiserver-$(hostname) -o jsonpath='{.spec.containers[0].command}' 2>&1 | grep -oE 'audit-log-path=[^"]*' | head -1
echo "-- kubelet tail apiserver --"
journalctl -u kubelet --since "3 min ago" --no-pager | grep -iE "apiserver|audit|Trying to delete|outdated|mirror" | tail -8
echo "-- dir --"
ls -la /etc/kubernetes/manifests/
