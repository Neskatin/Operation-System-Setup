#!/bin/bash

set -Eeuo pipefail

###############################################################################################################
# Configuration
###############################################################################################################
NVM_VERSION="${NVM_VERSION:-v0.40.3}"
PNPM_VERSION="${PNPM_VERSION:-latest}"
ANGULAR_CLI_VERSION="${ANGULAR_CLI_VERSION:-latest}"
read -r -a DOTNET_SDK_VERSIONS <<< "${DOTNET_SDK_VERSIONS:-8.0 10.0}"

###############################################################################################################
# Helper Functions
###############################################################################################################

# Print an error message and stop the script
fail() {
  echo "❌ Error: $*" >&2
  exit 1
}

# Run a command and fail with a readable error if it exits unsuccessfully
run() {
  "$@" || fail "Command failed: $*"
}

# Check whether a command is available in PATH
command_exists() {
  command -v "$1" >/dev/null 2>&1
}

# Install a dnf package only if not already installed
install_dnf() {
  local pkg="$1"
  local name="${2:-$pkg}"

  if rpm -q "$pkg" >/dev/null 2>&1; then
    echo "✔ $name already installed (dnf)"
  else
    echo "Installing $name..."
    run sudo dnf install -y "$pkg"
  fi
}

# Install multiple dnf packages in one transaction
install_dnf_many() {
  local packages=("$@")
  local missing=()
  local pkg

  for pkg in "${packages[@]}"; do
    if rpm -q "$pkg" >/dev/null 2>&1; then
      echo "✔ $pkg already installed (dnf)"
    else
      missing+=("$pkg")
    fi
  done

  if [ "${#missing[@]}" -gt 0 ]; then
    echo "Installing dnf packages: ${missing[*]}"
    run sudo dnf install -y "${missing[@]}"
  fi
}

# Install a Flatpak from Flathub only if not already installed
install_flatpak() {
  local app_id="$1"
  local app_name="$2"

  if flatpak info "$app_id" >/dev/null 2>&1; then
    echo "✔ $app_name already installed (flatpak)"
  else
    echo "Installing $app_name..."
    run flatpak install -y flathub "$app_id"
  fi
}

# Create a directory if it does not exist
create_standard_dir() {
  local dir="$1"
  local name="${2:-$dir}"

  if [ -d "$dir" ]; then
    echo "✔ $name already exists"
  else
    echo "Creating $name..."
    run mkdir -p "$dir"
  fi
}

# Create a file and its parent directory if they do not exist
create_standard_file() {
  local file="$1"
  local name="${2:-$file}"

  if [ -f "$file" ]; then
    echo "✔ $name already exists"
  else
    echo "Creating $name..."
    run mkdir -p "$(dirname "$file")"
    run touch "$file"
  fi
}

###############################################################################################################
# Prerequisites
###############################################################################################################
if [ ! -r /etc/fedora-release ]; then
  fail "This installer is intended for Fedora."
fi

fedora_version=$(rpm -E %fedora)
if [ -z "$fedora_version" ] || [ "$fedora_version" = "%fedora" ]; then
  fail "Could not detect the Fedora version."
fi

echo "Checking sudo access..."
run sudo -v

###############################################################################################################
# Ensure Flatpak & Flathub are set up
###############################################################################################################
install_dnf "flatpak" "Flatpak"
run flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo

###############################################################################################################
# Repositories
###############################################################################################################
if rpm -q rpmfusion-free-release rpmfusion-nonfree-release >/dev/null 2>&1; then
  echo "✔ RPM Fusion repositories already enabled"
else
  echo "Enabling RPM Fusion repositories..."
  run sudo dnf install -y \
    "https://download1.rpmfusion.org/free/fedora/rpmfusion-free-release-${fedora_version}.noarch.rpm" \
    "https://download1.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${fedora_version}.noarch.rpm"
fi

install_dnf "jq" "jq"
if dnf repo list --enabled --json google-chrome | jq -e 'length > 0' >/dev/null; then
  echo "✔ Google Chrome repository already enabled"
