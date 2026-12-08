function Install-Go {
    $tempDir =  $env:TEMP
    if ($false -eq (Test-Path -Path $tempDir)) {
        Write-Host("Invalid TEMP dir PATH : " + $tempDir + " ") -ForegroundColor Red
        exit 1
    }

    $tempGo = Join-Path -Path $tempDir -ChildPath "gotemp"
    Write-Host("creating gotemp dir : " + $tempGo + " ")
    New-Item -Path $tempGo -ItemType "directory" -Force -ErrorAction Stop
    if ($false -eq (Test-Path -Path $tempGo)) {
        Write-Host("Invalid tempGo : " + $tempGo + " ") -ForegroundColor Red
        exit 1
    }

   # Microsoft build of Go, pinned by SHA256; the repo's go.mod files require this version.
   $goZip = "go1.27.4-20261110.2.windows-amd64.zip"
   $url = "https://download.visualstudio.microsoft.com/download/pr/b32709ee-0545-4d3f-913f-bf51b626be52/047873dd94d8bdb8e5298a6f465c1d82/$goZip"
   $expectedSha256 = "4f8e74152881060f4f5173c27fb43d1c94287cae305c54548fcccb6e2d9f628f"
   $output = Join-Path -Path $tempGo -ChildPath $goZip
   Write-Host("downloading go zip into directory path : " + $output + "  ...")
   Invoke-WebRequest -Uri $url -OutFile $output -ErrorAction Stop
   $actualSha256 = (Get-FileHash -Path $output -Algorithm SHA256).Hash.ToLowerInvariant()
   if ($actualSha256 -ne $expectedSha256) {
       Write-Host("go zip SHA256 mismatch. expected: " + $expectedSha256 + " actual: " + $actualSha256) -ForegroundColor Red
       exit 1
   }
   Write-Host("downloading of go zip into directory path : " + $output + "  completed")

   Write-Host("installing go ...")
   $goRoot = Join-Path -Path $env:SYSTEMDRIVE -ChildPath "go"
   if (Test-Path -Path $goRoot) {
       Remove-Item -Path $goRoot -Recurse -Force -ErrorAction Stop
   }
   Expand-Archive -Path $output -DestinationPath $env:SYSTEMDRIVE -Force -ErrorAction Stop
   Write-Host("installing go completed")

   Write-Host "updating PATH variable"
   $goBin = Join-Path -Path $goRoot -ChildPath "bin"
   $path = $goBin + ";" + $env:PATH
   [System.Environment]::SetEnvironmentVariable("PATH", $path, "PROCESS")
   [System.Environment]::SetEnvironmentVariable("PATH", $path, "USER")
   # Later pipeline steps don't inherit this process's PATH; GOTOOLCHAIN=local blocks the public toolchain auto-download.
   Write-Host "##vso[task.prependpath]$goBin"
   Write-Host "##vso[task.setvariable variable=GOTOOLCHAIN]local"
   & (Join-Path -Path $goBin -ChildPath "go.exe") version
}

function Build-Dependencies {
    $tempDir =  $env:TEMP
    if ($false -eq (Test-Path -Path $tempDir)) {
        Write-Host("Invalid TEMP dir PATH : " + $tempDir + " ") -ForegroundColor Red
        exit 1
    }

    $tempDependencies = Join-Path -Path $tempDir -ChildPath "gcctemp"
    Write-Host("creating temp dir exist: " + $tempDependencies + " ")
    New-Item -Path $tempDependencies -ItemType "directory" -Force -ErrorAction Stop
    if ($false -eq (Test-Path -Path $tempDependencies)) {
        Write-Host("Invalid temp Dir : " + $tempDependencies + " ") -ForegroundColor Red
        exit 1
    }


    $destinationPath = Join-Path -Path $env:SYSTEMDRIVE -ChildPath "gcc"
    New-Item -Path $destinationPath -ItemType "directory" -Force -ErrorAction Stop

    Write-Host("downloading gcc : " + $destinationPath + "  ...")
    $gccDownLoadUrl = "https://github.com/microsoft/Docker-Provider/releases/download/tdm-gcc/TDM-GCC-64.zip"
    $gccPath =  Join-Path -Path $destinationPath -ChildPath "gcc.zip"
    Invoke-WebRequest -UserAgent "BuildAgent" -Uri $gccDownLoadUrl -OutFile $gccPath
    Write-Host("downloading gcc zip  file completed")

    Write-Host("extracting gcc core zip  file ....")
    Expand-Archive -LiteralPath $gccPath -DestinationPath $destinationPath -Force
    Write-Host("extracting gcc core zip  completed....")

    # set gcc environment variable
    Write-Host("updating PATH environment variable with gcc path")
    $gccBinPath = Join-Path -Path $destinationPath -ChildPath "bin"

    $ProcessPathEnv = [System.Environment]::GetEnvironmentVariable("PATH", "PROCESS")
    $ProcessPathEnv = $ProcessPathEnv + ";" + $gccBinPath

    $UserPathEnv = [System.Environment]::GetEnvironmentVariable("PATH", "USER")
    $UserPathEnv = $UserPathEnv + ";" + $gccBinPath

    $MachinePathEnv = [System.Environment]::GetEnvironmentVariable("PATH", "Machine")
    $MachinePathEnv = $MachinePathEnv + ";" + $gccBinPath

    [System.Environment]::SetEnvironmentVariable("PATH", $ProcessPathEnv, "PROCESS")
    [System.Environment]::SetEnvironmentVariable("PATH", $UserPathEnv, "USER")
    [System.Environment]::SetEnvironmentVariable("PATH", $MachinePathEnv, "MACHINE")
}

