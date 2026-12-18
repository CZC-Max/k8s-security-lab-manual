export CONTAINER_RUNTIME_ENDPOINT=unix:///run/containerd/containerd.sock
echo "== $(hostname) =="
CID=$(crictl ps --name kube-apiserver -q | head -1)
echo "container=$CID audit_args=$(crictl inspect $CID 2>/dev/null | grep -c 'audit-log-path') created=$(crictl inspect $CID 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin)["status"]["createdAt"])')"
echo "-- log dir --"
ls -l /var/log/kubernetes/ 2>&1 | tail -2
echo "-- kubelet recent apiserver --"
journalctl -u kubelet --since "8 min ago" --no-pager | grep -iE "apiserver|audit" | grep -viE "status_manager|reflector|Failed to get|Failed to watch|Unable to write event" | tail -5
