export CONTAINER_RUNTIME_ENDPOINT=unix:///run/containerd/containerd.sock
echo "-- apiserver containers --"
crictl ps -a --name kube-apiserver 2>&1 | head -6
echo "-- apiserver pods --"
crictl pods --name kube-apiserver 2>&1 | head -6
echo "-- kubelet tail --"
journalctl -u kubelet --since "3 min ago" --no-pager | tail -20
echo "-- try apiserver log --"
AP=$(crictl ps -a --name kube-apiserver -q 2>/dev/null | head -1)
if [ -n "$AP" ]; then crictl logs --tail 15 "$AP" 2>&1 | tail -15; else echo "no container id"; fi
