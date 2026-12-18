echo "-- kubelet recent --"
journalctl -u kubelet -n 25 --no-pager | grep -iE "apiserver|manifest|yaml|error|Failed" | tail -8
echo "-- dir --"
ls -la /etc/kubernetes/manifests/
echo "-- yaml check --"
python3 - <<'PY'
try:
    import yaml
except Exception as e:
    print('no yaml module:', e)
    raise SystemExit(0)
for f in ['kube-apiserver.yaml', 'kube-controller-manager.yaml', 'kube-scheduler.yaml']:
    p = '/etc/kubernetes/manifests/' + f
    try:
        d = yaml.safe_load(open(p))
        sp = d['spec']
        print(f, 'yaml OK containers=', len(sp['containers']), 'vols=', [v['name'] for v in sp['volumes']])
    except Exception as e:
        print(f, 'YAML FAIL:', e)
PY
