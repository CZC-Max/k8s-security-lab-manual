set -euo pipefail

# 1) 审计日志目录 + etcd 用户/属主 + kubelet 文件权限 600
mkdir -p /var/log/kubernetes
chmod 700 /var/log/kubernetes
id etcd >/dev/null 2>&1 || useradd -r -U -s /usr/sbin/nologin etcd
chown -R etcd:etcd /var/lib/etcd
chmod 600 /lib/systemd/system/kubelet.service /usr/lib/systemd/system/kubelet.service.d/10-kubeadm.conf /var/lib/kubelet/config.yaml

# 2) 改三个静态 Pod 清单
python3 - <<'PY'
import shutil
base = '/etc/kubernetes/manifests/'

def patch_apiserver():
    p = base + 'kube-apiserver.yaml'
    s = open(p).read()
    if '--audit-log-path' in s:
        print('apiserver already patched')
        return
    shutil.copy2(p, p + '.bak')
    flags = ['--profiling=false',
             '--audit-log-path=/var/log/kubernetes/audit.log',
             '--audit-log-maxage=30',
             '--audit-log-maxbackup=10',
             '--audit-log-maxsize=100',
             '--service-account-extend-token-expiration=false']
    anchor = '    - --secure-port=6443\n'
    assert anchor in s
    s = s.replace(anchor, anchor + ''.join('    - ' + f + '\n' for f in flags), 1)
    vm = '    - mountPath: /etc/kubernetes/pki\n      name: k8s-certs\n      readOnly: true\n'
    assert vm in s
    s = s.replace(vm, vm + '    - mountPath: /var/log/kubernetes\n      name: audit-log\n', 1)
    vol = '  - hostPath:\n      path: /etc/kubernetes/pki\n      type: DirectoryOrCreate\n    name: k8s-certs\n'
    assert vol in s
    s = s.replace(vol, vol + '  - hostPath:\n      path: /var/log/kubernetes\n      type: DirectoryOrCreate\n    name: audit-log\n', 1)
    open(p, 'w').write(s)
    print('apiserver patched')

def patch_other(name, kubeconfig):
    p = base + name
    s = open(p).read()
    if '--profiling=false' in s:
        print(name, 'already patched')
        return
    shutil.copy2(p, p + '.bak')
    anchor = '    - --kubeconfig=' + kubeconfig + '\n'
    assert anchor in s, name + ' anchor missing'
    s = s.replace(anchor, anchor + '    - --profiling=false\n', 1)
    open(p, 'w').write(s)
    print(name, 'patched')

patch_apiserver()
patch_other('kube-controller-manager.yaml', '/etc/kubernetes/controller-manager.conf')
patch_other('kube-scheduler.yaml', '/etc/kubernetes/scheduler.conf')
PY

# 3) 等 apiserver 重新拉起并验收
sleep 25
echo "== $(hostname) =="
kubectl get nodes 2>&1 | tail -5
kubectl -n kube-system get pods --no-headers 2>&1 | grep -E 'apiserver|controller-manager|scheduler' | awk '{print $1,$2,$3}'
echo "-- audit log --"; ls -l /var/log/kubernetes/ 2>&1 | tail -3
echo "-- etcd dir --"; ls -ld /var/lib/etcd
echo "-- perms --"; stat -c '%a %n' /lib/systemd/system/kubelet.service /usr/lib/systemd/system/kubelet.service.d/10-kubeadm.conf /var/lib/kubelet/config.yaml