else
  echo "Enabling Google Chrome repository..."
  if [ ! -f /etc/yum.repos.d/google-chrome.repo ]; then
    install_dnf "fedora-workstation-repositories" "Fedora Workstation repositories"
  fi
  run sudo dnf config-manager setopt google-chrome.enabled=1
fi

install_dnf "dnf-plugins-core" "DNF plugins core"
if [ ! -f /etc/yum.repos.d/docker-ce.repo ]; then
  run sudo dnf config-manager addrepo --from-repofile https://download.docker.com/linux/fedora/docker-ce.repo
fi

###############################################################################################################
# Update the OS
###############################################################################################################
echo "Updating the system..."
run sudo dnf upgrade -y --refresh

###############################################################################################################
# Install NVIDIA Drivers
###############################################################################################################
install_dnf_many akmod-nvidia xorg-x11-drv-nvidia-cuda

###############################################################################################################
# Browser
###############################################################################################################
install_dnf "google-chrome-stable" "Google Chrome"
install_flatpak "app.zen_browser.zen" "Zen Browser"

###############################################################################################################
# Install Essential Apps
###############################################################################################################
install_dnf_many fuse fuse-libs gnome-tweaks gnome-boxes

install_flatpak "it.mijorus.gearlever" "Gear Lever"
install_flatpak "io.missioncenter.MissionCenter" "Mission Center"
install_flatpak "com.mattjakeman.ExtensionManager" "Extension Manager"

###############################################################################################################
# Office Tools
###############################################################################################################
install_flatpak "com.ticktick.TickTick" "TickTick"
install_flatpak "com.github.IsmaelMartinez.teams_for_linux" "Microsoft Teams"
install_dnf "libreoffice" "LibreOffice"

###############################################################################################################
# DevTools
###############################################################################################################
install_dnf "ripgrep" "ripgrep"

install_flatpak "com.axosoft.GitKraken" "GitKraken"

install_dnf_many docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
run sudo systemctl enable --now docker
run sudo dnf install -y https://desktop.docker.com/linux/main/amd64/docker-desktop-x86_64.rpm

jetbrains_toolbox_dir="/opt/jetbrains-toolbox"
jetbrains_toolbox_bin="/usr/local/bin/jetbrains-toolbox"
jetbrains_user_toolbox_bin="$HOME/.local/share/JetBrains/Toolbox/bin/jetbrains-toolbox"

if [ -x "$jetbrains_toolbox_bin" ] || [ -x "$jetbrains_user_toolbox_bin" ]; then
  echo "✔ JetBrains Toolbox already installed"
elif [ -x "$jetbrains_toolbox_dir/bin/jetbrains-toolbox" ]; then
  echo "Linking existing JetBrains Toolbox..."
  run sudo ln -sf "$jetbrains_toolbox_dir/bin/jetbrains-toolbox" "$jetbrains_toolbox_bin"
elif [ -e "$jetbrains_toolbox_dir" ] || [ -L "$jetbrains_toolbox_dir" ]; then
  # The contents may be user-managed, so never replace them automatically
  fail "$jetbrains_toolbox_dir exists without bin/jetbrains-toolbox. Move or remove it, then rerun the script."
else
  echo "Installing JetBrains Toolbox..."
  install_dnf_many curl jq tar

  if ! jetbrains_toolbox_url=$(
    curl -fsSL "https://data.services.jetbrains.com/products/releases?code=TBA&latest=true&type=release" |
      jq -r '.TBA[0].downloads.linux.link'
  ); then
    fail "Could not query the JetBrains Toolbox release metadata."
  fi

  if [ -z "$jetbrains_toolbox_url" ] || [ "$jetbrains_toolbox_url" = "null" ]; then
    fail "Could not resolve JetBrains Toolbox download URL."
  fi

  jetbrains_tmp_dir=$(mktemp -d)
  trap 'rm -rf "$jetbrains_tmp_dir"' EXIT

  run curl -fL -o "$jetbrains_tmp_dir/jetbrains-toolbox.tar.gz" "$jetbrains_toolbox_url"
  run tar -xzf "$jetbrains_tmp_dir/jetbrains-toolbox.tar.gz" -C "$jetbrains_tmp_dir"

  jetbrains_extracted_dir=$(find "$jetbrains_tmp_dir" -maxdepth 1 -type d -name "jetbrains-toolbox-*" -print -quit)
  if [ -z "$jetbrains_extracted_dir" ]; then
    fail "Could not find extracted Toolbox folder."
  fi

  run sudo mv "$jetbrains_extracted_dir" "$jetbrains_toolbox_dir"
  run sudo ln -sf "$jetbrains_toolbox_dir/bin/jetbrains-toolbox" "$jetbrains_toolbox_bin"

  rm -rf "$jetbrains_tmp_dir"
  trap - EXIT

  "$jetbrains_toolbox_bin" >/dev/null 2>&1 &
  echo "✔ JetBrains Toolbox installed — it will run in the system tray"
