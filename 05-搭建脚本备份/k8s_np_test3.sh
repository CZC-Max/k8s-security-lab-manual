set -uo pipefail
kubectl delete ns npsec --ignore-not-found >/dev/null 2>&1
kubectl create ns npsec >/dev/null
kubectl -n npsec run web --image=docker.m.daocloud.io/library/busybox:1.36 --labels app=web -- sh -c 'echo ok > /tmp/index.html; httpd -f -p 8080 -h /tmp' >/dev/null
kubectl -n npsec run client --image=docker.m.daocloud.io/library/busybox:1.36 --labels app=client -- sleep 900 >/dev/null
kubectl -n npsec wait --for=condition=Ready pod/web pod/client --timeout=60s >/dev/null 2>&1
sleep 3
WIP=$(kubectl -n npsec get pod web -o jsonpath='{.status.podIP}')
echo "WIP=$WIP"
check() { kubectl -n npsec exec client -- nc -z -w 3 $WIP 8080 >/dev/null 2>&1 && echo "通 (rc=0)" || echo "不通"; }
echo -n "2a) 无策略 baseline:      "; check

kubectl -n npsec apply -f - >/dev/null <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: default-deny-ingress
  namespace: npsec
spec:
  podSelector: {}
  policyTypes: ["Ingress"]
EOF
sleep 4
echo -n "2b) deny-all 后:          "; check

kubectl -n npsec apply -f - >/dev/null <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-client-to-web
  namespace: npsec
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
echo -n "2c) allow app=client 后:  "; check

echo "-- cleanup --"
kubectl delete ns npsec --wait=false >/dev/null 2>&1
echo done
