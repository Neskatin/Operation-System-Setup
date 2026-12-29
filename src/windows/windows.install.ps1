#Requires -RunAsAdministrator

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

###############################################################################################################
# Configuration
###############################################################################################################
$AppRoot = "D:\Apps"
$GameRoot = "D:\Games"
$ProjectsRoot = "D:\Projects"
$ProjectFolders = @("Private", "Sandbox", "Work")
$DotNetSdkPackages = @("Microsoft.DotNet.SDK.8", "Microsoft.DotNet.SDK.10")
$NodePackages = @("pnpm@latest", "@angular/cli@latest")

###############################################################################################################
# Helper Functions
###############################################################################################################

function Invoke-Step {
    param(
        [Parameter(Mandatory = $true)]
        [string] $Name,

        [Parameter(Mandatory = $true)]
        [scriptblock] $ScriptBlock
    )

    Write-Host ""
    Write-Host "==> $Name"
    & $ScriptBlock
}

function Test-CommandExists {
    param(
        [Parameter(Mandatory = $true)]
        [string] $Command
    )

    return [bool](Get-Command $Command -ErrorAction SilentlyContinue)
}

function Test-WingetPackageInstalled {
    param(
        [Parameter(Mandatory = $true)]
        [string] $Package,

        [ValidateSet("Id", "Name")]
        [string] $Match = "Id"
    )

    $arguments = @("list", "--exact", "--disable-interactivity")
    if ($Match -eq "Id") {
        $arguments += @("--id", $Package)
    }
    else {
        $arguments += @("--name", $Package)
    }

    $output = & winget @arguments 2>$null
    return ($LASTEXITCODE -eq 0 -and ($output -match [regex]::Escape($Package)))
}

function Install-WingetPackage {
    param(
        [Parameter(Mandatory = $true)]
        [string] $Package,

        [string] $Name = $Package,

        [ValidateSet("Id", "Name")]
        [string] $Match = "Id",

        [string] $Source,

        [string] $Location
    )

    if (Test-WingetPackageInstalled -Package $Package -Match $Match) {
        Write-Host "OK $Name already installed"
        return
    }

    Write-Host "Installing $Name..."
    $arguments = @(
        "install",
        "--exact",
        "--silent",
        "--accept-package-agreements",
        "--accept-source-agreements",
        "--disable-interactivity"
    )

    if ($Match -eq "Id") {
        $arguments += @("--id", $Package)
    }
    else {
        $arguments += @("--name", $Package)
    }

    if ($Source) {
        $arguments += @("--source", $Source)
    }

    if ($Location) {
        $arguments += @("--location", $Location)
    }

    & winget @arguments
    if ($LASTEXITCODE -ne 0) {
        throw "winget failed while installing $Name"
    }
}

function Install-NpmPackage {
    param(
        [Parameter(Mandatory = $true)]
        [string] $Package
    )

    $packageName = $Package.Split("@")[0]
    if ($Package.StartsWith("@")) {
        $packageName = "@" + $Package.Split("@")[1]
    }

    $installed = npm list --global --depth=0 $packageName 2>$null
    if ($LASTEXITCODE -eq 0 -and $installed -match [regex]::Escape($packageName)) {
        Write-Host "OK $packageName already installed"
        return
    }

    Write-Host "Installing $Package..."
    npm install --global $Package
    if ($LASTEXITCODE -ne 0) {
        throw "npm failed while installing $Package"
    }
}

function Update-ProcessPath {
    $machinePath = [Environment]::GetEnvironmentVariable("Path", "Machine")
    $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
    $env:Path = "$machinePath;$userPath"
}

function Update-ProcessEnvironment {
    Update-ProcessPath

    $environmentVariables = @(
        "NVM_HOME",
        "NVM_SYMLINK"
    )

    foreach ($variable in $environmentVariables) {
        $machineValue = [Environment]::GetEnvironmentVariable($variable, "Machine")
        $userValue = [Environment]::GetEnvironmentVariable($variable, "User")
        $value = if ($userValue) { $userValue } else { $machineValue }

        if ($value) {
            Set-Item -Path "env:$variable" -Value $value
        }
    }
}