fi

if command_exists zed || [ -x "$HOME/.local/bin/zed" ] || [ -x "$HOME/.local/zed.app/bin/zed" ]; then
  echo "✔ Zed already installed"
else
  echo "Installing Zed..."
  install_dnf "curl" "curl"
  run bash -o pipefail -c 'curl -fsSL https://zed.dev/install.sh | sh'
fi

install_flatpak "com.microsoft.AzureStorageExplorer" "Azure Storage Explorer"
install_flatpak "com.usebruno.Bruno" "Bruno"
install_flatpak "io.github.totoshko88.RustConn" "RustConn"

###############################################################################################################
# DotNet
###############################################################################################################

# Install configured .NET SDK versions
for dotnet_version in "${DOTNET_SDK_VERSIONS[@]}"; do
  install_dnf "dotnet-sdk-${dotnet_version}" ".NET SDK ${dotnet_version}"
done

export PATH="$HOME/.dotnet/tools:$PATH"

if ! grep -q 'HOME/.dotnet/tools' ~/.bashrc 2>/dev/null; then
  run tee -a ~/.bashrc >/dev/null <<'EOF'

# .NET global tools
export PATH="$HOME/.dotnet/tools:$PATH"
EOF
  echo "✔ .NET global tools path added to ~/.bashrc"
else
  echo "✔ .NET global tools path already in ~/.bashrc"
fi

# Install Entity Framework CLI
if dotnet tool list -g 2>/dev/null | grep -q "^dotnet-ef[[:space:]]"; then
  echo "✔ dotnet-ef already installed"
else
  echo "Installing dotnet-ef..."
  run dotnet tool install --global dotnet-ef
fi

# Install Azure Artifacts Credential Provider
if [ ! -d "$HOME/.nuget/plugins/netcore/CredentialProvider.Microsoft" ]; then
  echo "Installing Azure Artifact Credential Provider..."
  run bash -o pipefail -c 'curl -fsSL https://aka.ms/install-artifacts-credprovider.sh | bash'
else
  echo "✔ Azure Artifact Credential Provider already installed"
fi

# Configure .NET dev certificate trust for OpenSSL
if ! grep -q 'aspnet/dev-certs/trust' ~/.bashrc 2>/dev/null; then
  run tee -a ~/.bashrc >/dev/null <<'EOF'

# .NET dev certificate trust for OpenSSL
export SSL_CERT_DIR="$HOME/.aspnet/dev-certs/trust:${SSL_CERT_DIR:-/etc/pki/tls/certs}"
EOF
  echo "✔ SSL_CERT_DIR config added to ~/.bashrc"
else
  echo "✔ SSL_CERT_DIR config already in ~/.bashrc"
fi

export SSL_CERT_DIR="$HOME/.aspnet/dev-certs/trust:${SSL_CERT_DIR:-/etc/pki/tls/certs}"

# Trust Dev Certificate
install_dnf "nss-tools" "nss-tools"
run dotnet dev-certs https --clean
run dotnet dev-certs https --trust

###############################################################################################################
# Node
###############################################################################################################
install_dnf_many curl git

# Install Node Version Manager
export NVM_DIR="$HOME/.nvm"
if [ -s "$NVM_DIR/nvm.sh" ]; then
  echo "✔ nvm already installed"
else
  echo "Installing nvm..."
  run bash -o pipefail -c 'curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/${1}/install.sh" | bash' _ "$NVM_VERSION"
