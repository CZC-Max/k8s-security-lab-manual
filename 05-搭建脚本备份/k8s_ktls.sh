set -euo pipefail
CFG=/var/lib/kubelet/config.yaml
if ! grep -q '^serverTLSBootstrap:' "$CFG"; then
  printf '\nserverTLSBootstrap: true\n' >> "$CFG"
fi
chmod 600 "$CFG"
systemctl restart kubelet
sleep 8
echo "== $(hostname) =="
grep -n 'serverTLSBootstrap' "$CFG"
systemctl is-active kubelet
