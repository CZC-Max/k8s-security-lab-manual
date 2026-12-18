set -euo pipefail
PENDING=$(kubectl get csr --no-headers | awk '/kubernetes.io\/kubelet-serving/ && /Pending/ {print $1}')
echo "pending: $PENDING"
for c in $PENDING; do
  kubectl certificate approve "$c" | tail -1
done
sleep 5
echo "-- after approve --"
kubectl get csr --no-headers | awk '/kubelet-serving/ {print $1, $3, $6}'
