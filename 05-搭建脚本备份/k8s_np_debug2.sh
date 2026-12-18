kubectl delete ns npdbg --ignore-not-found >/dev/null 2>&1
kubectl create ns npdbg >/dev/null
kubectl -n npdbg run web --image=docker.m.daocloud.io/library/busybox:1.36 --labels app=web -- sh -c 'httpd -f -p 8080 -h /tmp' >/dev/null
kubectl -n npdbg run client --image=docker.m.daocloud.io/library/busybox:1.36 --labels app=client -- sleep 900 >/dev/null
kubectl -n npdbg wait --for=condition=Ready pod/web pod/client --timeout=60s >/dev/null 2>&1
sleep 3
echo "-- status --"
kubectl -n npdbg get pods -o wide --no-headers | awk '{print $1,$2,$3,$6}'
WIP=$(kubectl -n npdbg get pod web -o jsonpath='{.status.podIP}')
echo "WIP=$WIP"
echo "-- web: netstat --"
kubectl -n npdbg exec web -- netstat -ltn 2>&1 | head -6
echo "-- web: local wget --"
kubectl -n npdbg exec web -- wget -O - -T 3 http://127.0.0.1:8080/ 2>&1 | head -4
echo "-- client: nc --"
kubectl -n npdbg exec client -- nc -z -w 3 $WIP 8080 2>&1; echo "nc-rc=$?"
echo "-- client: wget verbose --"
kubectl -n npdbg exec client -- wget -O - -T 3 http://$WIP:8080/ 2>&1 | head -6
echo "-- cleanup --"
kubectl delete ns npdbg --wait=false >/dev/null 2>&1
