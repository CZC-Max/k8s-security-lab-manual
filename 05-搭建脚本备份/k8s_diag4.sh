export CONTAINER_RUNTIME_ENDPOINT=unix:///run/containerd/containerd.sock
CID=$(crictl ps --name kube-apiserver -q | head -1)
echo "CID=$CID"
crictl inspect "$CID" | python3 -c "
import json,sys
d=json.load(sys.stdin)
print('keys:', list(d.keys()))
st=d.get('status',{})
print('status keys:', list(st.keys()))
print('pod uid label:', (st.get('labels') or {}).get('io.kubernetes.pod.uid'))
cmd = st.get('command') or d.get('command') or []
print('has audit in cmd:', any('audit' in x for x in cmd), 'len', len(cmd))
"
echo "-- kubelet events since 10:44 --"
journalctl -u kubelet --since "10:44:00" --no-pager | grep -iE "apiserver" | grep -viE "status_manager|mirror|reflector|Failed to get|Failed to watch" | tail -12
echo "-- pod sandbox created time --"
crictl pods --name kube-apiserver 2>&1 | tail -2
echo "-- mirror pod spec source annotation --"
kubectl -n kube-system get pod kube-apiserver-lab-master1 -o jsonpath='{.metadata.annotations.kubernetes\.io/config\.source}{"\n"}'
