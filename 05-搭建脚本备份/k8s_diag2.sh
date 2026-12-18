export CONTAINER_RUNTIME_ENDPOINT=unix:///run/containerd/containerd.sock
echo "-- manifest 28-50 --"
sed -n '28,50p' /etc/kubernetes/manifests/kube-apiserver.yaml
echo "-- staticPodPath --"
grep -n 'staticPodPath' /var/lib/kubelet/config.yaml
echo "-- kubelet log (static pod lines) --"
journalctl -u kubelet --since "3 min ago" --no-pager | grep -iE 'static|apiserver|manifest' | tail -10
echo "-- crictl ps --"
crictl ps --name kube-apiserver 2>&1 | head -4
echo "-- container cmd --"
CID=$(crictl ps --name kube-apiserver -q | head -1)
crictl inspect "$CID" 2>/dev/null | grep -A6 '"command"' | head -12
