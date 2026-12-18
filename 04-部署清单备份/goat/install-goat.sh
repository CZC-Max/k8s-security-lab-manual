#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export KUBECONFIG=${KUBECONFIG:-/etc/kubernetes/admin.conf}

echo "== 1. goat 命名空间（PSA=privileged）"
kubectl apply -f 00-goat-namespace.yaml

echo "== 2. insecure-rbac（kube-system superadmin SA，官方原始内容）"
kubectl apply -f 01-insecure-rbac.yaml

for f in 02-batch-check.yaml 03-build-code.yaml 04-cache-store.yaml 05-health-check.yaml \
         06-hunger-check.yaml 07-internal-proxy.yaml 08-kubernetes-goat-home.yaml \
         09-poor-registry.yaml 10-system-monitor.yaml 11-hidden-in-layers.yaml; do
  echo "== apply $f"
  kubectl apply -f "$f"
done

echo "== 3. helm 安装 metadata-db（装进 goat 命名空间，短名 metadata-db 才可被同命名空间 Pod 解析）"
helm upgrade --install metadata-db ./metadata-db -n goat --set image.pullPolicy=IfNotPresent

echo "== DONE"
kubectl get pods -A -o wide | grep -E "goat|big-monolith|secure-middleware|superadmin" || true