function New-StandardDirectory {
    param(
        [Parameter(Mandatory = $true)]
        [string] $Path
    )

    if (Test-Path -LiteralPath $Path -PathType Container) {
        Write-Host "OK $Path already exists"
        return
    }

    New-Item -Path $Path -ItemType Directory -Force | Out-Null
}

function New-ProjectDirectories {
    New-StandardDirectory -Path $ProjectsRoot

    foreach ($folder in $ProjectFolders) {
        New-StandardDirectory -Path (Join-Path $ProjectsRoot $folder)
    }
}

function Disable-KillerNetworkService {
    $services = Get-Service -ErrorAction SilentlyContinue |
        Where-Object {
            $_.Name -like "*Killer*" -or
            $_.DisplayName -like "*Killer Network Service*" -or
            $_.DisplayName -like "*Killer*"
        }

    if (-not $services) {
        Write-Host "OK Killer Network Service not found"
        return
    }

    foreach ($service in $services) {
        Write-Host "Disabling $($service.DisplayName)..."

        if ($service.Status -ne "Stopped") {
            Stop-Service -Name $service.Name -Force -ErrorAction SilentlyContinue
        }

        Set-Service -Name $service.Name -StartupType Disabled
    }
}

function Enable-WslWithUbuntu {
    Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux -All -NoRestart | Out-Null
    Enable-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform -All -NoRestart | Out-Null

    if (Test-CommandExists -Command "wsl.exe") {
        wsl --update
        wsl --set-default-version 2

        $installedDistros = @(wsl --list --quiet 2>$null) |
            ForEach-Object { ($_ -replace "`0", "").Trim() } |
            Where-Object { $_ }

        if ($installedDistros -contains "Ubuntu") {
            Write-Host "OK Ubuntu already installed for WSL"
        }
        else {
            wsl --install --distribution Ubuntu --no-launch
        }
    }
    else {
        Install-WingetPackage -Package "Microsoft.WSL" -Name "Windows Subsystem for Linux"
        wsl --install --distribution Ubuntu --no-launch
    }
}

function Install-AzureArtifactsCredentialProvider {
    $providerPath = Join-Path $env:USERPROFILE ".nuget\plugins\netcore\CredentialProvider.Microsoft"
    if (Test-Path -LiteralPath $providerPath -PathType Container) {
        Write-Host "OK Azure Artifacts Credential Provider already installed"
        return
    }

    iex "& { $(irm https://aka.ms/install-artifacts-credprovider.ps1) }"
}

function Install-NodeWithVersionManager {
    Install-WingetPackage -Package "CoreyButler.NVMforWindows" -Name "NVM for Windows" -Location "$AppRoot\NVM"
    Update-ProcessEnvironment

    if (-not (Test-CommandExists -Command "nvm.exe")) {
        throw "NVM for Windows was installed, but nvm.exe is not available in PATH. Restart PowerShell and rerun the script."
    }

    nvm install lts
    if ($LASTEXITCODE -ne 0) {
        throw "nvm failed while installing Node.js LTS"
    }

    nvm use lts
    if ($LASTEXITCODE -ne 0) {
        throw "nvm failed while activating Node.js LTS"
    }

    Update-ProcessEnvironment
}

