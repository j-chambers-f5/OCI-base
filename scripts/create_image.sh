#!/bin/bash
set -e

# --- Main Script Logic ---

modprobe nbd max_part=8

# Connect the nbd device (cleanup function will handle disconnect)
qemu-nbd --connect=/dev/nbd0 --format=qcow2 ${QCOW2_FILENAME}

# Wait for the device to be ready and partitions to be recognized
sleep 3
partprobe /dev/nbd0 2>/dev/null || true

# Activate LVM volumes
pvscan
vgscan
lvscan
vgchange -ay

sleep 1

# Create mount points and mount the filesystems
mkdir -p /mnt/bigip-root /mnt/bigip-usr
mount /dev/vg-db-vda/set.1.root /mnt/bigip-root
mount /dev/vg-db-vda/set.1._usr /mnt/bigip-usr

echo "--- Modifying image ---"

sed -i 's/^datasource_list:.*$/datasource_list: [ Oracle, ConfigDrive ]/' /mnt/bigip-root/etc/cloud/cloud.cfg

cat > "/mnt/bigip-root/etc/cloud/cloud.cfg.d/99_oracle_fix.cfg" << 'EOF'
datasource:
  Oracle:
    metadata_urls: ['http://169.254.169.254/opc/v1/', 'http://169.254.169.254/opc/v2/']
    timeout: 10
    max_wait: 30
    retries: 5
EOF

sed -i '980s/capture=True)/capture=True, rcs=[0, 2])/' /mnt/bigip-usr/lib/python2.7/site-packages/cloudinit/net/__init__.py
sed -i '1003s/capture=True)/capture=True, rcs=[0, 2])/' /mnt/bigip-usr/lib/python2.7/site-packages/cloudinit/net/__init__.py

mkdir -p /mnt/bigip-root/etc/sysconfig/network-scripts
cat > "/mnt/bigip-root/etc/sysconfig/network-scripts/route-mgmt" << 'EOF'
169.254.169.254 via 10.0.0.1 dev mgmt
EOF

echo "--- Image modification complete ---"

echo "--- Running cleanup ---"

# Unmount filesystems, ignoring errors if they're not mounted
umount /mnt/bigip-usr >/dev/null 2>&1 || true
umount /mnt/bigip-root >/dev/null 2>&1 || true

vgchange -an vg-db-vda >/dev/null 2>&1 || true

sleep 1

# Disconnect NBD device
qemu-nbd --disconnect /dev/nbd0 >/dev/null 2>&1 || true

# Clean up mount point directories
rm -rf /mnt/bigip-root /mnt/bigip-usr

echo "--- Cleanup complete ---"