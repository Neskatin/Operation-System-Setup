###############################################################################################################
# Deblot Windows https://github.com/Raphire/Win11Debloat
###############################################################################################################
& ([scriptblock]::Create((irm "https://win11debloat.raphi.re/"))) -Silent -RemoveApps -RemoveCommApps -RemoveDevApps -ClearStart -HideSearchTb -HideTaskview -HideChat -DisableWidgets -DisableCopilot -DisableRecall -HideGallery -DisableTelemetry -DisableBing -DisableSuggestions -ShowKnownFileExt

###############################################################################################################
# Windows Features
###############################################################################################################
winget install "Microsoft.WSL" --silent --accept-package-agreements --disable-interactivity
Enable-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform
winget install "Canonical.Ubuntu.2204" --silent --accept-package-agreements --disable-interactivity

###############################################################################################################
# Install Essentials apps
###############################################################################################################
winget install "Proton.ProtonPass" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\ProtonPass"
winget install "Nvidia.GeForceExperience" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\GeForceExperience"

###############################################################################################################
# Browser
###############################################################################################################
winget install "Brave.Brave" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\Brave"
winget install "Google.Chrome" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\Chrome"
winget install "Mozilla.Firefox" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\Firefox"
winget install "Microsoft.Edge" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\Edge"

###############################################################################################################
# Office Tools
###############################################################################################################
winget install "Appest.TickTick" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\TickTick"
winget install "Microsoft To Do" --source msstore --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\Microsoft To Do"
winget install "Microsoft.Office" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\Office"
winget install "Microsoft.Teams" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\Teams"

###############################################################################################################
# Node
###############################################################################################################
winget install "OpenJS.NodeJS.LTS" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\NodeJS"
npm install --global pnpm
npm install --global bun
npm install --global yarn
npm install --global @angular/cli
npm install --global vsts-npm-auth

# Set the cache locations
pnpm config set global-dir "D:\Cache\PNPM"

###############################################################################################################
# DotNet
###############################################################################################################
winget install "Microsoft.DotNet.SDK.8" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\DotNet8"
winget install "Microsoft.DotNet.SDK.9" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\DotNet9"
dotnet tool install --global dotnet-ef

https://github.com/microsoft/artifacts-credprovider/blob/master/helpers/installcredprovider.ps1

###############################################################################################################
# DevTools
###############################################################################################################
winget install "Git.Git" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\Git"
winget install "Axosoft.GitKraken" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\GitKraken"
winget install "Docker.DockerDesktop" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\DockerDesktop"
winget install "JetBrains.Toolbox" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\Toolbox"
winget install "JetBrains.Rider" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\Rider"
winget install "JetBrains.WebStorm" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\WebStorm"
winget install "JetBrains.DataGrip" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\DataGrip"
winget install "Microsoft.VisualStudioCode" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\Visual Studio Code"
winget install "Microsoft.AzureDataStudio" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\Azure Data Studio"
winget install "Microsoft.SQLServerManagementStudio" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\SQL Server Management Studio"
winget install "Microsoft.Azure.StorageExplorer" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\Azure Storage Explorer"
winget install "Postman.Postman" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\Postman"
winget install "Azure VPN Client" --source msstore --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\Azure VPN Client"
winget install "Microsoft.AzureCLI" --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\AzureCLI"

###############################################################################################################
# Design Tools
###############################################################################################################
winget install "Affinity Designer 2" --source msstore --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\Affinity Designer 2"
winget install "Affinity Publisher 2" --source msstore --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\Affinity Publisher 2"
winget install "Affinity Photo 2" --source msstore --silent --accept-package-agreements --disable-interactivity --location "D:\Apps\Affinity Photo 2"

###############################################################################################################
# Games
###############################################################################################################
winget install "Valve.Steam" --silent --accept-package-agreements --disable-interactivity --location "D:\Games\Steam"
winget install "Blizzard.BattleNet" --silent --accept-package-agreements --disable-interactivity --location "D:\Games\BattleNet"
winget install "GOG.Galaxy" --silent --accept-package-agreements --disable-interactivity --location "D:\Games\GOG Galaxy"

###############################################################################################################
# Manuel installs 
###############################################################################################################
Write-Host @'
-------------------------------------------------------------------------------------------------

The following apps has to be installed by hand:
- Capacities
- Paperless

Action to take
- Disable Killer Network Service

'@
