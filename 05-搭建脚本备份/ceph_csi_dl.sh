#!/usr/bin/env bash
set -u
mkdir -p /root/ceph-csi
cd /root/ceph-csi
BASE="https://raw.githubusercontent.com/ceph/ceph-csi/v3.12.0/deploy/rbd/kubernetes"
for f in csi-config-map.yaml csi-nodeplugin-rbac.yaml csi-provisioner-rbac.yaml csi-rbdplugin-provisioner.yaml csi-rbdplugin.yaml csidriver.yaml; do
  if [ ! -s "$f" ]; then
    curl -fsSL --max-time 40 --retry 2 -o "$f" "$BASE/$f" && echo "ok $f $(wc -l < $f)" || echo "FAIL $f"
  else
    echo "have $f"
  fi
done
echo "-- image lines --"
grep -nE "image:" *.yaml | head -20
echo "-- configmap head --"
head -20 csi-config-map.yaml
echo "-- provisioner image block --"
grep -n -B2 -A2 "image:" csi-rbdplugin-provisioner.yaml | head -40