fi

if ! grep -q 'NVM_DIR="$HOME/.nvm"' ~/.bashrc 2>/dev/null; then
  run tee -a ~/.bashrc >/dev/null <<'EOF'

# Node Version Manager
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
EOF
  echo "✔ nvm config added to ~/.bashrc"
else
  echo "✔ nvm config already in ~/.bashrc"
fi

# Load Node Version Manager
if [ -s "$NVM_DIR/nvm.sh" ]; then
  . "$NVM_DIR/nvm.sh"
else
  fail "nvm could not be loaded from $NVM_DIR/nvm.sh"
fi

# Install Node.js LTS as the default version
# nvm prints "N/A" and exits non-zero when no default is installed, which must not stop the script
DEFAULT_NODE_VERSION=$(nvm version default) || true
if [ "$DEFAULT_NODE_VERSION" != "N/A" ]; then
  echo "✔ Node.js default version already configured ($DEFAULT_NODE_VERSION)"
else
  echo "Installing Node.js LTS with nvm..."
  run nvm install --lts
  run nvm alias default 'lts/*'
fi

run nvm use default

# Enable PNPM through Corepack so it follows the nvm-managed Node.js version
echo "Installing PNPM..."
if ! command_exists corepack; then
  # Node.js 25 and newer no longer bundle Corepack
  run npm install -g corepack
fi
run corepack enable
run corepack prepare "pnpm@${PNPM_VERSION}" --activate

# Install Angular CLI
if command_exists ng; then
  echo "✔ Angular CLI already installed"
else
  echo "Installing Angular CLI..."
  run npm install -g "@angular/cli@${ANGULAR_CLI_VERSION}"
fi

# Setup Global npmrc file
NPMRC_FILE="$HOME/.npmrc"
if [ ! -f "$NPMRC_FILE" ]; then
  echo "Creating global .npmrc..."
  run tee "$NPMRC_FILE" >/dev/null <<EOF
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
  echo "✔ Global .npmrc created at $NPMRC_FILE — edit it with your feed details."
else
  echo "✔ Global .npmrc already exists."
fi

###############################################################################################################
# Games
###############################################################################################################
install_dnf "steam" "Steam"

###############################################################################################################
# Standard Folders & Files
###############################################################################################################
create_standard_dir "$HOME/Projects/Private" "Projects/Private"
create_standard_dir "$HOME/Projects/Sandbox" "Projects/Sandbox"
create_standard_dir "$HOME/Projects/Work" "Projects/Work"

create_standard_file "$HOME/Templates/New Text.txt" "Templates/New Text.txt"
create_standard_file "$HOME/Templates/New Markdown.md" "Templates/New Markdown.md"
create_standard_file "$HOME/Templates/New Yaml.yml" "Templates/New Yaml.yml"
create_standard_file "$HOME/Templates/New Json.json" "Templates/New Json.json"

###############################################################################################################
# Additional tips
###############################################################################################################
echo ""
echo "==========================================================================================================="
echo " Setup complete! Here are some additional tips:"
echo "==========================================================================================================="
echo ""
echo " Custom Certificates:"
echo "   sudo cp your-cert.crt /etc/pki/ca-trust/source/anchors/"
echo "   sudo update-ca-trust"
echo ""
echo " Rider:"
echo "   To install a dependent Framework version, right-click on the project and load it from there."
echo ""
echo " Outlook PWA:"
echo "   Open https://outlook.office.com in Chrome → ⋮ → 'Install Outlook'"
echo ""
echo " Proton:"
echo "   Download the desktop apps from https://proton.me/download"
echo ""
echo " Capacities:"
echo "   Download the Linux AppImage from https://capacities.io/download-app/ and open it with Gear Lever."
echo ""
echo " GNOME AppIndicator Extension:"
echo "   Install 'AppIndicator and KStatusNotifierItem Support' via Extension Manager."
echo ""
echo " Quest PDF Companion:"
echo "   Download the Linux package from https://www.questpdf.com/companion/download.html"
echo ""
echo " You may need to reboot for NVIDIA drivers and GNOME extensions to take effect."
echo "==========================================================================================================="
