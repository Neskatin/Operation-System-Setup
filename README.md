# Secure Hive OS Setup

Automated workstation setup scripts for Secure Hive development machines across macOS, Windows, and Fedora Linux.

The scripts install common browsers, productivity apps, development tools, language runtimes, and supporting configuration in one repeatable run.

## Supported Platforms

| Platform     | Script                            | Shell      | Package managers        |
|--------------|-----------------------------------|------------|-------------------------|
| macOS        | `src/mac/mac.install.zsh`         | Zsh        | Homebrew                |
| Windows      | `src/windows/windows.install.ps1` | PowerShell | winget, Microsoft Store |
| Fedora Linux | `src/linux/fedora.install.bash`   | Bash       | dnf, Flatpak            |

## What Gets Installed

| Category          | Tool                                | macOS | Windows | Fedora Linux |
|-------------------|-------------------------------------|-------|---------|--------------|
| Browser           | Google Chrome                       | Yes   | Yes     | Yes          |
| Browser           | Zen Browser                         | Yes   | Yes     | Yes          |
| Essential apps    | Proton Mail                         | Yes   | Yes     | Manual       |
| Essential apps    | Proton Pass                         | Yes   | Yes     | Manual       |
| Essential apps    | Proton Drive                        | Yes   | Yes     | Manual       |
| Essential apps    | Proton VPN                          | Yes   | Yes     | Manual       |
| Essential apps    | Capacities                          | Yes   | Manual  | Manual       |
| Essential apps    | Raycast                             | Yes   |         |              |
| Essential apps    | Ghostty                             | Yes   |         |              |
| Essential apps    | Gear Lever                          |       |         | Yes          |
| Essential apps    | Mission Center                      |       |         | Yes          |
| Essential apps    | Extension Manager                   |       |         | Yes          |
| Essential apps    | GNOME AppIndicator extension        |       |         | Manual       |
| Office tools      | TickTick                            | Yes   | Yes     | Yes          |
| Office tools      | Microsoft Outlook                   | Yes   | Yes     | PWA          |
| Office tools      | Microsoft Teams                     | Yes   | Yes     | Yes          |
| Office tools      | Affinity                            | Yes   | Yes     |              |
| Office tools      | LibreOffice                         | Yes   | Yes     | Yes          |
| Development tools | Git                                 | Yes   | Yes     | Yes          |
| Development tools | ripgrep                             | Yes   | Yes     | Yes          |
| Development tools | GitKraken                           | Yes   | Yes     | Yes          |
| Development tools | Docker Desktop                      | Yes   | Yes     | Yes          |
| Development tools | Docker Engine                       |       |         | Yes          |
| Development tools | JetBrains Toolbox                   | Yes   | Yes     | Yes          |
| Development tools | Visual Studio Code                  | Yes   | Yes     |              |
| Development tools | Zed                                 |       |         | Yes          |
| Development tools | Azure Storage Explorer              | Yes   | Yes     | Yes          |
| Development tools | Azure CLI                           |       | Yes     |              |
| Development tools | Azure VPN Client                    | Yes   | Yes     |              |
| Development tools | Bruno                               | Yes   | Yes     | Yes          |
| Development tools | RustConn                            |       |         | Yes          |
| Development tools | Rider                               | Manual | Manual  | Manual       |
| Development tools | WebStorm                            | Manual | Manual  | Manual       |
| Development tools | DataGrip                            | Manual | Manual  | Manual       |
| Development tools | Quest PDF Companion                 | Manual | Manual  | Manual       |
| Runtime tooling   | .NET SDK 8.0 and 10.0               | Yes   | Yes     | Yes          |
| Runtime tooling   | Entity Framework CLI                | Yes   | Yes     | Yes          |
| Runtime tooling   | Azure Artifacts Credential Provider | Yes   | Yes     | Yes          |
| Runtime tooling   | Node.js through NVM                 | Yes   | Yes     | Yes          |
| Runtime tooling   | PNPM                                | Yes   | Yes     | Yes          |
| Runtime tooling   | Angular CLI                         | Yes   | Yes     | Yes          |
| Games             | Steam                               | Yes   | Yes     | Yes          |
| Platform setup    | Project folders                     | Yes   | Yes     | Yes          |
| Platform setup    | Global npm feed template            | Yes   | Yes     | Yes          |
| Platform setup    | .NET developer certificate trust    | Yes   | Yes     | Yes          |
| Platform setup    | Windows debloat                     |       | Yes     |              |
| Platform setup    | WSL2 with Ubuntu                    |       | Yes     |              |
| Platform setup    | Killer Network Service disablement  |       | Yes     |              |
| Platform setup    | RPM Fusion repositories             |       |         | Yes          |
| Platform setup    | NVIDIA drivers                      |       |         | Yes          |
| Platform setup    | Flathub                             |       |         | Yes          |
| Platform setup    | GNOME Boxes and Tweaks              |       |         | Yes          |
| Platform setup    | File templates                      |       |         | Yes          |

