set -uo pipefail
kubectl delete ns nettest --ignore-not-found >/dev/null 2>&1
kubectl create ns nettest >/dev/null
kubectl -n nettest run web --image=docker.m.daocloud.io/library/busybox:1.36 --labels app=web -- sh -c 'httpd -p 8080 -h /tmp' >/dev/null
kubectl -n nettest run client --image=docker.m.daocloud.io/library/busybox:1.36 --labels app=client -- sleep 900 >/dev/null
kubectl -n nettest wait --for=condition=Ready pod/web pod/client --timeout=90s >/dev/null 2>&1
sleep 3
echo "-- pods --"
kubectl -n nettest get pods -o wide --no-headers | awk '{print $1,$2,$3,$6}'
echo "-- web logs --"
kubectl -n nettest logs web --tail=3 2>&1 | tail -3
WIP=$(kubectl -n nettest get pod web -o jsonpath='{.status.podIP}')
echo "-- from client wget (verbose) --"
kubectl -n nettest exec client -- wget -O- -T 4 http://$WIP:8080/ 2>&1 | head -6
echo "wget rc=$?"
