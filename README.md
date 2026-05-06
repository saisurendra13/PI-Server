# 🖥️ Raspberry Pi 3B+ Production Server

A production-grade home server deployment on a Raspberry Pi 3B+, built with enterprise-level security, VPN access, containerized services, and persistent HDD storage.

---

## 📐 System Architecture

```
[ Public Internet ]
        |
  [ Router/NAT ]
   UDP 51820 ←──── WireGuard VPN Only
        |
  [ Mini UPS ]
        |
  ┌─────────────┐      ┌──────────────────┐
  │ Pi 3B+      │─────▶│ 500GB HDD        │
  │ Ubuntu 22.04│      │ (Powered Enclosure│
  │ + Docker    │      │  /data mount)    │
  └─────────────┘      └──────────────────┘
```

---

## 🧰 Hardware Requirements

| Component | Specification |
|-----------|---------------|
| Compute | Raspberry Pi 3B+ |
| Power | Official 5V / 2.5A adapter |
| OS Storage | 32–64GB Class 10 SD Card (High Endurance) |
| Data Storage | 500GB HDD with **powered** USB enclosure |
| Networking | Cat6 Ethernet |
| Redundancy | Mini UPS (covers Pi + Router) |

> ⚠️ A **powered USB enclosure** is mandatory. Drawing HDD current from the Pi's USB bus causes voltage sags, kernel panics, and filesystem corruption.

---

## 📦 Repository Structure

```
pi-server/
├── README.md                  # This file — architecture overview
├── docs/
│   └── setup-guide.md         # Full step-by-step deployment guide
├── scripts/
│   └── install_docker.sh      # Automated Docker + Portainer installer
└── config/
    ├── wg0.conf.example        # WireGuard VPN server config template
    └── smb.conf.example        # Samba NAS config template
```

---

## 🚀 Quick Start

1. Flash **Ubuntu Server 22.04 LTS (64-bit)** using Raspberry Pi Imager with headless SSH enabled.
2. Follow [`docs/setup-guide.md`](docs/setup-guide.md) for full provisioning.
3. Run `scripts/install_docker.sh` to deploy Docker + Portainer.
4. Import config templates from `config/` as needed.

---

## 🛡️ Security Model

- SSH moved to **port 2222**, key-based auth only (passwords disabled)
- **WireGuard VPN** on UDP 51820 — server is dark to all other external ports
- **UFW firewall** — default deny incoming, allow only 2222/tcp + 51820/udp
- **Fail2ban** — automated intrusion prevention
- **Unattended-upgrades** — automatic security patching

---

## 🧩 Services

| Service | Purpose | Access |
|---------|---------|--------|
| WireGuard | Encrypted VPN tunnel | UDP 51820 |
| Samba (SMB) | Windows/macOS file sharing | Via VPN |
| NFS | Linux file sharing | Via VPN |
| Docker + Portainer | Container orchestration | `http://10.10.10.1:9000` via VPN |

---

## ✅ Production Verification Commands

```bash
df -h && lsblk                        # Confirm HDD mount
ufw status verbose                    # Verify firewall rules
systemctl is-active wg-quick@wg0     # Confirm VPN is running
uptime                                # System stability
sudo smartctl -a /dev/sda            # HDD health check
```

---

## 📚 Skills Demonstrated

- **Infrastructure Design** — Power redundancy, SD card longevity
- **Security Engineering** — Key-based SSH, VPN tunneling, port obfuscation
- **Storage Management** — UUID persistent mounting, filesystem hierarchy, health monitoring
- **DevOps Foundations** — Docker, automated provisioning, structured IaC documentation

---

## 📄 License

MIT — see [LICENSE](LICENSE) for details.
