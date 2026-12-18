set -uo pipefail

echo "== 1) PSA: default 命名空间打 restricted =="
kubectl label ns default \
  pod-security.kubernetes.io/enforce=restricted \
  pod-security.kubernetes.io/enforce-version=v1.30 \
  pod-security.kubernetes.io/audit=restricted \
  pod-security.kubernetes.io/warn=restricted --overwrite >/dev/null
kubectl get ns default --show-labels | tail -1

echo "== 2) NetworkPolicy 生效测试 =="
kubectl delete ns nettest --ignore-not-found >/dev/null 2>&1
kubectl create ns nettest >/dev/null
kubectl -n nettest run web --image=docker.m.daocloud.io/library/busybox:1.36 --labels app=web -- sh -c 'httpd -f -p 8080' >/dev/null
kubectl -n nettest run client --image=docker.m.daocloud.io/library/busybox:1.36 --labels app=client -- sleep 900 >/dev/null
kubectl -n nettest wait --for=condition=Ready pod/web pod/client --timeout=90s >/dev/null 2>&1
WIP=$(kubectl -n nettest get pod web -o jsonpath='{.status.podIP}')
echo "web pod ip: $WIP"

echo -n "2a) 无策略时 client->web: "
kubectl -n nettest exec client -- wget -qO- -T 3 http://$WIP:8080/ >/dev/null 2>&1 && echo "OK (通)" || echo "FAIL (不通)"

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
echo -n "2b) deny-all 后 client->web: "
kubectl -n nettest exec client -- wget -qO- -T 3 http://$WIP:8080/ >/dev/null 2>&1 && echo "仍通 (策略没生效!)" || echo "不通 (策略生效 ✅)"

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
echo -n "2c) allow app=client 后 client->web: "
kubectl -n nettest exec client -- wget -qO- -T 3 http://$WIP:8080/ >/dev/null 2>&1 && echo "通 (白名单生效 ✅)" || echo "仍不通"

echo "== 3) 清理 =="
kubectl delete ns nettest --wait=false >/dev/null 2>&1
echo done