function New-GlobalNpmrc {
    $npmrcPath = Join-Path $env:USERPROFILE ".npmrc"
    if (Test-Path -LiteralPath $npmrcPath -PathType Leaf) {
        Write-Host "OK global .npmrc already exists"
        return
    }

    @"
#######################################################################
# Azure DevOps npm feed configuration
#
# HOW TO SETUP / REFRESH CREDENTIALS
# ----------------------------------
# 1. Find your feed URL:
#   - In Azure DevOps -> Artifacts -> Your Feed -> Connect to feed -> npm.
#   - Example:
#     https://pkgs.dev.azure.com/YOUR_ORG/_packaging/YOUR_FEED/npm/registry/
#
# 2. Create a Personal Access Token (PAT):
#   - Go to User Settings -> Personal access tokens.
#   - Create a token with "Packaging (Read & write)" scope.
#   - Copy the PAT.
#
# 3. Base64 encode your PAT:
#   [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("YOUR_PAT"))
#
# 4. Add the registry and auth entries below, replacing:
#   - YOUR_ORG with your Azure DevOps organization
#   - YOUR_FEED with your feed name
#   - BASE64_ENCODED_PAT with result of step 3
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
"@ | Set-Content -Path $npmrcPath -Encoding UTF8
}

###############################################################################################################
# Debloat Windows
###############################################################################################################
Invoke-Step "Debloat Windows" {
    & ([scriptblock]::Create((irm "https://win11debloat.raphi.re/"))) `
        -Silent `
        -RemoveApps `
        -RemoveCommApps `
        -RemoveDevApps `
        -ClearStart `
        -HideSearchTb `
        -HideTaskview `
        -HideChat `
        -DisableWidgets `
        -DisableCopilot `
        -DisableRecall `
        -HideGallery `
        -DisableTelemetry `
        -DisableBing `
        -DisableSuggestions `
        -ShowKnownFileExt
}

###############################################################################################################
# Windows Features & Services
###############################################################################################################
Invoke-Step "Enable WSL2 with latest Ubuntu" {
    Enable-WslWithUbuntu
}

Invoke-Step "Disable Killer Network Service" {
    Disable-KillerNetworkService
}

###############################################################################################################
# Browser
###############################################################################################################
Invoke-Step "Install browsers" {
    Install-WingetPackage -Package "Google.Chrome" -Name "Google Chrome" -Location "$AppRoot\Chrome"
    Install-WingetPackage -Package "Zen-Team.Zen-Browser" -Name "Zen Browser" -Location "$AppRoot\Zen Browser"
}

###############################################################################################################
# Essential Apps
###############################################################################################################
Invoke-Step "Install Proton apps" {
    Install-WingetPackage -Package "Proton.ProtonMail" -Name "Proton Mail"
    Install-WingetPackage -Package "Proton.ProtonPass" -Name "Proton Pass"
    Install-WingetPackage -Package "Proton.ProtonVPN" -Name "Proton VPN"
    Install-WingetPackage -Package "Proton.ProtonDrive" -Name "Proton Drive"
}

###############################################################################################################
# Office Tools
###############################################################################################################
Invoke-Step "Install office tools" {
    Install-WingetPackage -Package "Appest.TickTick" -Name "TickTick" -Location "$AppRoot\TickTick"
    Install-WingetPackage -Package "Microsoft.Teams" -Name "Microsoft Teams" -Location "$AppRoot\Teams"
    Install-WingetPackage -Package "9NRX63209R7B" -Name "Outlook for Windows" -Source "msstore"
    Install-WingetPackage -Package "9N2D0P16C80H" -Name "Affinity Designer 2" -Source "msstore"
    Install-WingetPackage -Package "9P8DVF1XW02V" -Name "Affinity Photo 2" -Source "msstore"
    Install-WingetPackage -Package "9NTV2DZ11KD9" -Name "Affinity Publisher 2" -Source "msstore"
    Install-WingetPackage -Package "TheDocumentFoundation.LibreOffice" -Name "LibreOffice" -Location "$AppRoot\LibreOffice"
}

