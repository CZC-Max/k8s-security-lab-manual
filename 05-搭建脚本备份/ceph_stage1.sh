#!/bin/bash
set -e
mkdir -p /etc/apt/keyrings
if [ ! -f /etc/apt/keyrings/ceph.gpg ]; then
  curl -fsSL --retry 3 https://mirrors.tuna.tsinghua.edu.cn/ceph/keys/release.asc -o /tmp/ceph.asc
  gpg --dearmor --yes -o /etc/apt/keyrings/ceph.gpg /tmp/ceph.asc
  chmod a+r /etc/apt/keyrings/ceph.gpg
fi
echo "deb [signed-by=/etc/apt/keyrings/ceph.gpg] https://mirrors.tuna.tsinghua.edu.cn/ceph/debian-reef jammy main" > /etc/apt/sources.list.d/ceph.list
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y cephadm ceph-common lvm2 podman
echo "== $(hostname) =="
cephadm --version | head -1
podman --version
echo "repo: $(cat /etc/apt/sources.list.d/ceph.list)"
