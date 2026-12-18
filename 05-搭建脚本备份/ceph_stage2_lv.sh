#!/bin/bash
set -e
if [ ! -b /dev/ubuntu-vg/osd0 ]; then
  lvcreate -y -L 20G -n osd0 ubuntu-vg >/dev/null
  echo "created LV osd0"
else
  echo "LV osd0 already exists"
fi
ls -l /dev/ubuntu-vg/osd0
vgs -o vg_name,vg_size,vg_free --units g --noheadings | tail -1
