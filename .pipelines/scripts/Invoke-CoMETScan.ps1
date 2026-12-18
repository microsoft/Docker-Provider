[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$Image,

    [Parameter(Mandatory)]
    [ValidateSet('linux/amd64', 'linux/arm64', 'windows/amd64')]
    [string]$Platform,

    [Parameter(Mandatory)]
    [string]$ResultsDirectory
)

# Scans a published image with standalone CoMET (https://aka.ms/CoMET). The Docker client must
# already be logged in to the image's registry; the pipeline runs `az acr login` first.

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
Set-StrictMode -Version Latest

function Invoke-Docker {
    param([string[]]$Arguments)

    & docker @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Docker $($Arguments[0]) failed with exit code $LASTEXITCODE."
    }
}

function Save-CoMETWindowsLogs {
    # CoMET's console log (workspace\logs\console_log-<run ID>) and the Qualys QScanUtil log
    # (<digest>_log.txt) stay in CoMET's shared volume after the scan containers exit.
    param([string]$Destination)

    try {
        $volume = & docker volume inspect scanutilitywin --format '{{.Mountpoint}}'
        if ($LASTEXITCODE -ne 0 -or -not $volume) {
            throw "docker volume inspect failed with exit code $LASTEXITCODE."
        }
        $logs = @(Get-ChildItem -LiteralPath "$volume".Trim() -Recurse -File -Force -ErrorAction Stop |
            Where-Object { $_.Name -like 'console_log-*' -or $_.Name -like '*_log.txt' -or $_.Name -like '*-metadata.json' })
        if ($logs.Count -eq 0) {
            throw "no CoMET or Qualys logs in $volume."
        }
        $logDirectory = Join-Path $Destination 'scanner-logs'
        New-Item -ItemType Directory -Path $logDirectory -Force | Out-Null
        $logs | Copy-Item -Destination $logDirectory -Force
        $consoleLog = $logs | Where-Object Name -like 'console_log-*' | Sort-Object LastWriteTimeUtc | Select-Object -Last 1
        if ($consoleLog) {
            Write-Host "===== CoMET log $($consoleLog.Name) ====="
            Get-Content -LiteralPath $consoleLog.FullName | Out-Host
        }
    } catch {
        Write-Host "##vso[task.logissue type=warning]Could not collect the CoMET logs: $($_.Exception.Message)"
    }
}

function ConvertTo-ComparableVersion {
    param([string]$Value)

    if ($Value -match '^v?(\d+(\.\d+){0,3})') {
        $text = $Matches[1]
        if ($text -notmatch '\.') { $text += '.0' }
        return [version]$text
    }
    return $null
}

