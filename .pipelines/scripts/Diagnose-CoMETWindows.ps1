[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$TargetImage,

    [Parameter(Mandatory)]
    [string]$ControlImage,

    [Parameter(Mandatory)]
    [string]$OutputDirectory
)

# TEMPORARY diagnostics for the CoMET Windows "VM scan failure" (Qualys exit code 1). Not for merge.
# Runs CoMET and Qualys QScanUtil directly in several configurations and keeps QScanUtil's own
# log (*_log.txt), which it writes to the scanutilitywin volume, after every run.

$ErrorActionPreference = 'Continue'
$PSNativeCommandUseErrorActionPreference = $false

$scanner = 'mcr.microsoft.com/tvm-containers/shavsa/comet:v1-windows-amd64'
$ourLanguages = 'JAVA,Python,Go,Node.js,.Net,Ruby,Rust'
$excludeDirs = '%CommonProgramFiles%,%windir%,%ProgramFiles(x86)%,%Programdata%,c:\Program Files\Common Files,c:\Windows,c:\Program Files (x86),c:\ProgramData'
$scaCommon = @('/perform-sca-scan:true', '/disallow-internet-access-for-sca', '/sca-scan-timeout-in-seconds:1000',
    '/Vuln4jScan:false')
$summary = [System.Collections.Generic.List[object]]::new()
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$OutputDirectory = (Resolve-Path -LiteralPath $OutputDirectory).Path

function Invoke-Docker {
    param([string[]]$Arguments)
    & docker @Arguments 2>&1 | ForEach-Object { "$_" } | Out-Host
    return $LASTEXITCODE
}

function Get-OidcToken {
    $uri = '{0}{1}/_apis/distributedtask/hubs/build/plans/{2}/jobs/{3}/oidctoken?api-version=7.1-preview.1' -f `
        $env:SYSTEM_COLLECTIONURI, $env:SYSTEM_TEAMPROJECTID, $env:SYSTEM_PLANID, $env:SYSTEM_JOBID
    $response = Invoke-RestMethod -Uri $uri -Method Post -Body '{}' -ContentType 'application/json' `
        -Headers @{ Authorization = "Bearer $env:SYSTEM_ACCESSTOKEN" }
    Write-Host "##vso[task.setsecret]$($response.oidcToken)"
    return $response.oidcToken
}

function Get-VolumePath {
    # Returns the volume's host directory only when the agent can actually read it.
    $path = & docker volume inspect scanutilitywin --format '{{.Mountpoint}}' 2>$null
    if ($LASTEXITCODE -ne 0 -or -not $path) { return $null }
    $path = "$path".Trim()
    try {
        Get-ChildItem -LiteralPath $path -Force -ErrorAction Stop | Out-Null
        return $path
    } catch {
        Write-Host "Cannot read ${path}: $($_.Exception.Message)"
        return $null
    }
}

function Invoke-VolumeCommand {
    # Fallback when the agent cannot read the volume's host directory directly.
    param([string]$Command, [string]$HostDirectory)
    $arguments = @('run', '--rm', '--entrypoint', 'cmd', '--volume', 'scanutilitywin:C:\data')
    if ($HostDirectory) { $arguments += @('--mount', "type=bind,source=$HostDirectory,target=C:\out") }
    $arguments += @($scanner, '/c', $Command)
    return Invoke-Docker -Arguments $arguments
}

function Clear-ScanOutput {
    # Same files CoMET deletes before each attempt (WindowsScanOutput.ClearAllFiles); manifest.db is kept.
    $volume = Get-VolumePath
    if ($volume) {
        Get-ChildItem -LiteralPath $volume -File -Force |
            Where-Object { $_.Name -like '*_changelist.db' -or $_.Name -like '*_log.txt' -or $_.Name -like '*-metadata.json' -or $_.Name -like '*snapshot*' } |
            Remove-Item -Force -ErrorAction SilentlyContinue
    } else {
        Invoke-VolumeCommand -Command 'del /q C:\data\*_changelist.db C:\data\*_log.txt C:\data\*-metadata.json C:\data\*snapshot* 2>nul & exit 0' | Out-Null
    }
}

