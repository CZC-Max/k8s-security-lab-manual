set -uo pipefail
kubectl delete pod -n nettest web --ignore-not-found >/dev/null 2>&1
kubectl -n nettest run web --image=docker.m.daocloud.io/library/busybox:1.36 --labels app=web -- sh -c 'httpd -f -p 8080 -h /tmp' >/dev/null
kubectl -n nettest wait --for=condition=Ready pod/web --timeout=90s >/dev/null 2>&1
sleep 2
WIP=$(kubectl -n nettest get pod web -o jsonpath='{.status.podIP}') 2>/dev/null || true
echo "web ip=$WIP"
echo "-- web logs --"; kubectl -n nettest logs web --tail=2 2>&1 | tail -2
check() { kubectl -n nettest exec client -- sh -c "wget -q -T 3 -O /dev/null http://$WIP:8080/; echo rc=\$?" 2>&1 | tail -1; }
echo -n "2a) 无策略 baseline: "; check
kubectl -n nettest apply -f - >/dev/null <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: default-deny-ingress
  namespace: nettest
spec:
  podSelector: {}
  policyTypes: ["Ingress"]
EOF
sleep 4
echo -n "2b) deny-all 后: "; check
kubectl -n nettest apply -f - >/dev/null <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-client-to-web
  namespace: nettest
spec:
  podSelector:
    matchLabels:
      app: web
  policyTypes: ["Ingress"]
  ingress:
  - from:
    - podSelector:
        matchLabels:
          app: client
EOF
sleep 4
echo -n "2c) allow app=client 后: "; check
echo "-- cleanup --"
kubectl delete ns nettest --wait=false >/dev/null 2>&1
echo done
