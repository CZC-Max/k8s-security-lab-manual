set -euo pipefail
mkdir -p /etc/kubernetes/audit
cat > /etc/kubernetes/audit/policy.yaml <<'EOF'
apiVersion: audit.k8s.io/v1
kind: Policy
omitStages:
  - RequestReceived
rules:
  - level: RequestResponse
    resources:
      - group: ""
        resources: ["secrets", "configmaps", "serviceaccounts", "pods/exec", "pods/portforward"]
  - level: Metadata
    omitStages:
      - RequestReceived
EOF

python3 - <<'PY'
import os, shutil
p = '/etc/kubernetes/manifests/kube-apiserver.yaml'
s = open(p).read()
if '--audit-policy-file' in s:
    print('already has audit-policy-file')
else:
    os.makedirs('/root/manifests-bak', exist_ok=True)
    shutil.copy2(p, '/root/manifests-bak/kube-apiserver.yaml.pre-policy')
    anchor = '    - --audit-log-maxsize=100\n'
    assert anchor in s
    s = s.replace(anchor, anchor + '    - --audit-policy-file=/etc/kubernetes/audit/policy.yaml\n', 1)
    vm = '    - mountPath: /var/log/kubernetes\n      name: audit-log\n'
    assert vm in s
    s = s.replace(vm, vm + '    - mountPath: /etc/kubernetes/audit\n      name: audit-policy\n      readOnly: true\n', 1)
    vol = '  - hostPath:\n      path: /var/log/kubernetes\n      type: DirectoryOrCreate\n    name: audit-log\n'
    assert vol in s
    s = s.replace(vol, vol + '  - hostPath:\n      path: /etc/kubernetes/audit\n      type: DirectoryOrCreate\n    name: audit-policy\n', 1)
    open(p, 'w').write(s)
    print('patched audit-policy-file')
PY

touch /etc/kubernetes/manifests/kube-apiserver.yaml
sleep 50
echo "== $(hostname) =="
kubectl -n kube-system get pod kube-apiserver-$(hostname) -o jsonpath='{.spec.containers[0].command}' 2>&1 | grep -oE 'audit-policy-file=[^"]*' | head -1 || true
echo "-- generate requests --"
kubectl get nodes >/dev/null 2>&1 || true
kubectl get pods -A >/dev/null 2>&1 || true
sleep 3
ls -l /var/log/kubernetes/ 2>&1 | tail -3
echo "-- audit lines --"
wc -l /var/log/kubernetes/audit.log 2>/dev/null || true
tail -c 300 /var/log/kubernetes/audit.log 2>/dev/null | cut -c1-260
echo
