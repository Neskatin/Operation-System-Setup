#!/bin/zsh

set -e
set -u
set -o pipefail

###############################################################################################################
# Configuration
###############################################################################################################
NVM_VERSION="${NVM_VERSION:-v0.40.3}"
PNPM_VERSION="${PNPM_VERSION:-latest}"
ANGULAR_CLI_VERSION="${ANGULAR_CLI_VERSION:-latest}"
DOTNET_SDK_VERSION_LIST="${DOTNET_SDK_VERSIONS:-8.0 10.0}"
DOTNET_SDK_VERSIONS=(${=DOTNET_SDK_VERSION_LIST})

###############################################################################################################
# Helper Functions
###############################################################################################################

# Helper: Print an error message and stop the script
fail() {
  echo "❌ Error: $*" >&2
  exit 1
}

# Helper: Run a command and fail with a readable error if it exits unsuccessfully
run() {
  "$@" || fail "Command failed: $*"
}

# Helper: Check whether a command is available in PATH
command_exists() {
  command -v "$1" >/dev/null 2>&1
}

# Helper: Verify the script is running on macOS
require_macos() {
  if [ "$(uname -s)" != "Darwin" ]; then
    fail "This installer is intended for macOS."
  fi
}

# Helper: Ensure Homebrew is installed and available in PATH
ensure_homebrew() {
  if command_exists brew; then
    echo "✔ Homebrew already installed"
    return 0
  fi

  echo "Installing Homebrew..."
  run /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

  if [ -x /opt/homebrew/bin/brew ]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  elif [ -x /usr/local/bin/brew ]; then
    eval "$(/usr/local/bin/brew shellenv)"
  else
    fail "Homebrew installed, but brew could not be found."
  fi
}

# Helper: Install a cask only if not already installed
install_cask() {
  local cask="$1"
  local name="${2:-$cask}"

  if brew list --cask "$cask" >/dev/null 2>&1; then
    echo "✔ $name already installed (brew cask)"
  else
    echo "Installing $name..."
    run brew install --cask "$cask"
  fi
}

# Helper: Install a formula only if not already installed
install_formula() {
  local formula="$1"
  local name="${2:-$formula}"

  if brew list "$formula" >/dev/null 2>&1; then
    echo "✔ $name already installed (brew)"
  else
    echo "Installing $name..."
    run brew install "$formula"
  fi
}

# Helper: Create directory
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

# Helper: Check whether a .NET SDK feature band is installed
dotnet_sdk_installed() {
  local dotnet_version="$1"

  command_exists dotnet && dotnet --list-sdks 2>/dev/null | grep -q "^${dotnet_version}[.]"
}

# Helper: Add user-local .NET installs to the active shell and future zsh sessions
configure_dotnet_path() {
  export DOTNET_ROOT="$HOME/.dotnet"
  export PATH="$DOTNET_ROOT:$DOTNET_ROOT/tools:$PATH"

  if ! grep -q 'DOTNET_ROOT="$HOME/.dotnet"' ~/.zshrc 2>/dev/null; then
    run tee -a ~/.zshrc >/dev/null <<'EOF'

# .NET SDK
export DOTNET_ROOT="$HOME/.dotnet"
export PATH="$DOTNET_ROOT:$DOTNET_ROOT/tools:$PATH"
EOF
    echo "✔ .NET SDK config added to ~/.zshrc"
  else
    echo "✔ .NET SDK config already in ~/.zshrc"
  fi
}

# Helper: Install a configured .NET SDK version
install_dotnet_sdk_version() {
  local dotnet_version="$1"

  if dotnet_sdk_installed "$dotnet_version"; then
    echo "✔ .NET SDK ${dotnet_version} already installed"
    return 0
  fi

  echo "Installing .NET SDK ${dotnet_version}..."
  run bash -o pipefail -c 'curl -fsSL https://dot.net/v1/dotnet-install.sh | bash -s -- --channel "$1" --install-dir "$2"' _ "$dotnet_version" "$DOTNET_ROOT"

  if dotnet_sdk_installed "$dotnet_version"; then
    echo "✔ .NET SDK ${dotnet_version} installed"
  else
    fail ".NET SDK ${dotnet_version} was requested but is not available after installation."
  fi
}

###############################################################################################################
# Prerequisites
###############################################################################################################
require_macos
ensure_homebrew

