#!/bin/bash

###############################################################################################################
# Update the OS
###############################################################################################################
sudo dnf -y update
sudo dnf -y upgrade

# Install NVIDIA Drivers
sudo dnf install akmod-nvidia xorg-x11-drv-nvidia-cuda

###############################################################################################################
# Browser
###############################################################################################################
# Google Chrome
sudo dnf install google-chrome-stable

###############################################################################################################
# Install Essentials apps
###############################################################################################################
# ProtonPass
firefox https://proton.me/pass/download/linux
sudo dnf install ./proton-pass-*.rpm
sudo rm ./proton-pass-*.rpm

# Proton Mail
firefox https://proton.me/mail/download
sudo dnf install ./ProtonMail-desktop-*.rpm
sudo rm ./ProtonMail-desktop-*.rpm

# Proton VPN
wget "https://repo.protonvpn.com/fedora-$(cat /etc/fedora-release | cut -d' ' -f 3)-stable/protonvpn-stable-release/protonvpn-stable-release-1.0.3-1.noarch.rpm"
sudo dnf install ./protonvpn-stable-release-*.noarch.rpm
sudo rm ./protonvpn-stable-release-*.noarch.rpm

# Proton Authenticator
firefox https://proton.me/authenticator/download
sudo dnf install ./ProtonAuthenticator-*.rpm
sudo rm ./ProtonAuthenticator-*.rpm

# Capacities
firefox https://capacities.io/download-app
flatpak install flathub it.mijorus.gearlever
// Install it with Gear Lever

###############################################################################################################
# Office Tools
###############################################################################################################
# TickTick
firefox https://ticktick.com/download
sudo dnf install ./ticktick-*.rpm
sudo rm ./ticktick-*.rpm

# Outlook (PWA)
echo "Install the PWA"
chrome https://outlook.office.com/mail

# Microsoft Teams (PWA)
echo "Install the PWA"
chrome https://teams.microsoft.com

###############################################################################################################
# DevTools
###############################################################################################################
# GitKraken
wget https://release.gitkraken.com/linux/gitkraken-amd64.rpm
sudo dnf install ./gitkraken-amd64.rpm
sudo rm ./gitkraken-amd64.rpm

# Podman Desktop
flatpak install flathub io.podman_desktop.PodmanDesktop

# JetBrains Toolbox
firefox https://www.jetbrains.com/toolbox-app/download/download-thanks.html?platform=linux
sudo tar -xvzf ~/Downloads/jetbrains-toolbox-*.tar.gz -C /opt
sudo rm ~/Downloads/jetbrains-toolbox-*.tar.gz
cd /opt
sudo mv jetbrains-toolbox-* jetbrains
/opt/jetbrains/bin/jetbrains-toolbox

# VS Code
firefox https://code.visualstudio.com/download
sudo dnf install ./code-*.rpm
sudo rm ./code-*.rpm

# Azure Storage Explorer
flatpak install flathub com.microsoft.AzureStorageExplorer

# Postman
flatpak install flathub com.getpostman.Postman

###############################################################################################################
# DotNet
###############################################################################################################
# .NET SDK
sudo dnf install dotnet-sdk-8.0
sudo dnf install dotnet-sdk-10.0

# .NET Tool
dotnet tool install --global dotnet-ef

# Install Azure Artifact Credential Provider
wget -qO- https://aka.ms/install-artifacts-credprovider.sh | bash

# Trust Dev Certificate
sudo dnf install nss-tools
dotnet dev-certs https --clean
dotnet dev-certs https --trust

# Configure Testcontainers for Podman
cat << 'EOF' >> ~/.bashrc

# Configure Testcontainers for Podman
export DOCKER_HOST=unix://${XDG_RUNTIME_DIR}/podman/podman.sock
export TESTCONTAINERS_DOCKER_SOCKET_OVERRIDE=unix://${XDG_RUNTIME_DIR}/podman/podman.sock
export TESTCONTAINERS_RYUK_DISABLED=true

