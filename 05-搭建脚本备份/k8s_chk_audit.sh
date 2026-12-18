echo "-- mirror pod args --"
kubectl -n kube-system get pod kube-apiserver-lab-master1 -o jsonpath='{.spec.containers[0].command}' 2>&1 | tr ',' '\n' | grep -E 'audit|profiling|extend-token|secure-port' | head -10
echo "-- mounts --"
kubectl -n kube-system get pod kube-apiserver-lab-master1 -o jsonpath='{.spec.containers[0].volumeMounts}' 2>&1 | tr ',' '\n' | grep -i 'kubernetes' | head -5
echo "-- apiserver log audit lines --"
export CONTAINER_RUNTIME_ENDPOINT=unix:///run/containerd/containerd.sock
AP=$(crictl ps --name kube-apiserver -q 2>/dev/null | head -1)
echo "AP=$AP"
if [ -n "$AP" ]; then crictl logs --tail 400 "$AP" 2>&1 | grep -iE 'audit|profiling|denied|unable to open' | tail -8; fi
echo "-- dir --"
ls -la /var/log/kubernetes/ 2>&1 | tail -4
