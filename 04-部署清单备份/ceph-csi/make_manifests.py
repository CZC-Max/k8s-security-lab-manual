# 已脱敏：FSID、mon 地址是占位符（<CEPH_FSID>、<MASTERx_IP>），运行前先在文件里替换
import os, re

src = os.path.expandvars(r'%USERPROFILE%\ceph-csi')
dst = os.path.join(src, 'final')
os.makedirs(dst, exist_ok=True)

FSID = '<CEPH_FSID>'


def rw(name, fn):
    p = os.path.join(src, name)
    s = open(p, encoding='utf-8').read()
    out = fn(s)
    return out


def ns_sub(s):
    return s.replace('namespace: default', 'namespace: ceph-csi')


def img_sub(s):
    s = s.replace('quay.io/cephcsi/cephcsi:v3.12.0', 'quay.m.daocloud.io/cephcsi/cephcsi:v3.12.0')
    s = s.replace('registry.k8s.io/sig-storage/', 'k8s.m.daocloud.io/sig-storage/')
    return s


files = {}


def add(name, content):
    p = os.path.join(dst, name)
    open(p, 'w', encoding='utf-8', newline='\n').write(content)
    files[name] = len(content)


add('00-namespace.yaml', '''apiVersion: v1
kind: Namespace
metadata:
  name: ceph-csi
  labels:
    pod-security.kubernetes.io/enforce: privileged
    pod-security.kubernetes.io/audit: privileged
    pod-security.kubernetes.io/warn: privileged
''')

add('01-csi-config-map.yaml', f'''apiVersion: v1
kind: ConfigMap
metadata:
  name: ceph-csi-config
  namespace: ceph-csi
data:
  config.json: |-
    [
      {{
        "clusterID": "{FSID}",
        "monitors": [
          "<MASTER1_IP>:6789",
          "<MASTER2_IP>:6789",
          "<MASTER3_IP>:6789"
        ]
      }}
    ]
''')

add('02-ceph-config.yaml', '''apiVersion: v1
kind: ConfigMap
metadata:
  name: ceph-config
  namespace: ceph-csi
data:
  ceph.conf: |
    [global]
    auth_cluster_required = cephx
    auth_service_required = cephx
    auth_client_required = cephx
''')

add('03-kms-config.yaml', '''apiVersion: v1
kind: ConfigMap
metadata:
  name: ceph-csi-encryption-kms-config
  namespace: ceph-csi
data:
  config.json: |-
    {}
''')

# RBAC files
for fn in ('csi-nodeplugin-rbac.yaml', 'csi-provisioner-rbac.yaml'):
    s = rw(fn, ns_sub)
    assert 'namespace: default' not in s
    add('04-' + fn if fn.startswith('csi-node') else '05-' + fn, s)

# csidriver unchanged
s = open(os.path.join(src, 'csidriver.yaml'), encoding='utf-8').read()
add('06-csidriver.yaml', s)

# nodeplugin daemonset
s = rw('csi-rbdplugin.yaml', lambda x: img_sub(ns_sub(x)))
assert 'namespace: default' not in s
assert 'registry.k8s.io' not in s and 'quay.io' not in s
marker = '      priorityClassName: system-node-critical\n'
assert s.count(marker) == 1
s = s.replace(marker, marker + '      tolerations:\n        - operator: Exists\n')
add('07-csi-rbdplugin.yaml', s)

# provisioner deployment
s = rw('csi-rbdplugin-provisioner.yaml', lambda x: img_sub(ns_sub(x)))
assert 'namespace: default' not in s
assert 'registry.k8s.io' not in s and 'quay.io' not in s
assert s.count('  replicas: 3\n') == 1
s = s.replace('  replicas: 3\n', '  replicas: 1\n')
add('08-csi-rbdplugin-provisioner.yaml', s)

add('10-storageclass.yaml', f'''apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: csi-rbd-sc
provisioner: rbd.csi.ceph.com
parameters:
  clusterID: {FSID}
  pool: kubernetes
  imageFeatures: layering
  csi.storage.k8s.io/fstype: ext4
  csi.storage.k8s.io/provisioner-secret-name: csi-rbd-secret
  csi.storage.k8s.io/provisioner-secret-namespace: ceph-csi
  csi.storage.k8s.io/controller-expand-secret-name: csi-rbd-secret
  csi.storage.k8s.io/controller-expand-secret-namespace: ceph-csi
  csi.storage.k8s.io/node-stage-secret-name: csi-rbd-secret
  csi.storage.k8s.io/node-stage-secret-namespace: ceph-csi
reclaimPolicy: Delete
allowVolumeExpansion: true
volumeBindingMode: Immediate
''')

for k in sorted(files):
    print(f'{k:40s} {files[k]}')
