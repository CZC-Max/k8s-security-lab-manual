#!/bin/bash
set -euo pipefail
shopt -s nullglob
for f in /tmp/goat-tars/*.tar; do
  echo "== import $(basename "$f")"
  ctr -n k8s.io images import "$f" >/dev/null
done
echo "== images now:"
ctr -n k8s.io images ls | grep -E "madhuakula|busybox|kube-bench" | awk '{print $1}'
