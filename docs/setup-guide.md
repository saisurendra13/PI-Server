# Pi 3B+ Server — Full Setup Guide

This guide covers the complete deployment of a production-grade server on a Raspberry Pi 3B+, from OS flashing to service deployment.

---

## Table of Contents

1. [OS Installation (Headless)](#1-os-installation-headless)
2. [First Boot & SSH Access](#2-first-boot--ssh-access)
3. [User Management & Hardening](#3-user-management--hardening)
4. [SSH Hardening](#4-ssh-hardening)
5. [Firewall & Intrusion Prevention](#5-firewall--intrusion-prevention)
6. [HDD Setup & Persistent Mounting](#6-hdd-setup--persistent-mounting)
7. [WireGuard VPN](#7-wireguard-vpn)
8. [NAS Services (Samba & NFS)](#8-nas-services-samba--nfs)
9. [Docker & Portainer](#9-docker--portainer)
10. [Production Verification](#10-production-verification)

---

## 1. OS Installation (Headless)

**Tool:** [Raspberry Pi Imager](https://www.raspberrypi.com/software/)

**OS:** Ubuntu Server 22.04 LTS (64-bit)

In the **Advanced Settings** (gear icon ⚙️), configure:

| Setting | Value |
|---------|-------|
| Hostname | `pi-server` |
| Username | `pi-bootstrap` |
| SSH | Enable — Password Authentication |
| Wi-Fi | Your SSID + Password (for initial access) |
| Timezone | `Asia/Kolkata` (or your region) |
| Keyboard | `us` |

Flash the SD card, insert into the Pi, and power on.

---

## 2. First Boot & SSH Access

Discover the Pi's IP via your router's DHCP table, or use mDNS:

```bash
ping pi-server.local
```

Connect via SSH:

```bash
ssh pi-bootstrap@pi-server.local
```

Update the system immediately after first login:

```bash
sudo apt update && sudo apt upgrade -y
sudo reboot
```

---

## 3. User Management & Hardening

Create the production admin account and lock the bootstrap account.

```bash
# Create production admin
sudo adduser admin
sudo usermod -aG sudo admin

# Verify admin sudo works — switch user first
su - admin
sudo whoami   # should return: root

# Lock the bootstrap account
sudo passwd -l pi-bootstrap
```

---

## 4. SSH Hardening

Copy your local SSH public key to the server:

```bash
# Run this on your LOCAL machine
ssh-copy-id -p 22 admin@pi-server.local
```

Then harden the SSH daemon on the Pi. Edit `/etc/ssh/sshd_config`:

```bash
sudo nano /etc/ssh/sshd_config
```

Apply the following settings:

```
Port 2222
PermitRootLogin no
PasswordAuthentication no
PubkeyAuthentication yes
X11Forwarding no
AllowUsers admin
```

Restart SSH:

```bash
sudo systemctl restart sshd
```

> ⚠️ **Test your new SSH connection in a new terminal before closing the old session:**
> ```bash
> ssh -p 2222 admin@pi-server.local
> ```

---

## 5. Firewall & Intrusion Prevention

```bash
sudo apt install ufw fail2ban unattended-upgrades -y

# Firewall rules
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow 2222/tcp     # Custom SSH port
sudo ufw allow 51820/udp    # WireGuard VPN
sudo ufw enable

# Verify
sudo ufw status verbose
```

Enable automatic security updates:

```bash
sudo dpkg-reconfigure --priority=low unattended-upgrades
```

---

## 6. HDD Setup & Persistent Mounting

### Identify the disk

```bash
lsblk
# Your HDD will typically appear as /dev/sda
```

### Partition the disk

```bash
sudo fdisk /dev/sda
```

In `fdisk`, press in order:
- `g` — Create new GPT partition table
- `n` — New partition
- `1` — Partition number
- `Enter` — Accept default start sector
- `Enter` — Accept default end sector (uses full disk)
- `w` — Write and exit

### Format and mount

```bash
sudo mkfs.ext4 /dev/sda1
sudo mkdir /data
sudo chown admin:admin /data
```

### Persistent UUID mount

Get the UUID:

```bash
sudo blkid /dev/sda1
# Note the UUID value, e.g.: UUID="a1b2c3d4-..."
```

Add to `/etc/fstab`:

```bash
sudo nano /etc/fstab
```

Append:

```
UUID=your-uuid-here   /data   ext4   defaults,nofail,noatime   0 2
```

> The `nofail` flag prevents boot failure if the HDD is disconnected — critical for remote access.

Test the mount:

```bash
sudo mount -a
df -h | grep /data
```

### Install disk health tools

```bash
sudo apt install smartmontools hdparm -y

# Run a health check (do this monthly)
sudo smartctl -a /dev/sda
```

---

## 7. WireGuard VPN

### Installation

```bash
sudo apt install wireguard -y
```

### Key generation

```bash
wg genkey | tee /etc/wireguard/privatekey | wg pubkey > /etc/wireguard/publickey
chmod 600 /etc/wireguard/privatekey
cat /etc/wireguard/privatekey   # Save this securely
cat /etc/wireguard/publickey    # This goes into client configs
```

### Server configuration

Copy the example config:

```bash
sudo cp /path/to/repo/config/wg0.conf.example /etc/wireguard/wg0.conf
sudo nano /etc/wireguard/wg0.conf
```

Fill in your server private key and client public key (see `config/wg0.conf.example`).

### Enable WireGuard

```bash
sudo systemctl enable wg-quick@wg0
sudo systemctl start wg-quick@wg0
sudo systemctl is-active wg-quick@wg0
```

### Router configuration

Forward **only UDP port 51820** to your Pi's local IP. Do not forward port 2222.

### DDNS (if no static IP)

If your ISP gives you a dynamic public IP, register a free DDNS hostname (e.g., `yourname.ddns.net`) and use that as the `Endpoint` in your client config.

### Connecting

Once connected via VPN, SSH into the server using the VPN IP:

```bash
ssh -p 2222 admin@10.10.10.1
```

---

## 8. NAS Services (Samba & NFS)

### Samba (SMB — Windows/macOS)

```bash
sudo apt install samba -y
sudo cp /path/to/repo/config/smb.conf.example /etc/samba/smb.conf
sudo smbpasswd -a admin
sudo systemctl restart smbd
```

Connect from Windows: `\\10.10.10.1\data`
Connect from macOS: `smb://10.10.10.1/data`

### NFS (Linux clients)

```bash
sudo apt install nfs-kernel-server -y
echo '/data *(rw,sync,no_subtree_check)' | sudo tee -a /etc/exports
sudo exportfs -a
sudo systemctl restart nfs-kernel-server
```

Mount on client:

```bash
sudo mount 10.10.10.1:/data /mnt/pidata
```

---

## 9. Docker & Portainer

Run the install script:

```bash
chmod +x scripts/install_docker.sh
./scripts/install_docker.sh
```

Access Portainer at: `http://10.10.10.1:9000` (via VPN only)

---

## 10. Production Verification

Run all checks after initial deployment and after every major change:

```bash
# Storage
df -h
lsblk

# Firewall — only 2222/tcp and 51820/udp should show ALLOW
sudo ufw status verbose

# VPN tunnel
sudo systemctl is-active wg-quick@wg0
sudo wg show

# System uptime and load
uptime

# HDD health
sudo smartctl -a /dev/sda

# Docker containers
docker ps
```

---

## Troubleshooting

| Issue | Fix |
|-------|-----|
| Can't SSH after changing port | Check `ufw allow 2222/tcp` was run before restarting sshd |
| HDD not mounting on boot | Check UUID in `/etc/fstab` matches `sudo blkid` output |
| WireGuard handshake fails | Verify UDP 51820 is forwarded on router; check client public key in `wg0.conf` |
| Pi shows undervoltage warning | Switch to the official 5V/2.5A adapter; use a powered HDD enclosure |
| Docker permission denied | Log out and back in after `usermod -aG docker admin` |
