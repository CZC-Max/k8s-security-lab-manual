#!/bin/bash
for h in lab-master2 lab-master3; do
  ssh -o BatchMode=yes root@$h 'cat > /etc/ceph/ceph.client.admin.keyring && chmod 600 /etc/ceph/ceph.client.admin.keyring' < /etc/ceph/ceph.client.admin.keyring && echo "keyring -> $h ok"
done
echo "-- master3 cli --"
ssh -o BatchMode=yes root@lab-master3 'ceph -s 2>&1 | head -8'
echo "-- time sync --"
ceph time-sync-status 2>&1 | head -8
