export CONTAINER_RUNTIME_ENDPOINT=unix:///run/containerd/containerd.sock
echo "-- containers --"
crictl ps -a --name kube-apiserver 2>&1 | head -5
echo "-- pods --"
crictl pods --name kube-apiserver 2>&1 | head -5
echo "-- mirror pod exist? --"
kubectl -n kube-system get pod kube-apiserver-lab-master1 2>&1 | tail -2
echo "-- audit args in runtime containers --"
for c in $(crictl ps -a --name kube-apiserver -q 2>/dev/null); do echo "cid=$c audit=$(crictl inspect $c 2>/dev/null | grep -c 'audit-log-path')"; done
echo "-- log dir --"
ls -l /var/log/kubernetes/ 2>&1 | tail -3
echo "-- kubelet last --"
journalctl -u kubelet -n 8 --no-pager | tail -8
