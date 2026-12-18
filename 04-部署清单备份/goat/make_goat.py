# 已脱敏：host_ip 默认值是占位符 <MASTER1_IP>，运行前替换为你的 master1 IP
import os
import yaml

SRC = os.path.expandvars(r'%USERPROFILE%\goat-src\kubernetes-goat-master\scenarios')
DST = os.path.expandvars(r'%USERPROFILE%\goat-deploy\final')
GOAT_NS = 'goat'

NS_DOC = {
    'apiVersion': 'v1',
    'kind': 'Namespace',
    'metadata': {
        'name': GOAT_NS,
        'labels': {
            'pod-security.kubernetes.io/enforce': 'privileged',
            'pod-security.kubernetes.io/audit': 'privileged',
            'pod-security.kubernetes.io/warn': 'privileged',
        },
    },
}

FILES = [
    ('insecure-rbac/setup.yaml', '01-insecure-rbac.yaml', True),
    ('batch-check/job.yaml', '02-batch-check.yaml', False),
    ('build-code/deployment.yaml', '03-build-code.yaml', False),
    ('cache-store/deployment.yaml', '04-cache-store.yaml', False),
    ('health-check/deployment.yaml', '05-health-check.yaml', False),
    ('hunger-check/deployment.yaml', '06-hunger-check.yaml', False),
    ('internal-proxy/deployment.yaml', '07-internal-proxy.yaml', False),
    ('kubernetes-goat-home/deployment.yaml', '08-kubernetes-goat-home.yaml', False),
    ('poor-registry/deployment.yaml', '09-poor-registry.yaml', False),
    ('system-monitor/deployment.yaml', '10-system-monitor.yaml', False),
    ('hidden-in-layers/deployment.yaml', '11-hidden-in-layers.yaml', False),
]

NAMESPACED = {'Deployment', 'Service', 'Job', 'Secret', 'ServiceAccount', 'Role', 'RoleBinding', 'Pod', 'ConfigMap'}


def patch_pod_spec(spec):
    changed = 0
    for key in ('containers', 'initContainers'):
        for c in spec.get(key, []) or []:
            if 'image' in c and 'imagePullPolicy' not in c:
                c['imagePullPolicy'] = 'IfNotPresent'
                changed += 1
    return changed


def process_doc(doc, keep_ns):
    kind = doc.get('kind')
    meta = doc.setdefault('metadata', {})
    if kind == 'Namespace':
        labels = meta.setdefault('labels', {}) or {}
        labels['pod-security.kubernetes.io/enforce'] = 'privileged'
        labels['pod-security.kubernetes.io/audit'] = 'privileged'
        labels['pod-security.kubernetes.io/warn'] = 'privileged'
        meta['labels'] = labels
        return 0
    if not keep_ns and kind in NAMESPACED:
        if meta.get('namespace') in (None, 'default'):
            meta['namespace'] = GOAT_NS
    changed = 0
    spec = doc.get('spec')
    if isinstance(spec, dict):
        tmpl = spec.get('template')
        if isinstance(tmpl, dict) and isinstance(tmpl.get('spec'), dict):
            changed += patch_pod_spec(tmpl['spec'])
    return changed


def patch_internal_proxy(doc):
    """官方清单 info-app 限 50Mi，Flask debug reloader 实测会 OOMKilled(137)，
    这里把两个容器内存/CPU 限额放宽到可用值。"""
    if doc.get('kind') != 'Deployment':
        return
    if doc.get('metadata', {}).get('name') != 'internal-proxy-deployment':
        return
    for c in doc['spec']['template']['spec']['containers']:
        if c['name'] == 'internal-api':
            c['resources'] = {'requests': {'cpu': '30m', 'memory': '64Mi'},
                              'limits': {'cpu': '200m', 'memory': '128Mi'}}
        elif c['name'] == 'info-app':
            c['resources'] = {'requests': {'cpu': '30m', 'memory': '64Mi'},
                              'limits': {'cpu': '200m', 'memory': '160Mi'}}


def patch_home_deployment(doc, host_ip='<MASTER1_IP>'):
    """让首页里的 127.0.0.1:123x 链接在局域网浏览器直接可用：
    用 initContainer 把官方静态页复制到 emptyDir 并替换为宿主机 IP。"""
    if doc.get('kind') != 'Deployment':
        return
    if doc.get('metadata', {}).get('name') != 'kubernetes-goat-home-deployment':
        return
    pspec = doc['spec']['template']['spec']
    main = pspec['containers'][0]
    main['volumeMounts'] = [{'name': 'html-patched', 'mountPath': '/usr/share/nginx/html'}]
    init = {
        'name': 'patch-links',
        'image': main['image'],
        'command': ['sh', '-c',
                    'cp -a /usr/share/nginx/html/. /work/ && '
                    'sed -i "s/127\\.0\\.0\\.1/%s/g" /work/index.html' % host_ip],
        'volumeMounts': [{'name': 'html-patched', 'mountPath': '/work'}],
    }
    pspec.setdefault('initContainers', []).append(init)
    pspec.setdefault('volumes', []).append({'name': 'html-patched', 'emptyDir': {}})


def main():
    os.makedirs(DST, exist_ok=True)
    # 00 namespace
    with open(os.path.join(DST, '00-goat-namespace.yaml'), 'w', encoding='utf-8') as f:
        yaml.safe_dump(NS_DOC, f, sort_keys=False, default_flow_style=False, allow_unicode=True)
    total = 0
    for rel, out, keep_ns in FILES:
        src_path = os.path.join(SRC, rel)
        with open(src_path, 'r', encoding='utf-8') as f:
            docs = [d for d in yaml.safe_load_all(f) if d is not None]
        out_docs = []
        for d in docs:
            if out == '08-kubernetes-goat-home.yaml':
                patch_home_deployment(d)
            if out == '07-internal-proxy.yaml':
                patch_internal_proxy(d)
            total += process_doc(d, keep_ns)
            out_docs.append(d)
        with open(os.path.join(DST, out), 'w', encoding='utf-8') as f:
            yaml.safe_dump_all(out_docs, f, sort_keys=False, default_flow_style=False,
                               allow_unicode=True, explicit_start=True)
        print('wrote', out, 'docs=', len(out_docs))
    print('containers patched with imagePullPolicy:', total)


if __name__ == '__main__':
    main()