`Yes` means the script installs or configures it automatically. `Manual` means you install it yourself; see [Post-Install Notes](#post-install-notes). `PWA` means it is installed manually as a browser app.

## Quick Start

Clone the repository, then run the script for your operating system from the repository root.

### macOS

```zsh
chmod +x src/mac/mac.install.zsh
./src/mac/mac.install.zsh
```

### Windows

Run PowerShell as Administrator:

```powershell
Set-ExecutionPolicy Bypass -Scope Process -Force
.\src\windows\windows.install.ps1
```

### Fedora Linux

```bash
chmod +x src/linux/fedora.install.bash
./src/linux/fedora.install.bash
```

## Configuration

Some versions can be overridden with environment variables before running the macOS or Fedora scripts:

| Variable              | Default    |
|-----------------------|------------|
| `NVM_VERSION`         | `v0.40.3`  |
| `PNPM_VERSION`        | `latest`   |
| `ANGULAR_CLI_VERSION` | `latest`   |
| `DOTNET_SDK_VERSIONS` | `8.0 10.0` |

Example:

```bash
DOTNET_SDK_VERSIONS="8.0 10.0" PNPM_VERSION="latest" ./src/linux/fedora.install.bash
```

Windows uses script-level defaults for app roots, project folders, .NET SDK packages, and Node packages in `src/windows/windows.install.ps1`.

The Windows defaults expect a `D:` drive (`D:\Apps`, `D:\Games`, and `D:\Projects`). If you do not have one, edit the variables at the top of the script and the PNPM global directory (`D:\Cache\PNPM`) in the Node section before running it.

## Design Principles

- Idempotent: scripts check for existing tools before installing them.
- Repeatable: setup steps are grouped by platform and can be re-run after partial setup.
- Non-interactive where possible: package managers are called with unattended flags when supported.
- Explicit failures: required commands fail with readable errors while optional platform steps print follow-up guidance.

## Post-Install Notes

Some setup still requires manual action after the script finishes:

- Azure DevOps npm feed: update `~/.npmrc` with your organization, feed name, and PAT.
- JetBrains IDEs: install Rider, WebStorm, and DataGrip from JetBrains Toolbox.
- Quest PDF Companion: download it from <https://www.questpdf.com/companion/download.html>.
- Capacities on Windows and Fedora: download it from <https://capacities.io/download-app/>. On Fedora, open the AppImage with Gear Lever.
- Proton apps on Fedora: download them from <https://proton.me/download>.
- GNOME AppIndicator extension on Fedora: install "AppIndicator and KStatusNotifierItem Support" through Extension Manager.
- Outlook PWA on Fedora: open `https://outlook.office.com` in Chrome and install it as a PWA.
- Custom CA certificates on Fedora: copy certificates to `/etc/pki/ca-trust/source/anchors/` and run `sudo update-ca-trust`.
- Fedora NVIDIA drivers and GNOME extensions may require a reboot.
- Windows WSL2 setup may require a reboot before Ubuntu is fully usable.

## Repository Structure

```text
.
|-- AGENTS.md
|-- CHANGELOG.md
|-- CONTRIBUTING.md
|-- LICENSE
|-- README.md
`-- src
    |-- linux
    |   `-- fedora.install.bash
    |-- mac
    |   `-- mac.install.zsh
    `-- windows
        `-- windows.install.ps1
```

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for contribution guidelines.

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE) for details.
