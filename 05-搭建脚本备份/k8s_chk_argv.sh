export CONTAINER_RUNTIME_ENDPOINT=unix:///run/containerd/containerd.sock
CID=$(crictl ps --name kube-apiserver -q | head -1)
echo "CID=$CID"
crictl inspect "$CID" | python3 -c "
import json,sys
d=json.load(sys.stdin)
st=d.get('status',{})
print('created:', st.get('createdAt'))
print('args:', (st.get('metadata') or {}).get('name'))
import re
cmd=st.get('command') or []
print('n_args:', len(cmd))
for a in cmd:
    if 'audit' in a or 'profiling' in a or 'extend-token' in a: print('  ', a)
"
echo "-- mirror pod creation/uid --"
kubectl -n kube-system get pod kube-apiserver-lab-master1 -o jsonpath='{.metadata.creationTimestamp} {.metadata.uid}{"\n"}'
echo "-- events --"
kubectl -n kube-system get events --field-selector involvedObject.name=kube-apiserver-lab-master1 2>/dev/null | tail -5