###############################################################################################################
# DevTools
###############################################################################################################
Invoke-Step "Install development tools" {
    Install-WingetPackage -Package "Git.Git" -Name "Git" -Location "$AppRoot\Git"
    Install-WingetPackage -Package "BurntSushi.ripgrep.MSVC" -Name "ripgrep"
    Install-WingetPackage -Package "Axosoft.GitKraken" -Name "GitKraken" -Location "$AppRoot\GitKraken"
    Install-WingetPackage -Package "Docker.DockerDesktop" -Name "Docker Desktop" -Location "$AppRoot\DockerDesktop"
    Install-WingetPackage -Package "JetBrains.Toolbox" -Name "JetBrains Toolbox" -Location "$AppRoot\JetBrains Toolbox"
    Install-WingetPackage -Package "Microsoft.VisualStudioCode" -Name "Visual Studio Code" -Location "$AppRoot\Visual Studio Code"
    Install-WingetPackage -Package "Microsoft.Azure.StorageExplorer" -Name "Azure Storage Explorer" -Location "$AppRoot\Azure Storage Explorer"
    Install-WingetPackage -Package "Bruno.Bruno" -Name "Bruno" -Location "$AppRoot\Bruno"
    Install-WingetPackage -Package "Microsoft.AzureCLI" -Name "Azure CLI" -Location "$AppRoot\Azure CLI"
    Install-WingetPackage -Package "Azure VPN Client" -Name "Azure VPN Client" -Match "Name" -Source "msstore"
}

###############################################################################################################
# DotNet
###############################################################################################################
Invoke-Step "Install .NET" {
    foreach ($package in $DotNetSdkPackages) {
        Install-WingetPackage -Package $package -Name $package
    }
    Update-ProcessPath

    $installedTools = dotnet tool list --global 2>$null
    if ($installedTools -match "^dotnet-ef\s") {
        Write-Host "OK dotnet-ef already installed"
    }
    else {
        dotnet tool install --global dotnet-ef
        if ($LASTEXITCODE -ne 0) {
            throw "dotnet failed while installing dotnet-ef"
        }
    }

    Install-AzureArtifactsCredentialProvider
    dotnet dev-certs https --clean
    if ($LASTEXITCODE -ne 0) {
        throw "dotnet failed while cleaning HTTPS developer certificates"
    }

    dotnet dev-certs https --trust
    if ($LASTEXITCODE -ne 0) {
        throw "dotnet failed while trusting the HTTPS developer certificate"
    }
}

###############################################################################################################
# Node
###############################################################################################################
Invoke-Step "Install Node tooling" {
    Install-NodeWithVersionManager

    foreach ($package in $NodePackages) {
        Install-NpmPackage -Package $package
    }

    pnpm config set global-dir "D:\Cache\PNPM"
    if ($LASTEXITCODE -ne 0) {
        throw "pnpm failed while setting the global directory"
    }

    New-GlobalNpmrc
}

###############################################################################################################
# Games
###############################################################################################################
Invoke-Step "Install games" {
    Install-WingetPackage -Package "Valve.Steam" -Name "Steam" -Location "$GameRoot\Steam"
}

###############################################################################################################
# Project Folders
###############################################################################################################
Invoke-Step "Create project folders" {
    New-ProjectDirectories
}

###############################################################################################################
# Additional tips
###############################################################################################################
Write-Host @"

===========================================================================================================
 Setup complete! Here are some additional tips:
===========================================================================================================

 Custom Certificates:
   Import your certificate into "Trusted Root Certification Authorities" for the local machine.

 Rider:
   Install Rider, WebStorm, or DataGrip from JetBrains Toolbox.

 Proton:
   Proton Mail, Pass, VPN, and Drive are installed through winget.

 Capacities:
   Download the Windows app from https://capacities.io/download-app/

 Quest PDF Companion:
   Download the Windows package from https://www.questpdf.com/companion/download.html

 RustConn:
   RustConn is currently Linux-focused. Use WSL/SSH tooling or install a Windows alternative manually.

 A reboot may be required for WSL2, Docker Desktop, Windows feature changes, and debloat settings.
===========================================================================================================
"@