# Podman cleanup function for testcontainers
testcontainers_cleanup() {
  local label_key="org.testcontainers"
  local label_value="true"

  # Define color helpers
  local RED="\e[31m"
  local GREEN="\e[32m"
  local YELLOW="\e[33m"
  local BLUE="\e[34m"
  local RESET="\e[0m"

  echo -e "${BLUE}Searching for containers with label ${label_key}=${label_value} ...${RESET}"

  local containers
  containers=$(podman ps -a --filter "label=${label_key}=${label_value}" -q)

  if [[ -z "${containers}" ]]; then
    echo -e "${YELLOW}No containers found with label ${label_key}=${label_value}.${RESET}"
    return 0
  fi

  echo -e "${GREEN}Found containers:${RESET}"
  echo "${containers}"

  echo -e "${YELLOW}Stopping containers...${RESET}"
  podman stop ${containers} || true

  echo -e "${YELLOW}Removing containers...${RESET}"
  podman rm ${containers}

  echo -e "${GREEN}Done.${RESET}"
}
EOF

source ~/.bashrc

###############################################################################################################
# Node
###############################################################################################################
# Install Node
sudo dnf install nodejs

# NPM Packages
sudo dnf install pnpm

# Azure Artifact Feed authentication
echo "Setup Global .npmrc file: https://learn.microsoft.com/en-us/azure/devops/artifacts/npm/npmrc?view=azure-devops&tabs=other%2Cclassic"
read -p "Press enter to continue"

NPMRC="$HOME/.npmrc"

# Check if ~/.npmrc exists
if [ ! -f "$NPMRC" ]; then
    echo "Creating $NPMRC with README instructions..."

cat <<'EOF' > "$NPMRC"
#######################################################################
# Azure DevOps npm feed configuration
#
# HOW TO SETUP / REFRESH CREDENTIALS
# ----------------------------------
# 1. Find your feed URL:
#   - In Azure DevOps → Artifacts → Your Feed → Connect to feed → npm.
#   - Example:
#     https://pkgs.dev.azure.com/YOUR_ORG/_packaging/YOUR_FEED/npm/registry/
#
# 2. Create a Personal Access Token (PAT):
#   - Go to User Settings → Personal access tokens.
#   - Create a token with "Packaging (Read & write)" scope.
#   - Copy the PAT (you'll only see it once!).
#
# 3. Base64 encode your PAT:
#   Run in terminal:
#       echo -n "YOUR_PAT" | base64
#
#   Example output:
#       YjEyM2Y0cDU2YWJjZGVmZw==
#
# 4. Add the registry + auth entries below, replacing:
#   - YOUR_ORG → your Azure DevOps organization
#   - YOUR_FEED → your feed name
#   - BASE64_ENCODED_PAT → result of step 3
#
#######################################################################
#
# registry=https://pkgs.dev.azure.com/YOUR_ORG/_packaging/YOUR_FEED/npm/registry/
#
# //pkgs.dev.azure.com/YOUR_ORG/_packaging/YOUR_FEED/npm/registry/:username=AzureDevOps
# //pkgs.dev.azure.com/YOUR_ORG/_packaging/YOUR_FEED/npm/registry/:_password=BASE64_ENCODED_PAT
# //pkgs.dev.azure.com/YOUR_ORG/_packaging/YOUR_FEED/npm/registry/:email=not-used
#
# always-auth=true
#######################################################################
EOF
else
    echo "$NPMRC already exists. Opening it in VS Code..."
fi

# Open in VS Code
code "$NPMRC"

###############################################################################################################
# Games
###############################################################################################################
# Steam
sudo dnf install steam

###############################################################################################################
# Additional tips
###############################################################################################################
# Custom Certificates
# sudo cp your-cert.crt /etc/pki/ca-trust/source/anchors/
# sudo update-ca-trust

# Rider
# To install dependend Framework version you have to rigth click on the project and load it from there
