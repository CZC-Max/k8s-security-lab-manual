#!/bin/bash
# Kubernetes Goat 端口转发（systemd 常驻）：0.0.0.0:1230~1236 -> 各场景 Service
export KUBECONFIG=${KUBECONFIG:-/etc/kubernetes/admin.conf}

# 本地端口  命名空间          Service                          远程端口
FORWARDS=(
  "1230 goat svc/build-code-service 3000"
  "1231 goat svc/health-check-service 80"
  "1232 goat svc/internal-proxy-api-service 3000"
  "1233 goat svc/system-monitor-service 8080"
  "1234 goat svc/kubernetes-goat-home-service 80"
  "1235 goat svc/poor-registry-service 5000"
  "1236 big-monolith svc/hunger-check-service 8080"
)

for item in "${FORWARDS[@]}"; do
  read -r lp ns svc rp <<< "$item"
  (
    while true; do
      kubectl port-forward --address 0.0.0.0 -n "$ns" "$svc" "$lp:$rp" >/dev/null 2>&1
      sleep 3
    done
  ) &
done

trap 'kill 0' TERM INT
wait