###############################################################################################################
# Update the OS
###############################################################################################################
echo "Updating macOS software..."
softwareupdate --install --all --agree-to-license 2>/dev/null || true
run brew update
run brew upgrade

###############################################################################################################
# Browser
###############################################################################################################
install_cask "google-chrome" "Google Chrome"
install_cask "zen-browser" "Zen Browser"

###############################################################################################################
# Install Essential Apps
###############################################################################################################
install_cask "proton-pass" "Proton Pass"
install_cask "proton-mail" "Proton Mail"
install_cask "proton-drive" "Proton Drive"
install_cask "protonvpn" "Proton VPN"
install_cask "capacities" "Capacities"
install_cask "raycast" "Raycast"
install_cask "ghostty" "Ghostty"

###############################################################################################################
# Office Tools
###############################################################################################################
install_cask "ticktick" "TickTick"
install_cask "microsoft-outlook" "Microsoft Outlook"
install_cask "microsoft-teams" "Microsoft Teams"
install_cask "affinity" "Affinity"
install_cask "libreoffice" "LibreOffice"

###############################################################################################################
# DevTools
###############################################################################################################
install_formula "ripgrep" "ripgrep"

install_cask "gitkraken" "GitKraken"
install_cask "docker" "Docker"
install_cask "jetbrains-toolbox" "JetBrains Toolbox"
install_cask "visual-studio-code" "Visual Studio Code"
install_cask "microsoft-azure-storage-explorer" "Azure Storage Explorer"
install_cask "azure-vpn-client" "Azure VPN Client"
install_cask "bruno" "Bruno"

###############################################################################################################
# DotNet
###############################################################################################################
configure_dotnet_path

# Install configured .NET SDK versions
for dotnet_version in "${DOTNET_SDK_VERSIONS[@]}"; do
  install_dotnet_sdk_version "$dotnet_version"
done

# Install Entity Framework CLI
if dotnet tool list -g 2>/dev/null | grep -q "^dotnet-ef[[:space:]]"; then
  echo "✔ dotnet-ef already installed"
else
  echo "Installing dotnet-ef..."
  run dotnet tool install --global dotnet-ef
fi

# Install Azure Artifacts Credential Provider
if [ ! -d "$HOME/.nuget/plugins/netcore/CredentialProvider.Microsoft" ]; then
  echo "Installing Azure Artifacts Credential Provider..."
  run bash -o pipefail -c 'curl -fsSL https://aka.ms/install-artifacts-credprovider.sh | bash'
else
  echo "✔ Azure Artifacts Credential Provider already installed"
fi

# Trust Dev Certificate
echo "Trusting .NET dev certificate..."
run dotnet dev-certs https --trust

###############################################################################################################
# Node
###############################################################################################################
install_formula "curl" "curl"
install_formula "git" "git"

# Install Node Version Manager
export NVM_DIR="$HOME/.nvm"
if [ -s "$NVM_DIR/nvm.sh" ]; then
  echo "✔ nvm already installed"
else
  echo "Installing nvm..."
  run bash -o pipefail -c 'curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/${1}/install.sh" | bash' _ "$NVM_VERSION"
fi

if ! grep -q 'NVM_DIR="$HOME/.nvm"' ~/.zshrc 2>/dev/null; then
  run tee -a ~/.zshrc >/dev/null <<'EOF'

# Node Version Manager
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
EOF
  echo "✔ nvm config added to ~/.zshrc"
else
  echo "✔ nvm config already in ~/.zshrc"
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
install_cask "steam" "Steam"

###############################################################################################################
# Standard Folders
###############################################################################################################
create_standard_dir "$HOME/Projects/Private" "Projects/Private"
create_standard_dir "$HOME/Projects/Sandbox" "Projects/Sandbox"
create_standard_dir "$HOME/Projects/Work" "Projects/Work"

###############################################################################################################
# Additional tips
###############################################################################################################
echo ""
echo "==========================================================================================================="
echo " Setup complete! Here are some additional tips:"
echo "==========================================================================================================="
echo ""
echo " Custom Certificates:"
echo "   Import certificates into Keychain Access and mark them as trusted."
echo ""
echo " Rider:"
echo "   To install a dependent Framework version, right-click on the project and load it from there."
echo ""
echo " Quest PDF Companion:"
echo "   Download the macOS package from https://www.questpdf.com/companion/download.html"
echo ""
echo " You may need to restart your terminal for nvm and other shell changes to take effect."
echo "==========================================================================================================="
