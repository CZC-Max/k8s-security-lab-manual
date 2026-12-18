#!/usr/bin/env bash
set -e
cd /root/ceph-csi-final
kubectl apply -f 00-namespace.yaml
KEY=$(ceph auth get-key client.kubernetes)
cat > 09-secret.yaml <<EOF
apiVersion: v1
kind: Secret
metadata:
  name: csi-rbd-secret
  namespace: ceph-csi
stringData:
  userID: kubernetes
  userKey: ${KEY}
EOF
for f in 01-csi-config-map.yaml 02-ceph-config.yaml 03-kms-config.yaml \
         04-csi-nodeplugin-rbac.yaml 05-csi-provisioner-rbac.yaml 06-csidriver.yaml \
         09-secret.yaml 10-storageclass.yaml \
         07-csi-rbdplugin.yaml 08-csi-rbdplugin-provisioner.yaml; do
  echo "apply $f"
  kubectl apply -f "$f" 2>&1 | tail -1
done
echo "-- storageclass --"
kubectl get sc
echo "-- pods (might still be pulling) --"
sleep 5
kubectl -n ceph-csi get pods -o wide 2>&1 | tail -15