function Write-QualysInformationalDetections {
    # Qualys's raw report flags more vulnerabilities than CoMET's report, which keeps only what TVM
    # treats as actionable in S360 (https://aka.ms/VulnMgmtKnownGaps). List the rest for visibility
    # only: they never raise warnings or affect the job. Returns their count, or $null on error.
    param([string]$XmlPath, [string[]]$ReportedIds, [string]$TargetOS, [string]$Target)

    try {
        [xml]$qualysReport = Get-Content -LiteralPath $XmlPath -Raw
        $qids = [System.Collections.Generic.HashSet[string]]::new()
        $packages = [System.Collections.Generic.List[object]]::new()
        $others = [System.Collections.Generic.List[string]]::new()
        foreach ($vuln in @($qualysReport.SelectNodes('/HOST/VULN'))) {
            $qidNode = $vuln.SelectSingleNode('QID')
            $flagsNode = $vuln.SelectSingleNode('FLAGS')
            $resultNode = $vuln.SelectSingleNode('RESULT')
            $qid = if ($qidNode) { $qidNode.InnerText.Trim() } else { '' }
            $flags = if ($flagsNode) { @($flagsNode.InnerText.Split(',').Trim()) } else { @() }
            if (-not $qid -or $flags -notcontains 'v' -or $qid -in $ReportedIds) { continue }
            [void]$qids.Add($qid)
            $lines = @($(if ($resultNode) { $resultNode.InnerText -split "`r?`n" } else { @() }) |
                ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -notlike '#table*' })
            if ($lines.Count -gt 1 -and $lines[0] -like 'Package Installed_Version Required_Version*') {
                $columns = @($lines[0] -split ' ').Count
                foreach ($line in $lines[1..($lines.Count - 1)]) {
                    # Qualys tables encode spaces in a cell as "_" and underscores as "__".
                    $cells = @($line -split ' ' | ForEach-Object { ($_ -replace '__', "`0") -replace '_', ' ' -replace "`0", '_' })
                    if ($cells.Count -lt 4) { continue }
                    $path = $cells[-1] -replace '^Files/', 'C:\'
                    if ($path -like 'C:\*') { $path = $path.Replace('/', '\') }
                    if ($TargetOS -eq 'linux' -and -not $path.StartsWith('/')) { $path = "/$path" }
                    $packages.Add([pscustomobject]@{
                            Qid = $qid; Package = $cells[0]; Installed = $cells[1]; Required = $cells[2]
                            Language = if ($columns -ge 5) { $cells[3] } else { 'OS' }; Path = $path
                        })
                }
            } else {
                $detail = if ($lines.Count -gt 0) { $lines[0] } else { 'no details' }
                if ($detail.Length -gt 160) { $detail = $detail.Substring(0, 160) + '...' }
                $others.Add("QID ${qid}: $detail")
            }
        }

        if ($qids.Count -eq 0) {
            Write-Host "Qualys's raw report (result.xml) has no detections beyond CoMET's report."
            return 0
        }
        Write-Host "##[group]Informational only: Qualys's raw report (result.xml) flags $($qids.Count) more vulnerabilities in $Target that CoMET's report leaves out"
        Write-Host 'These are informational only. CoMET reports only what TVM treats as actionable in S360 (https://aka.ms/VulnMgmtKnownGaps); these detections are not CoMET findings, raise no warnings and do not affect this job.'
        Write-Host 'Language, package and installed version (highest fixed version; QIDs): path'
        $groups = @($packages | Group-Object Language, Package, Installed |
            Sort-Object { $_.Group[0].Language }, { $_.Group[0].Package }, { $_.Group[0].Installed })
        foreach ($group in $groups | Select-Object -First 60) {
            $first = $group.Group[0]
            $groupQids = @($group.Group.Qid | Sort-Object -Unique)
            $fixes = @($group.Group.Required | Where-Object { ConvertTo-ComparableVersion $_ } |
                Sort-Object { ConvertTo-ComparableVersion $_ } -Descending)
            $fix = if ($fixes.Count -gt 0) { "fixed in $($fixes[0])" } else { 'no fixed version' }
            $paths = @($group.Group.Path | Sort-Object -Unique)
            $where = if ($paths.Count -gt 1) { "$($paths[0]) (+$($paths.Count - 1) more)" } else { $paths[0] }
            Write-Host ('  {0,-6} {1} {2} ({3}; QIDs {4}): {5}' -f $first.Language, $first.Package,
                $first.Installed, $fix, ($groupQids -join ','), $where)
        }
        if ($groups.Count -gt 60) {
            Write-Host "  ... and $($groups.Count - 60) more packages; see result.xml."
        }
        foreach ($other in $others) {
            Write-Host "  $other"
        }
        Write-Host '##[endgroup]'
        return $qids.Count
    } catch {
        Write-Host "Could not list the informational Qualys detections from ${XmlPath}: $($_.Exception.Message)"
        return $null
    }
}

$targetOS, $targetArchitecture = $Platform.Split('/')
$scanner = "mcr.microsoft.com/tvm-containers/shavsa/comet:v1-$targetOS-amd64"
New-Item -ItemType Directory -Path $ResultsDirectory -Force | Out-Null
$ResultsDirectory = (Resolve-Path -LiteralPath $ResultsDirectory).Path
$metadata = [ordered]@{
    image = $Image
    platform = $Platform
    scanner = $scanner
    imageId = $null
    repoDigests = @()
    scannerId = $null
    scannerRepoDigests = @()
    scanExitCode = $null
    vulnerabilityCount = $null
    informationalDetectionCount = $null
}

try {
    foreach ($name in @('SYSTEM_ACCESSTOKEN', 'SYSTEM_COLLECTIONURI', 'SYSTEM_TEAMPROJECTID',
            'SYSTEM_PLANID', 'SYSTEM_JOBID')) {
        if ([string]::IsNullOrWhiteSpace([Environment]::GetEnvironmentVariable($name))) {
            throw "Required pipeline environment variable $name is missing."
        }
    }

    $info = Invoke-Docker -Arguments @('info', '--format', '{{json .}}') | ConvertFrom-Json
    Write-Host "Docker $($info.ServerVersion): OSType=$($info.OSType), Driver=$($info.Driver), DockerRootDir=$($info.DockerRootDir)"
    if ($info.OSType -ne $targetOS) {
        throw "The $Platform image requires a $targetOS Docker daemon; found $($info.OSType)."
    }
    if ($targetOS -eq 'linux' -and $info.Driver -ne 'overlay2') {
        throw "CoMET requires Docker overlay2 for full OS and language scanning; found $($info.Driver)."
    }
    # CoMET mounts the default Docker data root into its Qualys scanner container.
    $cometDockerRoot = if ($targetOS -eq 'windows') { 'C:\ProgramData\docker' } else { '/var/lib/docker' }
    if ($info.DockerRootDir -ne $cometDockerRoot) {
        Write-Host "##vso[task.logissue type=warning]Docker data root is $($info.DockerRootDir), but CoMET mounts $cometDockerRoot into its Qualys scanner; the scan may fail."
    }

    # CoMET cannot pull images itself; it scans the local copy through the Docker API.
    Invoke-Docker -Arguments @('pull', '--platform', $Platform, $Image) | Out-Host
    $target = Invoke-Docker -Arguments @('image', 'inspect', '--format', '{{json .}}', $Image) | ConvertFrom-Json
    if ($target.Os -ne $targetOS -or $target.Architecture -ne $targetArchitecture) {
        throw "Pulled image platform $($target.Os)/$($target.Architecture) does not match $Platform."
    }
    $metadata.imageId = $target.Id
    $metadata.repoDigests = @($target.RepoDigests)
    Invoke-Docker -Arguments @('pull', '--platform', "$targetOS/amd64", $scanner) | Out-Host
    $scannerInfo = Invoke-Docker -Arguments @('image', 'inspect', '--format', '{{json .}}', $scanner) | ConvertFrom-Json
    $metadata.scannerId = $scannerInfo.Id
    $metadata.scannerRepoDigests = @($scannerInfo.RepoDigests)

    $oidcUri = '{0}{1}/_apis/distributedtask/hubs/build/plans/{2}/jobs/{3}/oidctoken?api-version=7.1-preview.1' -f `
        $env:SYSTEM_COLLECTIONURI, $env:SYSTEM_TEAMPROJECTID, $env:SYSTEM_PLANID, $env:SYSTEM_JOBID
    $response = Invoke-RestMethod -Uri $oidcUri -Method Post -Body '{}' -ContentType 'application/json' `
        -Headers @{ Authorization = "Bearer $env:SYSTEM_ACCESSTOKEN" }
    if ([string]::IsNullOrWhiteSpace($response.oidcToken)) {
        throw 'Azure DevOps returned an empty CoMET OIDC token.'
    }
    Write-Host "##vso[task.setsecret]$($response.oidcToken)"

    # CoMET gives Qualys the supported languages that are not requested (--disable-sca-lang-list),
    # and Qualys rejects an empty list (exit code 14, invalid arguments), so PHP stays excluded.
    $scanLanguages = 'JAVA,Python,Go,Node.js,.Net,Ruby,Rust'
    $dockerArguments = @('run', '--rm')
    if ($targetOS -eq 'windows') {
        # The Windows scanner entrypoint re-parses its arguments with powershell -Command, which
        # would otherwise split the comma-separated list into an array.
        $scanLanguages = "'$scanLanguages'"
        $containerResults = 'C:\results'
        # CoMET runs Qualys in its own Hyper-V container, but CoMET itself needs process isolation:
        # under Hyper-V isolation the mounted Docker pipe closes ("The pipe is being closed.") before
        # CoMET's docker run returns the Qualys exit code, and CoMET reports a VM scan failure.
        # Process isolation requires an agent with the scanner image's Windows build (Server 2022).
        $dockerArguments += @(
            '--isolation=process',
            '--mount', 'type=npipe,source=\\.\pipe\docker_engine,target=\\.\pipe\docker_engine',
            '--volume', 'scanutilitywin:C:\internal',
            '--volume', 'qualys_binaries_volume:C:\qualys_binaries'
        )
    } else {
        $containerResults = '/results'
        $dockerArguments += @(
            '--volume', '/var/run/docker.sock:/var/run/docker.sock',
            '--volume', 'scanutility:/internal'
        )
    }
    $dockerArguments += @(
        '--mount', "type=bind,source=$ResultsDirectory,target=$containerResults",
        $scanner, 'scan',
        '--oidc-token', $response.oidcToken,
        '--force-manifest-download',
        '--scan-result-path', $containerResults,
        # CoMET prints findings at or above this CVSS score as Spectre.Console markup without
        # escaping, and a "[" in any finding aborts the scan before the reports are saved. CVSS
        # never exceeds 10, so this suppresses that table; findings are summarized below instead.
        '--min-severity-results', '1000',
        '--scan-languages', $scanLanguages,
        $Image
    )

    & docker @dockerArguments
    $metadata.scanExitCode = $LASTEXITCODE
    $jsonReports = @(Get-ChildItem -LiteralPath $ResultsDirectory -Recurse -Filter '*.json' -File |
        Where-Object Name -ne 'scan-metadata.json')
    $xmlReports = @(Get-ChildItem -LiteralPath $ResultsDirectory -Recurse -Filter '*.xml' -File)
    if ($metadata.scanExitCode -notin @(0, 1) -or $jsonReports.Count -eq 0 -or $xmlReports.Count -eq 0) {
        # The Windows scanner's exit code doesn't reflect CoMET errors, and CoMET writes their
        # details only to its log, so a missing report is the failure signal there.
        if ($targetOS -eq 'windows') {
            Save-CoMETWindowsLogs -Destination $ResultsDirectory
        }
        if ($metadata.scanExitCode -notin @(0, 1)) {
            throw "CoMET could not scan $Image ($Platform); exit code $($metadata.scanExitCode)."
        }
        throw 'CoMET did not produce both JSON and XML reports; the scan is incomplete.'
    }

    $reportPath = Join-Path $ResultsDirectory 'result.json'
    $report = Get-Content -LiteralPath $reportPath -Raw | ConvertFrom-Json
    if ($null -eq $report.PSObject.Properties['vulnerabilities']) {
        throw "The CoMET report $reportPath has no vulnerabilities list."
    }
    $vulnerabilities = @($report.vulnerabilities | Where-Object { $null -ne $_ } |
        Sort-Object -Property severity -Descending)
    $metadata.vulnerabilityCount = $vulnerabilities.Count
    if ($vulnerabilities.Count -gt 0) {
        $bands = [ordered]@{
            critical = @($vulnerabilities | Where-Object { $_.severity -ge 9 }).Count
            high = @($vulnerabilities | Where-Object { $_.severity -ge 7 -and $_.severity -lt 9 }).Count
            medium = @($vulnerabilities | Where-Object { $_.severity -ge 4 -and $_.severity -lt 7 }).Count
            low = @($vulnerabilities | Where-Object { $_.severity -lt 4 }).Count
        }
        Write-Host 'Highest-severity CoMET findings (QID, CVSS, name):'
        $vulnerabilities | Select-Object -First 25 | ForEach-Object {
            Write-Host ('  {0,-10} {1,5}  {2}' -f $_.id, $_.severity, $_.name)
        }
        $bandSummary = ($bands.GetEnumerator() | ForEach-Object { "$($_.Value) $($_.Key)" }) -join ', '
        Write-Host "##vso[task.logissue type=warning]CoMET found $($vulnerabilities.Count) vulnerabilities ($bandSummary) in $Image ($Platform). See the CoMET report artifact; findings are non-blocking during rollout."
    } else {
        Write-Host "CoMET found no vulnerabilities in $Image ($Platform)."
    }
    $metadata.informationalDetectionCount = Write-QualysInformationalDetections `
        -XmlPath (Join-Path $ResultsDirectory 'result.xml') -ReportedIds @($vulnerabilities | ForEach-Object { "$($_.id)" }) `
        -TargetOS $targetOS -Target "$Image ($Platform)"
} finally {
    $metadata | ConvertTo-Json -Depth 4 |
        Set-Content -LiteralPath (Join-Path $ResultsDirectory 'scan-metadata.json') -Encoding UTF8
}

# PowerShell@2 propagates LASTEXITCODE; findings are advisory, unlike scanner errors.
$global:LASTEXITCODE = 0
