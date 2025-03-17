#!/bin/bash

# Set error handling
set -e

###############################################################################################################
# Update the OS
###############################################################################################################
sudo dnf -y update
sudo dnf -y upgrade

# Enable faster DNF downloads
echo 'max_parallel_downloads=10' | sudo tee -a /etc/dnf/dnf.conf
echo 'fastestmirror=true' | sudo tee -a /etc/dnf/dnf.conf
echo 'deltarpm=true' | sudo tee -a /etc/dnf/dnf.conf

# Disable unnecessary services
sudo systemctl disable NetworkManager-wait-online.service
sudo systemctl mask systemd-udev-settle.service

###############################################################################################################
# Install Cosmic Desktop Environment
###############################################################################################################
sudo dnf -y install @cosmic-desktop-environment
sudo dnf -y groupremove gnome

###############################################################################################################
# Deblot Fedora
###############################################################################################################
PACKAGES_TO_REMOVE=(
    "libreoffice*"
    "nheko"
    "vlc"
    "rygel"
    "thunderbird"
    "gnome-calendar"
    "okular"
    "gnome-tour"
    "gnome-boxes"
    "gnome-maps"
    "gnome-contacts"
    "rhythmbox"
    "mediawriter"
    "totem*"
    "cheese"
    "gnome-weather"
    "gnome-clocks"
)

sudo dnf -y remove "${PACKAGES_TO_REMOVE[@]}"
sudo dnf -y autoremove


###############################################################################################################
# Fedora Essentials
###############################################################################################################
# Install Microsoft Repo
sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc

# Install RPM Repos
sudo dnf install https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm
sudo dnf update @core

# Install Nvidia Drivers
sudo dnf install akmod-nvidia xorg-x11-drv-nvidia-cuda libva-nvidia-driver

# Enable additional multimedia support
sudo dnf swap ffmpeg-free ffmpeg --allowerasing
sudo dnf update @multimedia --setopt="install_weak_deps=False" --exclude=PackageKit-gstreamer-plugin
sudo dnf update @sound-and-video

# wget
sudo dnf install wget

# curl
sudo dnf install curl

###############################################################################################################
# Browser
###############################################################################################################
# Google Chrome
sudo dnf install google-chrome-stable

###############################################################################################################
# Install Essentials apps
###############################################################################################################
# WireGuard VPN
sudo dnf install wireguard-tools

# ProtonPass
wget https://proton.me/download/PassDesktop/linux/x64/ProtonPass.rpm
sudo dnf install ./ProtonPass.rpm
sudo rm ProtonPass.rpm

firefox https://proton.me/media/kit
sudo mv /home/$USER/Downloads/proton-pass.svg /usr/share/icons/hicolor/scalable/apps/proton-pass.svg

# Proton Mail
wget https://proton.me/download/mail/linux/1.8.0/ProtonMail-desktop-beta.rpm
sudo dnf install ./ProtonMail-desktop-beta.rpm
sudo rm ProtonMail-desktop-beta.rpm

firefox https://proton.me/media/kit
sudo mv /home/$USER/Downloads/proton-mail.svg /usr/share/icons/hicolor/scalable/apps/proton-mail.svg

# Proton VPN
wget "https://repo.protonvpn.com/fedora-$(cat /etc/fedora-release | cut -d' ' -f 3)-stable/protonvpn-stable-release/protonvpn-stable-release-1.0.2-1.noarch.rpm"
sudo dnf install ./protonvpn-stable-release-1.0.2-1.noarch.rpm && sudo dnf check-update --refresh
sudo dnf install proton-vpn-gnome-desktop
sudo rm ./protonvpn-stable-release-1.0.2-1.noarch.rpm

# Warp
wget https://app.warp.dev/get_warp?package=rpm
sudo dnf install ./warp-terminal-*.rpm
sudo rm warp-terminal-*.rpm

# Capacities
echo "Install the as app"
chrome https://app.capacities.io

# Flatseal
sudo dnf install flatseal

# Bottles
flatpak install flathub com.usebottles.bottles

###############################################################################################################
# Office Tools
###############################################################################################################
# TickTick
firefox https://ticktick.com/download
cd Downloads/
sudo dnf install ./ticktick-*.rpm
sudo rm ./ticktick-*.rpm
cd ..

# Outlook (PWA)
echo "Install the PWA"
chrome https://outlook.office.com/mail

# Microsoft Teams (PWA)
echo "Install the PWA"
chrome https://teams.microsoft.com

###############################################################################################################
# Node
###############################################################################################################
# Install Node
sudo dnf install nodejs
mkdir -p ~/.npm-global/lib
npm config set prefix '~/.npm-global'
export PATH=~/.npm-global/bin:$PATH
source ~/.profile

# NPM Packages
sudo dnf install pnpm

# Azure Artifact Feed authentication
echo "Setup Global .npmrc file: https://learn.microsoft.com/en-us/azure/devops/artifacts/npm/npmrc?view=azure-devops&tabs=other%2Cclassic"
read -p "Press enter to continue"

###############################################################################################################
# DotNet
###############################################################################################################
# .NET SDK
sudo dnf install dotnet-sdk-8.0
sudo dnf install dotnet-sdk-9.0

# .NET Tool
dotnet tool install --global dotnet-ef

# Install Azure Artifact Credential Provider
wget -qO- https://aka.ms/install-artifacts-credprovider.sh | bash

###############################################################################################################
# DevTools
###############################################################################################################
# Git
sudo dnf install git

# GitKraken
wget https://release.gitkraken.com/linux/gitkraken-amd64.rpm
sudo dnf install ./gitkraken-amd64.rpm
sudo rm gitkraken-amd64.rpm

# Podman
sudo dnf -y install podman
flatpak install flathub io.podman_desktop.PodmanDesktop
podman run hello-world

# JetBrains Toolbox
firefox https://www.jetbrains.com/toolbox-app/download/download-thanks.html?platform=linux
cd Downloads/
sudo tar -xvzf ~/Downloads/jetbrains-toolbox-*.tar.gz -C /opt
sudo rm ~/Downloads/jetbrains-toolbox-*.tar.gz
cd /opt
sudo mv jetbrains-toolbox-* jetbrains
/opt/jetbrains/jetbrains-toolbox

# VS Code
echo -e "[code]\nname=Visual Studio Code\nbaseurl=https://packages.microsoft.com/yumrepos/vscode\nenabled=1\ngpgcheck=1\ngpgkey=https://packages.microsoft.com/keys/microsoft.asc" | sudo tee /etc/yum.repos.d/vscode.repo > /dev/null
sudo dnf check-update
sudo dnf install code

# Azure Storage Explorer
flatpak install flathub com.microsoft.AzureStorageExplorer

# Postman
flatpak install flathub com.getpostman.Postman

# Azure VPN Client

# Azure CLI
sudo dnf -y install azure-cli

###############################################################################################################
# Design Tools
###############################################################################################################

###############################################################################################################
# Games
###############################################################################################################
# Heroic Games Launcher
flatpak install flathub com.heroicgameslauncher.hgl

# Steam
flatpak install flathub com.valvesoftware.Steam