function Save-ScanOutput {
    param([string]$Name)
    $destination = Join-Path $OutputDirectory "$Name\volume"
    New-Item -ItemType Directory -Path $destination -Force | Out-Null
    $volume = Get-VolumePath
    Write-Host "scanutilitywin readable host path: $volume"
    if ($volume) {
        $files = @(Get-ChildItem -LiteralPath $volume -Recurse -File -Force)
        $files | ForEach-Object { '{0,12:N0} {1:u} {2}' -f $_.Length, $_.LastWriteTimeUtc, $_.FullName.Substring($volume.Length) } | Out-Host
        $files | Where-Object { $_.Name -ne 'manifest.db' -and $_.Length -lt 200MB } | ForEach-Object {
            $relative = $_.FullName.Substring($volume.Length).TrimStart('\')
            $target = Join-Path $destination $relative
            New-Item -ItemType Directory -Path (Split-Path $target) -Force | Out-Null
            Copy-Item -LiteralPath $_.FullName -Destination $target -Force
        }
    } else {
        Write-Host 'Volume directory is not readable by the agent; copying through a container.'
        Invoke-VolumeCommand -Command 'dir /s C:\data & robocopy C:\data C:\out /S /XF manifest.db /MAX:209715200 /NFL /NDL /NJH /NJS & exit 0' `
            -HostDirectory $destination | Out-Null
    }

    foreach ($log in @(Get-ChildItem -LiteralPath $destination -Recurse -File -Filter '*_log.txt')) {
        Write-Host "----- $($log.Name): error, warning and exit lines (last 200) -----"
        Select-String -LiteralPath $log.FullName -Pattern '(?i)(error|fail|exception|exit|unable|denied|cannot|could not|warn|invalid|abort)' |
            Select-Object -Last 200 | ForEach-Object { $_.Line } | Out-Host
        Write-Host "----- $($log.Name): last 120 lines -----"
        Get-Content -LiteralPath $log.FullName -Tail 120 | Out-Host
    }
    foreach ($metadata in @(Get-ChildItem -LiteralPath $destination -Recurse -File -Filter '*-metadata.json')) {
        Write-Host "----- $($metadata.Name) -----"
        Get-Content -LiteralPath $metadata.FullName -Raw | Out-Host
    }
}

function Invoke-CometVariant {
    param([string]$Name, [string]$Image, [bool]$OuterHyperV, [string]$Languages)

    $scaDescription = if ($Languages) { "include $Languages" } else { 'CoMET default (excludes Ruby,Rust,PHP)' }
    Write-Host "##[section]CoMET variant '$Name': image=$Image outerHyperV=$OuterHyperV sca=$scaDescription"
    $resultsDirectory = Join-Path $OutputDirectory "$Name\results"
    New-Item -ItemType Directory -Path $resultsDirectory -Force | Out-Null
    $token = Get-OidcToken
    $arguments = @('run', '--rm')
    if ($OuterHyperV) { $arguments += '--isolation=hyperv' }
    $arguments += @(
        '--mount', 'type=npipe,source=\\.\pipe\docker_engine,target=\\.\pipe\docker_engine',
        '--volume', 'scanutilitywin:C:\internal',
        '--volume', 'qualys_binaries_volume:C:\qualys_binaries',
        '--mount', "type=bind,source=$resultsDirectory,target=C:\results",
        $scanner, 'scan',
        '--oidc-token', $token,
        '--force-manifest-download',
        '--scan-result-path', 'C:\results',
        '--min-severity-results', '1000')
    if ($Languages) { $arguments += @('--scan-languages', "'$Languages'") }
    $arguments += $Image

    $stopwatch = [Diagnostics.Stopwatch]::StartNew()
    $exitCode = Invoke-Docker -Arguments $arguments
    $stopwatch.Stop()
    Save-ScanOutput -Name $Name
    $summary.Add([pscustomobject]@{
            Variant = $Name; Runner = 'CoMET'; Image = $Image; OuterHyperV = $OuterHyperV; Sca = $scaDescription
            ExitCode = $exitCode; Seconds = [int]$stopwatch.Elapsed.TotalSeconds
            Reports = (@(Get-ChildItem -LiteralPath $resultsDirectory -File -ErrorAction SilentlyContinue).Name -join ',')
        })
}

function Invoke-QScanUtilVariant {
    # Reproduces CoMET's own QScanUtil command (WindowsScanUtilityCommandsUtils) with different SCA flags.
    param([string]$Name, [string]$Image, [string]$ScaDescription, [string[]]$ScaArguments)

    Write-Host "##[section]Direct QScanUtil variant '$Name': image=$Image sca=$ScaDescription"
    Clear-ScanOutput
    $arguments = @('run', '--isolation', 'hyperv', '--rm', '--user', 'NT AUTHORITY\SYSTEM',
        '--entrypoint', 'c:\qualys\bin\QScanUtil.exe',
        '-v', '//./pipe/docker_engine://./pipe/docker_engine',
        '-v', 'scanutilitywin:c:\Programdata\Qualys\data',
        '-v', 'qualys_binaries_volume:c:\Qualys\bin',
        '-v', 'c:\Programdata\Docker:c:\Programdata\Docker:ro',
        $Image, "/image:$Image", '/t:100', '/l:6', '/f:c:\Programdata\Qualys\data\manifest.db') + $ScaArguments

    $stopwatch = [Diagnostics.Stopwatch]::StartNew()
    $exitCode = Invoke-Docker -Arguments $arguments
    $stopwatch.Stop()
    Save-ScanOutput -Name $Name
    $summary.Add([pscustomobject]@{
            Variant = $Name; Runner = 'QScanUtil'; Image = $Image; OuterHyperV = $null; Sca = $ScaDescription
            ExitCode = $exitCode; Seconds = [int]$stopwatch.Elapsed.TotalSeconds
            Reports = "vm=$($exitCode -band 0x3F) sca=$(($exitCode -band 0x40) -shr 6)"
        })
}

Write-Host '##[section]Environment'
Invoke-Docker -Arguments @('version') | Out-Null
Invoke-Docker -Arguments @('info') | Out-Null
Get-CimInstance Win32_OperatingSystem | Select-Object Caption, Version, BuildNumber | Format-List | Out-Host
whoami /groups | Select-String -Pattern 'Administrators|Mandatory Label' | Out-Host

Write-Host '##[section]Pull images'
foreach ($image in @($TargetImage, $scanner, $ControlImage)) {
    $pullExitCode = Invoke-Docker -Arguments @('pull', '-q', $image)
    Write-Host "pull $image -> $pullExitCode"
}
$inspect = & docker image inspect $TargetImage --format '{{json .}}' | ConvertFrom-Json
Write-Host "Target size: $([math]::Round($inspect.Size / 1GB, 2)) GB; layers: $(@($inspect.RootFS.Layers).Count); OsVersion: $($inspect.OsVersion)"
$inspect.Config | ConvertTo-Json -Depth 4 | Out-Host

$scaOurs = $scaCommon + @('/disable-sca-lang-list:PHP', "/exclude-dirs-for-sca:$excludeDirs")
$scaCometDefault = $scaCommon + @('/disable-sca-lang-list:Ruby,Rust,PHP', "/exclude-dirs-for-sca:$excludeDirs")

Invoke-CometVariant -Name '1-comet-ours' -Image $TargetImage -OuterHyperV $true -Languages $ourLanguages
Invoke-QScanUtilVariant -Name '2-qscan-no-sca' -Image $TargetImage -ScaDescription 'none (CoMET withoutsca command)' -ScaArguments @()
Invoke-QScanUtilVariant -Name '3-qscan-sca-default' -Image $TargetImage -ScaDescription 'exclude Ruby,Rust,PHP' -ScaArguments $scaCometDefault
Invoke-QScanUtilVariant -Name '4-qscan-sca-ours' -Image $TargetImage -ScaDescription 'exclude PHP' -ScaArguments $scaOurs
Invoke-CometVariant -Name '5-comet-default-languages' -Image $TargetImage -OuterHyperV $true -Languages ''
Invoke-CometVariant -Name '6-comet-process-isolation' -Image $TargetImage -OuterHyperV $false -Languages $ourLanguages
Invoke-CometVariant -Name '7-comet-control-image' -Image $ControlImage -OuterHyperV $true -Languages $ourLanguages

Write-Host '##[section]Summary'
$summary | Format-Table -AutoSize -Wrap | Out-String -Width 400 | Out-Host
$summary | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath (Join-Path $OutputDirectory 'summary.json') -Encoding UTF8
$global:LASTEXITCODE = 0