function Install-DotNetCoreSDK() {
    $tempDir =  $env:TEMP
    if ($false -eq (Test-Path -Path $tempDir)) {
        Write-Host("Invalid TEMP dir : " + $tempDir + " ") -ForegroundColor Red
        exit 1
    }

    $dotNetSdkTemp = Join-Path -Path $tempDir -ChildPath "dotNetSdk"
    Write-Host("creating dotNetSdkTemp dir : " + $dotNetSdkTemp + " ")
    New-Item -Path $dotNetSdkTemp -ItemType "directory" -Force -ErrorAction Stop
    if ($false -eq (Test-Path -Path $dotNetSdkTemp)) {
        Write-Host("Invalid dotNetSdkTemp : " + $tempDir + " ") -ForegroundColor Red
        exit 1
    }

   # The CertificateGenerator global.json is the single source of truth for the SDK version.
   $globalJsonPath = Join-Path -Path $PSScriptRoot -ChildPath "..\..\..\build\windows\installer\certificategenerator\global.json"
   $dotNetSdkVersion = (Get-Content -Path $globalJsonPath -Raw -ErrorAction Stop | ConvertFrom-Json).sdk.version
   if ([string]::IsNullOrEmpty($dotNetSdkVersion)) {
       Write-Host("Unable to read the .NET SDK version from : " + $globalJsonPath + " ") -ForegroundColor Red
       exit 1
   }

   $url = "https://dotnetcli.blob.core.windows.net/dotnet/Sdk/$dotNetSdkVersion/dotnet-sdk-$dotNetSdkVersion-win-x64.exe"
   $output = Join-Path -Path $dotNetSdkTemp -ChildPath "dotnet-sdk-$dotNetSdkVersion-win-x64.exe"

   Write-Host("downloading .NET SDK " + $dotNetSdkVersion + ": " + $dotNetSdkTemp + "  ...")
   Invoke-WebRequest -Uri $url -OutFile $output -ErrorAction Stop
   Write-Host("downloading .NET SDK " + $dotNetSdkVersion + ": " + $dotNetSdkTemp + " completed")

   # install dotNet sdk
   Write-Host("installing .NET SDK " + $dotNetSdkVersion + " ...")
   Start-Process -Wait $output -ArgumentList " /q /norestart"
   Write-Host("installing .NET SDK " + $dotNetSdkVersion + " completed")
}

function Install-Docker() {
    $tempDir =  $env:TEMP
    if ($false -eq (Test-Path -Path $tempDir)) {
        Write-Host("Invalid TEMP dir PATH : " + $tempDir + " ") -ForegroundColor Red
        exit 1
    }

    $dockerTemp = Join-Path -Path $tempDir -ChildPath "docker"
    Write-Host("creating docker temp dir : " + $dockerTemp + " ")
    New-Item -Path $dockerTemp -ItemType "directory" -Force -ErrorAction Stop
    if ($false -eq (Test-Path -Path $dockerTemp)) {
        Write-Host("Invalid dockerTemp : " + $tempDir + " ") -ForegroundColor Red
        exit 1
    }

   $url = "https://desktop.docker.com/win/main/amd64/Docker%20Desktop%20Installer.exe"
   $output = Join-Path -Path $dockerTemp -ChildPath "docker-desktop-installer.exe"
   Write-Host("downloading docker-desktop-installer: " + $dockerTemp + "  ...")
   Invoke-WebRequest -Uri $url -OutFile $output -ErrorAction Stop
   Write-Host("downloading docker-desktop-installer: " + $dockerTemp + "  completed")

   # install docker
   Write-Host("installing docker for desktop ...")
   Start-Process $output -Wait -ArgumentList 'install --quiet'
   Write-Host("installing docker for desktop completed")
}

function Install-cmetrics() {
    #Install flex and bison
    choco install -y winflexbison3

    $destinationPath = Join-Path -Path $env:SYSTEMDRIVE -ChildPath "cmetrics"
    New-Item -Path $destinationPath -ItemType "directory" -Force -ErrorAction Stop
    #Clone cmetrics repo and install cmetrics and all its dependencies
    git clone --recursive https://github.com/calyptia/cmetrics.git
	cd cmetrics
	git checkout v0.6.0
	git submodule sync
	git -c protocol.version=2 submodule update --init --force --depth=1
	git submodule foreach git config --local gc.auto 0
	cmake --fresh -G "MinGW Makefiles" -DCMAKE_C_FLAGS="-Wno-error=implicit-function-declaration" -DCMAKE_INSTALL_PREFIX="$destinationPath" .
	make
	make install
}

# speed up Invoke-WebRequest
# https://stackoverflow.com/questions/28682642/powershell-why-is-using-invoke-webrequest-much-slower-than-a-browser-download
$ProgressPreference = 'SilentlyContinue'

Write-Host "Install Microsoft Go 1.27.4 version"
Install-Go
Write-Host "Install Build dependencies"
Build-Dependencies

Write-Host "Install .NET SDK pinned by CertificateGenerator global.json"
Install-DotNetCoreSDK

Write-Host "Install Docker"
Install-Docker

Write-Host "Install cmetrics library"
Install-cmetrics

Write-Host "successfully installed required pre-requisites" -ForegroundColor Green
