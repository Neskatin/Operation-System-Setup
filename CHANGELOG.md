# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

## 2026-12-29

### Added

- Idempotent workstation setup scripts:
  - macOS, using Zsh and Homebrew.
  - Windows, using PowerShell and winget.
  - Fedora, using Bash, DNF, and Flatpak.
- Installation of browsers, productivity apps, development tools, and Steam.
- .NET setup with SDK 8.0 and 10.0, Entity Framework CLI, Azure Artifacts Credential Provider, and developer
  certificate trust.
- Node.js setup with NVM, PNPM, Angular CLI, and a global `.npmrc` template for Azure DevOps feeds.
- Standard project folders on all platforms, and file templates on Fedora.
- Windows debloating, WSL2 with Ubuntu, and disabling of the Killer Network Service.
- NVIDIA drivers, RPM Fusion, and Flathub on Fedora.
- Environment variables to override tool versions on macOS and Fedora.
