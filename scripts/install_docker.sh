#!/bin/bash
# =============================================================================
# install_docker.sh — Docker CE + Portainer Installer for Raspberry Pi 3B+
# OS: Ubuntu Server 22.04 LTS (ARM64)
# =============================================================================

set -e  # Exit immediately on any error

# --- Color output helpers ---
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

info()    { echo -e "${GREEN}[INFO]${NC} $1"; }
warn()    { echo -e "${YELLOW}[WARN]${NC} $1"; }
error()   { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }

# --- Pre-flight checks ---
info "Checking prerequisites..."

if [ "$EUID" -eq 0 ]; then
  error "Do not run this script as root. Run as the 'admin' user (sudo will be used internally)."
fi

if ! command -v curl &> /dev/null; then
  info "curl not found — installing..."
  sudo apt install curl -y
fi

# --- Step 1: Install Docker CE ---
info "Downloading and installing Docker CE..."
curl -fsSL https://get.docker.com | sudo sh

# --- Step 2: Add current user to docker group ---
info "Adding user '$USER' to the docker group..."
sudo usermod -aG docker "$USER"
warn "You must log out and back in (or run 'newgrp docker') for group changes to take effect."

# --- Step 3: Enable Docker on boot ---
info "Enabling Docker service on boot..."
sudo systemctl enable docker
sudo systemctl start docker

# --- Step 4: Verify Docker installation ---
info "Verifying Docker installation..."
docker --version || error "Docker installation failed."

# --- Step 5: Deploy Portainer CE ---
info "Deploying Portainer CE container..."

# Remove existing portainer container if it exists
if docker ps -a --format '{{.Names}}' | grep -q '^portainer$'; then
  warn "Existing 'portainer' container found — removing..."
  docker rm -f portainer
fi

docker run -d \
  -p 9000:9000 \
  --name portainer \
  --restart=always \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v portainer_data:/data \
  portainer/portainer-ce:latest

# --- Step 6: Verify Portainer is running ---
sleep 3
if docker ps --filter "name=portainer" --filter "status=running" | grep -q portainer; then
  info "Portainer is running successfully."
else
  error "Portainer failed to start. Run 'docker logs portainer' to debug."
fi

# --- Done ---
echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  Docker + Portainer installed!         ${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "  Portainer UI:  ${YELLOW}http://$(hostname -I | awk '{print $1}'):9000${NC}"
echo -e "  (Access via VPN: ${YELLOW}http://10.10.10.1:9000${NC})"
echo ""
echo -e "  First run: Create your admin password in the Portainer UI within 5 minutes."
echo ""
