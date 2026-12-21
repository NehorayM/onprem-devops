#!/bin/bash
# Build a UEFI-bootable ESXi 8 installer on the WD My Passport (wipes it).
set -euo pipefail
ISO=/home/nehoray/Downloads/VMware-VMvisor-Installer-8.0U3e-24677879.x86_64.iso
DISK=/dev/disk/by-id/usb-WD_My_Passport_0748_57584331454331574A565239-0:0

# safety: must be a USB disk around 465G
DEV=$(readlink -f "$DISK"); NAME=$(basename "$DEV")
[ "$(lsblk -dno TRAN "$DEV")" = usb ] || { echo "NOT USB, abort"; exit 1; }
SIZE=$(lsblk -dbno SIZE "$DEV"); [ "$SIZE" -gt 400000000000 ] && [ "$SIZE" -lt 520000000000 ] || { echo "unexpected size, abort"; exit 1; }
echo "== target $DEV ($(lsblk -dno MODEL "$DEV"))"

echo "== 1/6 unmount"
for p in $(lsblk -lnpo NAME "$DEV" | tail -n +2); do umount "$p" 2>/dev/null || true; done

echo "== 2/6 wipe old partition table"
wipefs -a "$DEV" >/dev/null

echo "== 3/6 new GPT + one 8GB FAT32 EFI partition"
parted -s "$DEV" mklabel gpt mkpart ESXI fat32 1MiB 8GiB set 1 esp on
partprobe "$DEV"; udevadm settle; sleep 2
PART=$(lsblk -lnpo NAME "$DEV" | sed -n 2p)
mkfs.vfat -F 32 -n ESXI8 "$PART" >/dev/null

echo "== 4/6 copy installer files"
T=$(mktemp -d); mkdir "$T/iso" "$T/usb"
mount -o loop,ro "$ISO" "$T/iso"
mount "$PART" "$T/usb"
cp -rT "$T/iso" "$T/usb"
cp "$T/usb/isolinux.cfg" "$T/usb/syslinux.cfg"
sync

echo "== 5/6 verify copy"
if diff -rq "$T/iso" "$T/usb" | grep -v syslinux.cfg; then echo "VERIFY FAILED"; RC=1; else echo "files match"; RC=0; fi
ls "$T/usb/efi/boot"

echo "== 6/6 unmount"
umount "$T/usb" "$T/iso"; rmdir "$T/iso" "$T/usb" "$T"
lsblk -o NAME,SIZE,FSTYPE,LABEL "$DEV"
[ $RC = 0 ] && echo "ESXI USB READY"
