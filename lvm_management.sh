#!/usr/bin/env bash
# Project 4: Disk Partitioning and Logical Volume Management
# Reconstructed from Project_4_LVM_Report (1).docx.
# Ubuntu disposable VM only; attach two NEW blank virtual disks first.
# Install: sudo apt install lvm2 fdisk parted e2fsprogs util-linux
# Run: sudo bash lvm_management.sh
set -Eeuo pipefail
VG=vg_project
LV=/dev/$VG/lv_data
MNT=/mnt/lvm_data
LOG=/var/log/lvm_management.log
fail() { echo "ERROR: $*" >&2; exit 1; }
[[ $EUID == 0 ]] || fail 'Run with sudo.'
for cmd in fdisk lsblk wipefs blkid partprobe udevadm pvcreate vgcreate lvcreate pvs vgs lvs mkfs.ext4 mount umount mountpoint findmnt lvextend lvreduce resize2fs e2fsck vgextend pvmove vgreduce pvremove sha256sum blockdev flock; do
 command -v "$cmd" >/dev/null || fail "Missing command: $cmd"
done
umask 077
exec 9>/run/lock/lvm_project.lock
flock -n 9 || fail 'Another project session is running.'
log() { printf '%s %s\n' "$(date -Is)" "$*" | tee -a "$LOG"; }
trap 'log "Command failed at line $LINENO; stopping. Inspect storage before retrying."' ERR
confirm() { local answer; read -r -p "Type $1 to continue: " answer; [[ $answer == "$1" ]] || fail 'Cancelled.'; }
status() { lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS; pvs; vgs; lvs; if mountpoint -q "$MNT"; then df -h "$MNT"; fi; }
blank_disk() {
 local d=$1 sig tree
 [[ $d =~ ^/dev/(sd[a-z]+|vd[a-z]+|nvme[0-9]+n[0-9]+)$ && -b $d ]] || fail 'Select a whole virtual disk.'
 [[ $(lsblk -dn -o TYPE "$d") == disk ]] || fail 'Not a disk.'
 tree=$(lsblk -nr -o TYPE "$d"); [[ $tree == disk ]] || fail 'Disk already has partitions or dependent devices.'
 [[ -z $(lsblk -nr -o MOUNTPOINTS "$d") ]] || fail 'Disk is mounted.'
 sig=$(wipefs -n --noheadings -o TYPE "$d"); [[ -z $sig ]] || fail 'Existing disk signature detected.'
 [[ $(blockdev --getsize64 "$d") -ge 2147483648 ]] || fail 'Disk must be at least 2 GiB.'
 [[ $(blockdev --getsize64 "$d") -lt 2199023255552 ]] || fail 'This MBR lab supports disks below 2 TiB.'
 lsblk -o NAME,SIZE,MODEL,SERIAL,TYPE,MOUNTPOINTS "$d"
 confirm "ERASE-$d"
}
partition() {
 local d=$1
 # Explicit DOS/MBR table, primary partition 1, Linux LVM type 8e.
 printf 'o\nn\np\n1\n\n\nt\n8e\nw\n' | fdisk "$d" >&2
 partprobe "$d"; udevadm settle
 PART="${d}1"; [[ $d == *[0-9] ]] && PART="${d}p1"
 [[ -b $PART ]] || fail 'Partition not found.'
 [[ $(lsblk -dn -o PARTTYPE "$PART") == 0x8e ]] || fail 'Unexpected partition type.'
}
require_lv() { [[ -b $LV ]] || fail 'Project LV not found.'; [[ $(blkid -s TYPE -o value "$LV") == ext4 ]] || fail 'Only ext4 supported.'; }
require_mount() { require_lv; mountpoint -q "$MNT" || fail 'Project volume not mounted.'; [[ $(findmnt -n -o MAJ:MIN --mountpoint "$MNT") == "$(lsblk -dn -o MAJ:MIN "$LV")" ]] || fail 'Wrong filesystem mounted.'; }
mount_lv() { require_lv; mkdir -p "$MNT"; [[ ! -L $MNT ]] || fail 'Mountpoint is a symlink.'; if mountpoint -q "$MNT"; then require_mount; else [[ -z $(ls -A "$MNT") ]] || fail 'Mount directory is not empty.'; mount "$LV" "$MNT"; fi; }
setup() {
 local disk
 if vgs "$VG" >/dev/null 2>&1; then fail 'Project VG already exists; refusing to overwrite.'; fi
 lsblk; read -r -p 'NEW blank disk (e.g. /dev/sdb): ' disk
 blank_disk "$disk"; partition "$disk"
 pvcreate "$PART"; vgcreate "$VG" "$PART"; lvcreate -L 1G -n lv_data "$VG"
 mkfs.ext4 "$LV"; mount_lv
 printf 'LVM Data Integrity Test\n' > "$MNT/test.txt"
 log 'Created project LV and test file.'; status
}
checksum() { require_mount; [[ -f $MNT/test.txt && ! -L $MNT/test.txt ]] || fail 'Test file missing or unsafe.'; sha256sum "$MNT/test.txt"; }
extend() { require_mount; local before; before=$(checksum); confirm EXTEND; lvextend -r -L +500M "$LV"; [[ $(checksum) == "$before" ]] || fail 'Checksum mismatch.'; log 'Extended LV by 500 MiB; test checksum matches.'; status; }
check_fs() { local rc=0; e2fsck -f -p "$LV" || rc=$?; (( rc <= 1 )) || fail "Filesystem check failed ($rc)."; }
shrink() {
 require_mount; local before size
 before=$(checksum); size=$(blockdev --getsize64 "$LV")
 (( size > 1300*1024*1024 )) || fail 'LV must exceed 1300 MiB; extend first.'
 echo 'Back up all data first. Disposable test LV only. Target filesystem 1200 MiB, LV 1300 MiB.'
 confirm SHRINK-TEST-LV
 umount "$MNT"
 [[ -z $(lsblk -dn -o MOUNTPOINTS "$LV") ]] || fail 'LV still mounted elsewhere.'
 check_fs; resize2fs "$LV" 1200M
 # Reduce only after resize2fs succeeds; retain 100 MiB margin.
 lvreduce -L 1300M "$LV"
 check_fs; resize2fs "$LV"; mount_lv
 [[ $(checksum) == "$before" ]] || fail 'Checksum mismatch.'
 log 'Shrink completed; test checksum matches.'; status
}
migrate() {
 require_mount; local src disk before group used free
 before=$(checksum); pvs
 read -r -p 'Source PV partition (e.g. /dev/sdb1): ' src
 [[ -b $src ]] || fail 'Invalid source PV.'
 group=$(pvs --noheadings -o vg_name "$src" | xargs); [[ $group == "$VG" ]] || fail 'Source is not in project VG.'
 read -r -p 'NEW blank destination disk (e.g. /dev/sdc): ' disk
 blank_disk "$disk"; partition "$disk"; pvcreate "$PART"; vgextend "$VG" "$PART"
 used=$(pvs --noheadings --nosuffix --units b -o pv_used "$src" | xargs)
 free=$(pvs --noheadings --nosuffix --units b -o pv_free "$PART" | xargs)
 awk -v u="$used" -v f="$free" 'BEGIN {exit !(f>=u)}' || fail 'Destination lacks free space.'
 pvmove "$src" "$PART"
 [[ $(checksum) == "$before" ]] || fail 'Checksum mismatch; source not removed.'
 used=$(pvs --noheadings --nosuffix --units b -o pv_used "$src" | xargs)
 awk -v u="$used" 'BEGIN {exit !(u==0)}' || fail 'Source still contains allocated extents.'
 confirm REMOVE-EMPTY-PV
 vgreduce "$VG" "$src"; pvremove "$src"
 log 'Migration completed; test checksum matches.'; status
}
while true; do
 cat <<'MENU'

PROJECT 4 - LVM MANAGEMENT
1. Identify disks and show LVM status
2. Partition blank disk and create project LV
3. Mount project LV
4. Extend LV by 500 MiB
5. Shrink test LV to 1300 MiB
6. Migrate to second blank disk
7. Verify test file checksum
8. View activity log
9. Exit
MENU
 read -r -p 'Choice: ' choice || exit 0
 case $choice in
 1) status; fdisk -l;;
 2) setup;; 3) mount_lv;; 4) extend;; 5) shrink;; 6) migrate;;
 7) checksum;; 8) tail -n 40 "$LOG" 2>/dev/null || true;; 9) exit 0;; *) echo 'Invalid choice.';;
 esac
done
