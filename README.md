# Linux System Administration Projects

A collection of five academic Linux administration projects developed as part of the L&T EduTech training programme at Galgotias University. The projects explore Bash scripting, system automation, network diagnostics, backup and recovery, storage management, and boot and logging administration.

## Student details

| Field | Details |
| --- | --- |
| Student | Krishnna Mudgal |
| University | Galgotias University |
| Programme | B.Tech CSE (Cybersecurity) |
| Semester | 3rd Semester |
| Section | 30 |
| Submission | December 2026 |

This repository consolidates group project work for individual academic submission.

## Projects

| No. | Project | Description |
| --- | --- | --- |
| 01 | Automated User Management System | Menu-driven user and group administration, password policies, permissions, ownership, audit logs and reports. |
| 02 | Network Troubleshooting Toolkit | Connectivity testing, DNS resolution, IP configuration, routing, port availability and firewall inspection. |
| 03 | Custom Backup and Restore System | Full and incremental backups, archive restoration, checksum verification and scheduled backups using cron. |
| 04 | Disk Partitioning and LVM | Disk partitioning, physical volumes, volume groups, logical volumes, ext4 filesystems, resizing, physical volume migration and integrity checks. |
| 05 | Customized Linux Boot and Logging System | GRUB configuration, boot performance analysis, system journals, persistent logging and diagnostic reports. |

## Tools and technologies

- Ubuntu Linux, VMware Workstation and VirtualBox
- Bash shell scripting and standard Linux utilities
- `useradd`, `usermod`, `groupadd`, `chage`, `chmod`, `chown`
- `ping`, `traceroute`, `ip`, `ifconfig`, `nslookup`, `dig`, `ss`, `netstat`, `nc`, `iptables`, `nft`
- `tar`, `cron`, `sha256sum`
- `fdisk`, LVM2, ext4
- GRUB, systemd, journald and rsyslog

## Suggested repository layout

```text
README.md
user_management.sh
network_toolkit.sh
backup_restore.sh
lvm_management.sh
Boot_logging.sh
Final_Linux_Administration_Report.pdf
```

The commands below assume the scripts are in the current directory. If you organize them into project folders, enter the appropriate folder first.

## Getting started

Use a disposable Ubuntu virtual machine and take a snapshot before running administrative scripts. Open a terminal in the directory containing the relevant script.

Install dependencies on Ubuntu as needed:

```bash
sudo apt update
sudo apt install bash iputils-ping traceroute iproute2 net-tools dnsutils netcat-openbsd iptables nftables tar gzip cron util-linux lvm2 fdisk parted e2fsprogs rsyslog
```

Email notifications additionally require a configured mail utility. Boot configuration features require a GRUB-based system with systemd.

### 1. User management

```bash
bash -n user_management.sh
sudo bash user_management.sh
```

The utility provides interactive account and group management, password aging, file permissions and activity reporting. Administrative activity is recorded in `/var/log/user_management.log`; reports and backups are stored in `/var/log/user_management_reports` and `/var/backups/user_management`. **Caution:** the delete-user prompt controls home-directory removal, not whether the account itself is deleted. Use disposable test accounts only.

### 2. Network troubleshooting

```bash
bash -n network_toolkit.sh
bash network_toolkit.sh
```

The toolkit provides interactive network diagnostics. The packaged version records timestamped results in `$HOME/network-toolkit-YYYYMMDD-HHMMSS.log`, provides troubleshooting suggestions, and uses `sudo` for firewall inspection. Extract `network-toolkit.zip` first if needed. This packaged version differs from the version demonstrated in the report.

### 3. Backup and restore

```bash
bash -n backup_restore.sh
bash backup_restore.sh
```

The 13-option menu manages backup sources, creates full and incremental GNU tar archives, verifies SHA-256 checksums, restores backup chains, manages cron schedules and displays logs. Configure a test source and create a full backup before incremental backups. Restore into a separate empty test directory.

Default storage: `$HOME/custom_backup_system/`, with `backup/`, `snapshots/`, `logs/backup.log` and `backup_sources.conf`. Optional environment variables: `BACKUP_BASE_DIR` and `ADMIN_EMAIL`.

| Scheduled operation | Schedule (local system time) |
| --- | --- |
| Daily incremental | 02:00 daily |
| Weekly full | 03:00 Sunday |
| Monthly full | 04:00 on the first day |

### 4. Disk partitioning and LVM

```bash
bash -n lvm_management.sh
sudo bash lvm_management.sh
```

The nine-option menu identifies disks, partitions a new blank disk using MBR and Linux LVM type `8e`, creates a PV, VG and LV, mounts ext4, extends or shrinks the LV, migrates data to a second blank disk, checks test-file integrity and displays activity logs.

| Setting | Script value |
| --- | --- |
| Volume group | `vg_project` |
| Logical volume | `lv_data` |
| Mount point | `/mnt/lvm_data` |
| Initial LV | 1 GiB |
| Extension | 500 MiB |
| Shrink target | 1300 MiB LV (filesystem shrunk to 1200 MiB first) |
| Activity log | `/var/log/lvm_management.log` |

Attach two new blank virtual disks (5 GiB each recommended). Inspect device names using `lsblk`; never assume `/dev/sdb` or `/dev/sdc` is safe. The script is reconstructed from the written Project 4 report, not recovered original source. Its sizes differ from the screenshot demonstration (2 GiB to 3 GiB). Shrink and migration are not runtime-verified.

### 5. Boot and logging

```bash
bash -n Boot_logging.sh
sudo bash Boot_logging.sh
```

The utility inspects GRUB settings, kernel parameters, boot performance and system logs. It also supports boot configuration changes, persistent journald storage, rsyslog configuration and report generation.

Boot activity is logged to `/var/log/boot_logging_system.log`, reports to `/var/log/boot_reports`, and the optional custom rsyslog rule writes to `/var/log/boot_project.log`.

## Documentation and validation

The consolidated report, `Final_Linux_Administration_Report.pdf`, contains implementation details, commands, available screenshots, observations and conclusions for all five projects.

- Network troubleshooting: positive and negative execution tests are documented, including successful connectivity, DNS resolution, TCP port checks and expected failures.
- User management and boot/logging: supplied Bash scripts were syntax-checked; full runtime validation is not established.
- Backup and restore: the supplied combined script replaces the earlier documented implementation; its runtime behavior and incremental recovery require verification.
- LVM: reconstructed script available; the report screenshots show creation, extension and test-file copying, but do not establish successful shrinking or physical volume migration. Runtime testing remains pending.
- All five available scripts pass `bash -n` syntax validation; this is not a guarantee of runtime correctness. The consolidated PDF may describe earlier versions of the backup and LVM implementations.

## Safety and responsible use

These projects are intended for educational use in authorized Linux lab environments. Some operations require root privileges and can modify user accounts, filesystems, boot settings or logging services. Review scripts before execution, maintain backups, avoid restoring over existing data, and never run storage or boot modification commands on production systems without appropriate safeguards.

## Acknowledgements

Galgotias University, L&T EduTech, project team members, and the Linux open-source community.
