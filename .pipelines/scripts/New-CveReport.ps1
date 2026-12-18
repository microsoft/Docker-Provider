<#
.SYNOPSIS
    Builds the ama-logs CVE report from a build's Trivy and CoMET scan results.

.DESCRIPTION
    ScanResultsDirectory holds the scan results downloaded from the build's pipeline artifacts:
      comet-<name>/result.json and scan-metadata.json, written by Invoke-CoMETScan.ps1
      trivy/trivy-<name>.json at any depth, Trivy's JSON report
    The script writes to OutputDirectory, and attaches cve-report.md to the run's Extensions tab:
      cve-report.json  the machine-readable report described below
      cve-report.md    the report in Markdown
      teams-card.json  an Adaptive Card for Send-CveReportToTeams.ps1

    The report is informational. Missing or unreadable scan results are listed in it, and neither
    they nor any other error fail the script; they raise a generic warning instead.

    cve-report.json (schemaVersion 1) has these top-level fields:
      build     run metadata: definitionName, buildId, buildNumber (the image version), url,
                summaryUrl, reason, sourceBranch, sourceBranchName, sourceVersion, repository
      images    the build's linux and windows image references
      summary   distinct vulnerabilities across all scans by severity (critical, high, medium, low,
                unknown). A vulnerability is a CVE ID, or the scanner's ID when a finding has no
                CVE, counted once at its highest severity.
      scans     one entry per scan: id (<source>/<name>), source (trivy or comet), name, image,
                platform, variant (the Windows base image version), status (succeeded, failed or
                missing), message, counts (distinct scanner IDs by severity), findingCount and, for
                CoMET, informationalDetectionCount (Qualys detections outside CoMET's report)
      packages  findings grouped by package and installed version, most severe first: package,
                ecosystem, installedVersion, severity, score, targetVersion (the lowest version
                that fixes all of them, when the versions are comparable), fixedVersions, cves,
                ids, platforms, scans, sources, paths
      findings  one entry per scan, vulnerability and package version: source, scan, image,
                platform, variant, id (Trivy's vulnerability ID, or QID-<number> for CoMET), qid,
                cves, aliases, title, severity (critical, high, medium, low or unknown), score
                (CVSS), package, ecosystem, installedVersion, fixedVersion, paths, url and, for
                CoMET, dueDate (the S360 due date)
    Trivy findings keep Trivy's severity. CoMET findings are banded by CVSS score, as
    Invoke-CoMETScan.ps1 does: critical from 9, high from 7, medium from 4, otherwise low.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$ScanResultsDirectory,

    [Parameter(Mandatory)]
    [string]$OutputDirectory,

    # Scans the build should produce, as <source>/<name>; scans without results are reported as missing.
    [string[]]$ExpectedScans = @(),

    [string]$LinuxImage,

    [string]$WindowsImage,

    [ValidateRange(1, 50)]
    [int]$MaxTeamsPackages = 10,

    [ValidateRange(10, 1000)]
    [int]$MaxMarkdownRows = 100
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$SeverityRank = @{ critical = 4; high = 3; medium = 2; low = 1; unknown = 0 }
$Severities = @('critical', 'high', 'medium', 'low', 'unknown')
$SeverityLabels = @{
    critical = "$([char]::ConvertFromUtf32(0x1F534)) Critical"
    high = "$([char]::ConvertFromUtf32(0x1F7E0)) High"
    medium = "$([char]::ConvertFromUtf32(0x1F7E1)) Medium"
    low = "$([char]::ConvertFromUtf32(0x1F535)) Low"
    unknown = "$([char]::ConvertFromUtf32(0x26AA)) Unknown"
}
$StatusLabels = @{
    succeeded = "$([char]0x2705) Scanned"
    failed = "$([char]0x274C) Failed"
    missing = "$([char]0x26A0)$([char]0xFE0F) Missing"
}
$ScannerNames = @{ trivy = 'Trivy'; comet = 'CoMET' }
$Arrow = [char]0x2192
$Dot = [char]0x00B7
$findings = [System.Collections.Generic.List[object]]::new()
$scans = [System.Collections.Generic.List[object]]::new()

function Write-ReportWarning {
    # Keep warnings generic: pipeline issues can surface in GitHub checks, which are public.
    param([string]$Message)

    Write-Host "##vso[task.logissue type=warning]CVE report: $Message"
}

function Get-Field {
    param($Object, [string]$Name)

    if ($Object -is [System.Collections.IDictionary] -and $Object.Contains($Name)) {
        return $Object[$Name]
    }
    return $null
}

function ConvertTo-Text {
    # Returns the trimmed text of a value, or $null when it's empty.
    param($Value)

    if ($null -eq $Value) {
        return $null
    }
    if ($Value -is [datetime]) {
        return $Value.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ', [cultureinfo]::InvariantCulture)
    }
    $text = "$Value".Trim()
    if ($text) {
        return $text
    }
    return $null
}

function Read-JsonFile {
    param([string]$Path)

    # Hashtables tolerate keys that differ only in case, which image metadata can contain.
    return Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json -AsHashtable
}

function ConvertTo-Score {
    param($Value)

    $score = 0.0
    if ($null -ne $Value -and [double]::TryParse("$Value", [System.Globalization.NumberStyles]::Float,
            [System.Globalization.CultureInfo]::InvariantCulture, [ref]$score) -and $score -ge 0 -and $score -le 10) {
        return [math]::Round($score, 1)
    }
    return $null
}

function Get-ScoreSeverity {
    param([double]$Score)

    if ($Score -ge 9) { return 'critical' }
    if ($Score -ge 7) { return 'high' }
    if ($Score -ge 4) { return 'medium' }
    return 'low'
}

function ConvertTo-Severity {
    param($Value)

    $text = "$Value".Trim().ToLowerInvariant()
    if ($SeverityRank.ContainsKey($text)) {
        return $text
    }
    return 'unknown'
}

function ConvertFrom-QualysCell {
    # Qualys tables encode a space in a cell as "_" and an underscore as "__".
    param([string]$Cell)

    return ($Cell -replace '__', "`0") -replace '_', ' ' -replace "`0", '_'
}

function ConvertTo-ImagePath {
    param([string]$Path, [string]$OS)

    if ([string]::IsNullOrWhiteSpace($Path)) {
        return $null
    }
    $Path = $Path.Trim() -replace '^Files/', 'C:\'
    if ($Path -like 'C:\*') {
        return $Path.Replace('/', '\')
    }
    if ($OS -eq 'linux' -and -not $Path.StartsWith('/')) {
        return "/$Path"
    }
    return $Path
}

function Get-Ecosystem {
    # Maps Trivy result types and CoMET languages to one set of names.
    param([string]$Name)

    switch -Regex ($Name.Trim().ToLowerInvariant()) {
        '^$' { return 'unknown' }
        '^os(-pkgs)?$' { return 'os' }
        '^(go|gobinary|gomod)$' { return 'go' }
        '^(ruby|gemspec|bundler)$' { return 'ruby' }
        '^(java|jar|pom|gradle|sbt)$' { return 'java' }
        '^(python|python-pkg|pip|pipenv|poetry|uv)$' { return 'python' }
        '^(node\.js|node-pkg|npm|yarn|pnpm|bun)$' { return 'node' }
        '^(\.net|dotnet-core|dotnet-deps|nuget|packages-props)$' { return 'dotnet' }
        '^(rust|rust-binary|cargo)$' { return 'rust' }
        '^(php|composer|composer-vendor)$' { return 'php' }
        default { return $_ }
    }
}

function Split-FixedVersion {
    param([string]$Value)

    $Value -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ }
}

function Split-Version {
    param([string]$Version)

    $text = "$Version".Trim() -replace '^[vV](?=\d)', ''
    if ($text -notmatch '\d') {
        return $null
    }
    return , @($text -split '[.\-+_~:]' | Where-Object { $_ -ne '' })
}

function Compare-Version {
    # Compares versions part by part, numbers numerically. Returns -1, 0 or 1, or $null when a
    # version has no digits to compare.
    param([string]$Left, [string]$Right)

    $a = Split-Version $Left
    $b = Split-Version $Right
    if ($null -eq $a -or $null -eq $b) {
        return $null
    }
    for ($i = 0; $i -lt [math]::Max($a.Count, $b.Count); $i++) {
        if ($i -ge $a.Count) { return -1 }
        if ($i -ge $b.Count) { return 1 }
        if ($a[$i] -match '^\d+$' -and $b[$i] -match '^\d+$') {
            $result = [System.Numerics.BigInteger]::Parse($a[$i]).CompareTo([System.Numerics.BigInteger]::Parse($b[$i]))
        } else {
            $result = [string]::Compare($a[$i], $b[$i], [System.StringComparison]::OrdinalIgnoreCase)
        }
        if ($result -ne 0) {
            return [math]::Sign($result)
        }
    }
    return 0
}

function Get-SortedVersions {
    # Returns the unique versions in ascending order; versions that can't be compared keep their order.
    param([string[]]$Versions)

    $sorted = [System.Collections.Generic.List[string]]::new()
    foreach ($version in $Versions) {
        if (-not $version -or $sorted.Contains($version)) {
            continue
        }
        $index = $sorted.Count
        for ($i = 0; $i -lt $sorted.Count; $i++) {
            if ((Compare-Version $version $sorted[$i]) -eq -1) {
                $index = $i
                break
            }
        }
        $sorted.Insert($index, $version)
    }
    $sorted
}

function Get-TargetVersion {
    # Returns the lowest version above the installed one that fixes every finding, or $null when it
    # can't be determined. Each finding can list fixed versions for several release lines.
    param([string]$Installed, [System.Collections.Generic.List[string[]]]$FixedVersionSets)

    $target = $null
    foreach ($set in $FixedVersionSets) {
        $lowest = $null
        foreach ($version in $set) {
            if ((Compare-Version $version $Installed) -ne 1) {
                continue
            }
            if ($null -eq $lowest -or (Compare-Version $version $lowest) -eq -1) {
                $lowest = $version
            }
        }
        if ($null -eq $lowest) {
            return $null
        }
        if ($null -eq $target -or (Compare-Version $lowest $target) -eq 1) {
            $target = $lowest
        }
    }
    return $target
}

function Get-PlatformLabel {
    param($Item)

    $platform = if ($Item.platform) { $Item.platform } else { 'unknown platform' }
    if ($Item.variant) {
        return "$platform ($($Item.variant))"
    }
    return $platform
}

function New-Scan {
    param([string]$Source, [string]$Name)

    $platform = $null
    $variant = $null
    if ($Name -match '-linux-([a-z0-9]+)$') {
        $platform = "linux/$($Matches[1])"
    } elseif ($Name -match '-windows-([a-z0-9]+)$') {
        $platform = 'windows/amd64'
        $variant = $Matches[1]
    }
    return [ordered]@{
        id = "$Source/$Name"
        source = $Source
        name = $Name
        image = $null
        platform = $platform
        variant = $variant
        status = 'missing'
        message = $null
        counts = $null
        findingCount = $null
        informationalDetectionCount = $null
    }
}

function New-Finding {
    param($Scan, $Id, $Qid, $Cves, $Aliases, $Title, $Severity, $Score, $Package, $Ecosystem,
        $InstalledVersion, $FixedVersion, $Url, $DueDate)

    return [ordered]@{
        source = $Scan.source
        scan = $Scan.id
        image = $Scan.image
        platform = $Scan.platform
        variant = $Scan.variant
        id = $Id
        qid = $Qid
        cves = @($Cves | Where-Object { $_ })
        aliases = @($Aliases | Where-Object { $_ })
        title = $Title
        severity = $Severity
        score = $Score
        package = $Package
        ecosystem = $Ecosystem
        installedVersion = $InstalledVersion
        fixedVersion = $FixedVersion
        paths = [System.Collections.Generic.SortedSet[string]]::new([System.StringComparer]::Ordinal)
        url = $Url
        dueDate = $DueDate
    }
}

function Get-CometPackageRows {
    # Qualys's result table (resultRawString) lists every affected package; CoMET's packages list is
    # copied from it, and is empty for OS findings.
    param($Vulnerability, [string]$OS)

    $rows = [System.Collections.Generic.List[object]]::new()
    $lines = @("$(Get-Field $Vulnerability 'resultRawString')" -split "`r?`n" | ForEach-Object { $_.Trim() } |
        Where-Object { $_ -and $_ -notlike '#table*' })
    if ($lines.Count -gt 1 -and $lines[0] -like 'Package Installed_Version Required_Version*') {
        $columns = @($lines[0] -split ' ').Count
        foreach ($line in $lines[1..($lines.Count - 1)]) {
            $cells = @($line -split ' ' | ForEach-Object { ConvertFrom-QualysCell $_ })
            if ($cells.Count -lt 4) {
                continue
            }
            $rows.Add([pscustomobject]@{
                    Package = ConvertTo-Text $cells[0]
                    Installed = ConvertTo-Text $cells[1]
                    Fixed = ConvertTo-Text $cells[2]
                    Ecosystem = Get-Ecosystem $(if ($columns -ge 5) { $cells[3] } else { 'os' })
                    Path = ConvertTo-ImagePath -Path $cells[-1] -OS $OS
                })
        }
    }
    if ($rows.Count -eq 0) {
        foreach ($package in @(Get-Field $Vulnerability 'packages')) {
            if ($package -isnot [System.Collections.IDictionary]) {
                continue
            }
            # CoMET copies these cells without decoding them; undo the escaped underscores only.
            $rows.Add([pscustomobject]@{
                    Package = ConvertTo-Text ("$(Get-Field $package 'packageName')" -replace '__', '_')
                    Installed = ConvertTo-Text (Get-Field $package 'packageInstalledVersion')
                    Fixed = ConvertTo-Text (Get-Field $package 'packageRequiredVersion')
                    Ecosystem = Get-Ecosystem "$(Get-Field $package 'packageLanguage')"
                    Path = ConvertTo-ImagePath -Path ("$(Get-Field $package 'packageInstallPath')" -replace '__', '_') -OS $OS
                })
        }
    }
    $rows
}

function Read-CometScan {
    param([System.IO.DirectoryInfo]$Directory)

    $scan = New-Scan -Source 'comet' -Name $Directory.Name.Substring('comet-'.Length)
    $metadata = $null
    $metadataPath = Join-Path $Directory.FullName 'scan-metadata.json'
    if (Test-Path -LiteralPath $metadataPath -PathType Leaf) {
        try {
            $metadata = Read-JsonFile -Path $metadataPath
        } catch {
            Write-Host "Could not read ${metadataPath}: $($_.Exception.Message)"
        }
    }
    $image = ConvertTo-Text (Get-Field $metadata 'image')
    if ($image) {
        $scan.image = $image
    }
    $platform = ConvertTo-Text (Get-Field $metadata 'platform')
    if ($platform) {
        $scan.platform = $platform
    }
    $informational = Get-Field $metadata 'informationalDetectionCount'
    if ($informational -is [int] -or $informational -is [long]) {
        $scan.informationalDetectionCount = [int]$informational
    }

    $exitCode = ConvertTo-Text (Get-Field $metadata 'scanExitCode')
    $exitText = if ($exitCode) { " (scanner exit code $exitCode)" } else { '' }
    $resultPath = Join-Path $Directory.FullName 'result.json'
    if (-not (Test-Path -LiteralPath $resultPath -PathType Leaf)) {
        $scan.status = 'failed'
        $scan.message = "CoMET produced no result.json$exitText."
        return $scan
    }
    try {
        $report = Read-JsonFile -Path $resultPath
    } catch {
        Write-Host "Could not read ${resultPath}: $($_.Exception.Message)"
        $scan.status = 'failed'
        $scan.message = "CoMET's result.json could not be read$exitText."
        return $scan
    }
    if ($report -isnot [System.Collections.IDictionary] -or -not $report.Contains('vulnerabilities')) {
        $scan.status = 'failed'
        $scan.message = "CoMET's result.json has no vulnerabilities list$exitText."
        return $scan
    }

    $os = if ($scan.platform) { ($scan.platform -split '/')[0] } else { $null }
    $byKey = [ordered]@{}
    foreach ($vulnerability in @($report['vulnerabilities'])) {
        if ($vulnerability -isnot [System.Collections.IDictionary]) {
            continue
        }
        $qid = ConvertTo-Text (Get-Field $vulnerability 'id')
        $id = if ($qid) { "QID-$qid" } else { 'QID-unknown' }
        $score = ConvertTo-Score (Get-Field $vulnerability 'severity')
        $severity = if ($null -ne $score) { Get-ScoreSeverity $score } else { ConvertTo-Severity (Get-Field $vulnerability 'risk') }
        $cveLinks = Get-Field $vulnerability 'cves'
        $cves = @()
        $url = $null
        if ($cveLinks -is [System.Collections.IDictionary]) {
            $cves = @($cveLinks.Keys | ForEach-Object { "$_".Trim() } | Where-Object { $_ } | Sort-Object -Unique)
            if ($cves.Count -gt 0) {
                $url = ConvertTo-Text (Get-Field $cveLinks $cves[0])
            }
        }
        $title = ConvertTo-Text (Get-Field $vulnerability 'name')
        $dueDate = ConvertTo-Text (Get-Field $vulnerability 'dueDate')
        $rows = @(Get-CometPackageRows -Vulnerability $vulnerability -OS $os)
        if ($rows.Count -eq 0) {
            $rows = @([pscustomobject]@{ Package = $null; Installed = $null; Fixed = $null; Ecosystem = 'unknown'; Path = $null })
        }
        foreach ($row in $rows) {
            $key = '{0}|{1}|{2}|{3}' -f $id, $row.Ecosystem, "$($row.Package)".ToLowerInvariant(), $row.Installed
            if (-not $byKey.Contains($key)) {
                $byKey[$key] = New-Finding -Scan $scan -Id $id -Qid $qid -Cves $cves -Title $title -Severity $severity `
                    -Score $score -Package $row.Package -Ecosystem $row.Ecosystem -InstalledVersion $row.Installed `
                    -FixedVersion $row.Fixed -Url $url -DueDate $dueDate
            } elseif ($row.Fixed -and $row.Fixed -ne $byKey[$key].fixedVersion) {
                # Each row (path) requires its version, so the finding needs the highest one.
                $current = $byKey[$key].fixedVersion
                $comparison = Compare-Version $row.Fixed $current
                if ($comparison -eq 1) {
                    $byKey[$key].fixedVersion = $row.Fixed
                } elseif ($null -eq $comparison) {
                    $byKey[$key].fixedVersion = (@(Split-FixedVersion $current) + @(Split-FixedVersion $row.Fixed) |
                            Select-Object -Unique) -join ', '
                }
            }
            if ($row.Path) {
                [void]$byKey[$key].paths.Add($row.Path)
            }
        }
    }
    foreach ($finding in $byKey.Values) {
        $script:findings.Add($finding)
    }
    $scan.status = 'succeeded'
    return $scan
}

function Get-TrivyScore {
    param($Vulnerability)

    $cvss = Get-Field $Vulnerability 'CVSS'
    if ($cvss -isnot [System.Collections.IDictionary]) {
        return $null
    }
    $sources = [System.Collections.Generic.List[string]]::new()
    foreach ($source in @((Get-Field $Vulnerability 'SeveritySource'), 'nvd') + @($cvss.Keys)) {
        if ($source -and -not $sources.Contains("$source")) {
            $sources.Add("$source")
        }
    }
    foreach ($source in $sources) {
        $entry = Get-Field $cvss $source
        foreach ($field in 'V3Score', 'V40Score', 'V2Score') {
            $score = ConvertTo-Score (Get-Field $entry $field)
            if ($score) {
                return $score
            }
        }
    }
    return $null
}

function Read-TrivyScan {
    param([System.IO.FileInfo]$File)

    $scan = New-Scan -Source 'trivy' -Name ($File.BaseName -replace '^trivy-', '')
    try {
        $report = Read-JsonFile -Path $File.FullName
    } catch {
        Write-Host "Could not read $($File.FullName): $($_.Exception.Message)"
        $scan.status = 'failed'
        $scan.message = "Trivy's JSON report could not be read."
        return $scan
    }
    if ($report -isnot [System.Collections.IDictionary] -or "$(Get-Field $report 'SchemaVersion')" -ne '2') {
        $scan.status = 'failed'
        $scan.message = "Trivy's JSON report has an unsupported schema."
        return $scan
    }
    $scan.image = ConvertTo-Text (Get-Field $report 'ArtifactName')
    $config = Get-Field (Get-Field $report 'Metadata') 'ImageConfig'
    $os = ConvertTo-Text (Get-Field $config 'os')
    $architecture = ConvertTo-Text (Get-Field $config 'architecture')
    if ($os -and $architecture) {
        $scan.platform = "$os/$architecture"
    }

    $byKey = [ordered]@{}
    foreach ($result in @(Get-Field $report 'Results')) {
        if ($result -isnot [System.Collections.IDictionary]) {
            continue
        }
        $class = ConvertTo-Text (Get-Field $result 'Class')
        $ecosystem = Get-Ecosystem $(if ($class -eq 'os-pkgs') { 'os' } else { "$(Get-Field $result 'Type')" })
        $target = ConvertTo-Text (Get-Field $result 'Target')
        foreach ($vulnerability in @(Get-Field $result 'Vulnerabilities')) {
            if ($vulnerability -isnot [System.Collections.IDictionary]) {
                continue
            }
            $id = ConvertTo-Text (Get-Field $vulnerability 'VulnerabilityID')
            if (-not $id) {
                continue
            }
            $package = ConvertTo-Text (Get-Field $vulnerability 'PkgName')
            $installed = ConvertTo-Text (Get-Field $vulnerability 'InstalledVersion')
            $key = '{0}|{1}|{2}|{3}' -f $id, $ecosystem, "$package".ToLowerInvariant(), $installed
            if (-not $byKey.Contains($key)) {
                $byKey[$key] = New-Finding -Scan $scan -Id $id -Qid $null `
                    -Cves $(if ($id -match '^CVE-\d+-\d+$') { $id }) -Aliases @(Get-Field $vulnerability 'VendorIDs') `
                    -Title (ConvertTo-Text (Get-Field $vulnerability 'Title')) `
                    -Severity (ConvertTo-Severity (Get-Field $vulnerability 'Severity')) `
                    -Score (Get-TrivyScore -Vulnerability $vulnerability) -Package $package -Ecosystem $ecosystem `
                    -InstalledVersion $installed -FixedVersion (ConvertTo-Text (Get-Field $vulnerability 'FixedVersion')) `
                    -Url (ConvertTo-Text (Get-Field $vulnerability 'PrimaryURL')) -DueDate $null
            }
            # Language packages carry their file's path; a binary's packages have the binary as target.
            $path = ConvertTo-Text (Get-Field $vulnerability 'PkgPath')
            if (-not $path -and $class -ne 'os-pkgs' -and "$target" -like '*/*') {
                $path = $target
            }
            $path = ConvertTo-ImagePath -Path $path -OS $os
            if ($path) {
                [void]$byKey[$key].paths.Add($path)
            }
        }
    }
    foreach ($finding in $byKey.Values) {
        $script:findings.Add($finding)
    }
    $scan.status = 'succeeded'
    return $scan
}

function Get-SeverityCounts {
    # Counts each key once, at its highest severity.
    param([hashtable]$SeverityByKey)

    $counts = [ordered]@{}
    foreach ($severity in $Severities) {
        $counts[$severity] = @($SeverityByKey.Values | Where-Object { $_ -eq $severity }).Count
    }
    return $counts
}

function Set-MaxSeverity {
    param([hashtable]$SeverityByKey, [string]$Key, [string]$Severity)

    $current = $SeverityByKey[$Key]
    if ($null -eq $current -or $SeverityRank[$Severity] -gt $SeverityRank[$current]) {
        $SeverityByKey[$Key] = $Severity
    }
}

function Get-BuildInfo {
    $collection = ConvertTo-Text $env:SYSTEM_COLLECTIONURI
    $project = ConvertTo-Text $env:SYSTEM_TEAMPROJECT
    $buildId = ConvertTo-Text $env:BUILD_BUILDID
    $url = $null
    $summaryUrl = $null
    if ($collection -and $project -and $buildId) {
        $url = '{0}/{1}/_build/results?buildId={2}' -f $collection.TrimEnd('/'), [uri]::EscapeDataString($project), $buildId
        $summaryUrl = "$url&view=ms.vss-build-web.run-extensions-tab"
    }
    $branch = ConvertTo-Text $env:BUILD_SOURCEBRANCH
    return [ordered]@{
        definitionName = ConvertTo-Text $env:BUILD_DEFINITIONNAME
        buildId = if ($buildId -match '^\d+$') { [long]$buildId } else { $buildId }
        buildNumber = ConvertTo-Text $env:BUILD_BUILDNUMBER
        url = $url
        summaryUrl = $summaryUrl
        reason = ConvertTo-Text $env:BUILD_REASON
        sourceBranch = $branch
        sourceBranchName = if ($branch) { $branch -replace '^refs/heads/', '' } else { $null }
        sourceVersion = ConvertTo-Text $env:BUILD_SOURCEVERSION
        repository = ConvertTo-Text $env:BUILD_REPOSITORY_NAME
    }
}

function Get-ImageReference {
    # The pipeline passes <repository>:<tag>; an empty tag means the build didn't produce it.
    param([string]$Image)

    $text = ConvertTo-Text $Image
    if (-not $text -or $text.EndsWith(':')) {
        return $null
    }
    return $text
}

function Format-Counts {
    param($Counts)

    if ($null -eq $Counts) {
        return 'no results'
    }
    $parts = foreach ($severity in $Severities) {
        if ($severity -ne 'unknown' -or $Counts[$severity] -gt 0) {
            "$($Counts[$severity]) $severity"
        }
    }
    return $parts -join " $Dot "
}

function Format-Cell {
    # Escapes text for a Markdown table cell.
    param($Value)

    $text = ("$Value" -replace '\s+', ' ').Trim()
    foreach ($character in '\', '`', '*', '_', '[', ']', '|') {
        $text = $text.Replace($character, "\$character")
    }
    return $text.Replace('<', '&lt;').Replace('>', '&gt;')
}

function Join-Limited {
    param([object[]]$Values, [int]$Limit)

    $items = @($Values | Where-Object { $_ })
    if ($items.Count -le $Limit) {
        return $items -join ', '
    }
    return (($items | Select-Object -First $Limit) -join ', ') + ", +$($items.Count - $Limit) more"
}

function Format-ImageName {
    param([string]$Image)

    if (-not $Image) {
        return ''
    }
    $name = $Image.Substring($Image.LastIndexOf('/') + 1)
    if ($name -match '^(.+@sha256:[0-9a-f]{12})[0-9a-f]+$') {
        return "$($Matches[1])..."
    }
    return $name
}

function Format-UpdateTarget {
    param($Package)

    if ($Package.targetVersion) {
        return $Package.targetVersion
    }
    if (@($Package.fixedVersions).Count -gt 0) {
        return "fixed in $(@($Package.fixedVersions) -join ', ')"
    }
    return 'no fixed version'
}

function Get-PackageVulnerabilities {
    param($Package)

    if (@($Package.cves).Count -gt 0) {
        return @($Package.cves)
    }
    return @($Package.ids)
}

function Get-VulnerabilityKey {
    # Sorts a CoMET finding next to Trivy's findings for the same CVE.
    param($Item)

    $cves = @($Item.cves)
    if ($cves.Count -gt 0) {
        return $cves[0]
    }
    return $Item.id
}

function Get-FindingRows {
    # Merges a finding's platforms into one row per scanner, vulnerability and package version.
    param([object[]]$Items)

    $rows = [ordered]@{}
    foreach ($finding in $Items) {
        $key = '{0}|{1}|{2}|{3}|{4}' -f $finding.source, $finding.id, $finding.ecosystem,
            "$($finding.package)".ToLowerInvariant(), $finding.installedVersion
        if (-not $rows.Contains($key)) {
            $rows[$key] = [ordered]@{
                source = $finding.source
                id = $finding.id
                qid = $finding.qid
                cves = $finding.cves
                severity = $finding.severity
                score = $finding.score
                package = $finding.package
                ecosystem = $finding.ecosystem
                installedVersion = $finding.installedVersion
                fixedVersions = [System.Collections.Generic.List[string]]::new()
                platforms = [System.Collections.Generic.SortedSet[string]]::new([System.StringComparer]::Ordinal)
            }
        }
        $row = $rows[$key]
        if ($SeverityRank[$finding.severity] -gt $SeverityRank[$row.severity]) {
            $row.severity = $finding.severity
        }
        if ($null -ne $finding.score -and ($null -eq $row.score -or $finding.score -gt $row.score)) {
            $row.score = $finding.score
        }
        foreach ($version in @(Split-FixedVersion $finding.fixedVersion)) {
            if (-not $row.fixedVersions.Contains($version)) {
                $row.fixedVersions.Add($version)
            }
        }
        [void]$row.platforms.Add((Get-PlatformLabel $finding))
    }
    $rows.Values | Sort-Object -Property @{ Expression = { $SeverityRank[$_.severity] }; Descending = $true },
        @{ Expression = { Get-VulnerabilityKey $_ } }, @{ Expression = { "$($_.package)" } },
        @{ Expression = { "$($_.installedVersion)" } }, @{ Expression = { $_.source } }
}

function Add-FindingTable {
    param([System.Collections.Generic.List[string]]$Lines, [object[]]$Rows, [int]$MaxRows)

    $Lines.Add('| Severity | Score | ID | Package | Installed | Fixed | Platforms | Scanner |')
    $Lines.Add('| --- | ---: | --- | --- | --- | --- | --- | --- |')
    foreach ($row in $Rows | Select-Object -First $MaxRows) {
        $id = $row.id
        if ($row.qid -and @($row.cves).Count -gt 0) {
            $id = "$id ($(Join-Limited -Values $row.cves -Limit 3))"
        }
        $Lines.Add(('| {0} | {1} | {2} | {3} | {4} | {5} | {6} | {7} |' -f $SeverityLabels[$row.severity],
                $(if ($null -ne $row.score) { $row.score.ToString('0.0', [cultureinfo]::InvariantCulture) } else { '' }),
                (Format-Cell $id), (Format-Cell $row.package), (Format-Cell $row.installedVersion),
                (Format-Cell (@(Get-SortedVersions @($row.fixedVersions)) -join ', ')),
                (Format-Cell (@($row.platforms) -join ', ')), $ScannerNames[$row.source]))
    }
    if ($Rows.Count -gt $MaxRows) {
        $Lines.Add('')
        $Lines.Add("$($Rows.Count - $MaxRows) more are in cve-report.json.")
    }
}

function New-MarkdownReport {
    param($Report, [int]$MaxRows)

    $lines = [System.Collections.Generic.List[string]]::new()
    $build = $Report.build
    $lines.Add('# ama-logs CVE report')
    $lines.Add('')
    $parts = [System.Collections.Generic.List[string]]::new()
    if ($build.buildNumber) {
        $buildText = Format-Cell $build.buildNumber
        $parts.Add($(if ($build.url) { "Build [$buildText]($($build.url))" } else { "Build $buildText" }))
    }
    if ($build.sourceBranchName) {
        $parts.Add("branch **$(Format-Cell $build.sourceBranchName)**")
    }
    if ($build.sourceVersion) {
        $parts.Add("commit $(Format-Cell $build.sourceVersion.Substring(0, [math]::Min(8, $build.sourceVersion.Length)))")
    }
    $parts.Add("generated $(([datetime]$Report.generatedAt).ToUniversalTime().ToString('yyyy-MM-dd HH:mm', [cultureinfo]::InvariantCulture)) UTC")
    $lines.Add(($parts -join " $Dot ") + '.')
    $lines.Add('')
    $lines.Add("**Distinct vulnerabilities across all scans:** $(Format-Counts $Report.summary).")
    $incomplete = @($Report.scans | Where-Object { $_.status -ne 'succeeded' })
    if ($incomplete.Count -gt 0) {
        $lines.Add('')
        $names = $incomplete | ForEach-Object { "$($ScannerNames[$_.source]) $(Get-PlatformLabel $_)" }
        $lines.Add("> $($StatusLabels['missing']) **This report is incomplete.** No results for: $(Format-Cell ($names -join ', ')).")
    }

    $lines.Add('')
    $lines.Add('## Scans')
    $lines.Add('')
    $lines.Add('| Scanner | Platform | Image | Status | Critical | High | Medium | Low | Informational |')
    $lines.Add('| --- | --- | --- | --- | ---: | ---: | ---: | ---: | ---: |')
    foreach ($scan in $Report.scans) {
        $status = $StatusLabels[$scan.status]
        if ($scan.message) {
            $status = "${status}: $(Format-Cell $scan.message)"
        }
        $counts = foreach ($severity in 'critical', 'high', 'medium', 'low') {
            if ($null -ne $scan.counts) { $scan.counts[$severity] } else { '' }
        }
        if ($null -ne $scan.counts -and $scan.counts['unknown'] -gt 0) {
            $counts[3] = "$($counts[3]) (+$($scan.counts['unknown']) unknown)"
        }
        $lines.Add(('| {0} | {1} | {2} | {3} | {4} | {5} | {6} | {7} | {8} |' -f $ScannerNames[$scan.source],
                (Format-Cell (Get-PlatformLabel $scan)), (Format-Cell (Format-ImageName $scan.image)), $status,
                $counts[0], $counts[1], $counts[2], $counts[3], $scan.informationalDetectionCount))
    }

    $urgentPackages = @($Report.packages | Where-Object { $SeverityRank[$_.severity] -ge $SeverityRank['high'] })
    $lines.Add('')
    $lines.Add('## Critical and high: packages to update')
    $lines.Add('')
    if ($urgentPackages.Count -eq 0) {
        $lines.Add('No critical or high vulnerabilities found.')
    } else {
        $lines.Add('| Severity | Package | Ecosystem | Installed | Update to | Vulnerabilities | Platforms | Scanners | Paths |')
        $lines.Add('| --- | --- | --- | --- | --- | --- | --- | --- | --- |')
        foreach ($package in $urgentPackages | Select-Object -First $MaxRows) {
            $lines.Add(('| {0} | {1} | {2} | {3} | {4} | {5} | {6} | {7} | {8} |' -f $SeverityLabels[$package.severity],
                    (Format-Cell $package.package), (Format-Cell $package.ecosystem), (Format-Cell $package.installedVersion),
                    (Format-Cell (Format-UpdateTarget $package)),
                    (Format-Cell (Join-Limited -Values (Get-PackageVulnerabilities $package) -Limit 6)),
                    (Format-Cell (@($package.platforms) -join ', ')),
                    (@($package.sources | ForEach-Object { $ScannerNames[$_] }) -join ', '),
                    (Format-Cell (Join-Limited -Values $package.paths -Limit 4))))
        }
        if ($urgentPackages.Count -gt $MaxRows) {
            $lines.Add('')
            $lines.Add("$($urgentPackages.Count - $MaxRows) more are in cve-report.json.")
        }
    }

    $rows = @(Get-FindingRows -Items $Report.findings)
    $urgentRows = @($rows | Where-Object { $SeverityRank[$_.severity] -ge $SeverityRank['high'] })
    $otherRows = @($rows | Where-Object { $SeverityRank[$_.severity] -lt $SeverityRank['high'] })
    if ($urgentRows.Count -gt 0) {
        $lines.Add('')
        $lines.Add('## Critical and high findings')
        $lines.Add('')
        Add-FindingTable -Lines $lines -Rows $urgentRows -MaxRows $MaxRows
    }
    if ($otherRows.Count -gt 0) {
        $lines.Add('')
        $lines.Add('## Other findings')
        $lines.Add('')
        Add-FindingTable -Lines $lines -Rows $otherRows -MaxRows $MaxRows
    }

    $lines.Add('')
    $lines.Add('## Notes')
    $lines.Add('')
    $lines.Add('- Trivy scans one platform of the multi-arch Linux image, the build agent''s, and lists only vulnerabilities that have a fixed version, at medium severity or above.')
    $lines.Add('- CoMET scans each Linux platform and each Windows image. Its report lists only what TVM treats as actionable in S360; for example, it doesn''t include language-package (SCA) findings for Windows images or Ruby yet. Other Qualys detections are counted as informational only and listed in the CoMET job logs.')
    $lines.Add('- Trivy findings keep Trivy''s severity; CoMET findings are banded by CVSS score (critical from 9, high from 7, medium from 4). The summary counts each vulnerability once, at its highest severity.')
    $lines.Add('- The `cve-report` artifact has every finding in cve-report.json.')
    return ($lines -join "`n") + "`n"
}

function Format-PackageLine {
    param($Package)

    $vulnerabilities = @(Get-PackageVulnerabilities $Package)
    $noun = if (@($Package.cves).Count -gt 0) { 'CVE' } else { 'finding' }
    $count = "$($vulnerabilities.Count) $noun$(if ($vulnerabilities.Count -ne 1) { 's' })"
    $scanners = @($Package.sources | ForEach-Object { $ScannerNames[$_] }) -join ', '
    return '{0} {1} {2} {3} {4} {5} {6} {7} {6} {8} {6} {9}' -f "**$($SeverityLabels[$Package.severity])**",
        $Dot, $Package.package, $Package.installedVersion, $Arrow, (Format-UpdateTarget $Package), $Dot, $count,
        (@($Package.platforms) -join ', '), $scanners
}

function New-TeamsCard {
    param($Report, [int]$MaxPackages)

    $build = $Report.build
    $body = [System.Collections.Generic.List[object]]::new()
    $body.Add([ordered]@{ type = 'TextBlock'; text = 'ama-logs CVE report'; size = 'Large'; weight = 'Bolder'; wrap = $true })
    $subtitle = @($build.sourceBranchName, $build.buildNumber | Where-Object { $_ })
    if ($subtitle.Count -gt 0) {
        $body.Add([ordered]@{ type = 'TextBlock'; text = $subtitle -join " $Dot "; isSubtle = $true; spacing = 'None'; wrap = $true })
    }
    $facts = [System.Collections.Generic.List[object]]::new()
    $facts.Add([ordered]@{ title = 'All scans'; value = "$(Format-Counts $Report.summary) (distinct vulnerabilities)" })
    foreach ($scan in $Report.scans) {
        $value = if ($scan.status -eq 'succeeded') { Format-Counts $scan.counts } else { "$($StatusLabels[$scan.status]): $($scan.message)" }
        if ($scan.informationalDetectionCount -gt 0) {
            $value += " (+$($scan.informationalDetectionCount) informational)"
        }
        $facts.Add([ordered]@{ title = "$($ScannerNames[$scan.source]) $(Get-PlatformLabel $scan)"; value = $value })
    }
    $body.Add([ordered]@{ type = 'FactSet'; facts = $facts; spacing = 'Medium' })
    if (@($Report.scans | Where-Object { $_.status -ne 'succeeded' }).Count -gt 0) {
        $body.Add([ordered]@{ type = 'TextBlock'; text = 'Some scans have no results, so this report is incomplete.'; color = 'Attention'; wrap = $true })
    }
    $urgent = @($Report.packages | Where-Object { $SeverityRank[$_.severity] -ge $SeverityRank['high'] })
    if ($urgent.Count -eq 0) {
        $body.Add([ordered]@{ type = 'TextBlock'; text = 'No critical or high vulnerabilities found.'; color = 'Good'; weight = 'Bolder'; spacing = 'Medium'; wrap = $true })
    } else {
        $body.Add([ordered]@{ type = 'TextBlock'; text = 'Critical and high: packages to update'; weight = 'Bolder'; spacing = 'Medium'; wrap = $true })
        foreach ($package in $urgent | Select-Object -First $MaxPackages) {
            $body.Add([ordered]@{ type = 'TextBlock'; text = (Format-PackageLine $package); spacing = 'Small'; wrap = $true })
        }
        if ($urgent.Count -gt $MaxPackages) {
            $body.Add([ordered]@{ type = 'TextBlock'; text = "$($urgent.Count - $MaxPackages) more packages are in the report."; isSubtle = $true; spacing = 'Small'; wrap = $true })
        }
    }
    $actions = [System.Collections.Generic.List[object]]::new()
    if ($build.summaryUrl) {
        $actions.Add([ordered]@{ type = 'Action.OpenUrl'; title = 'Open report'; url = $build.summaryUrl })
    }
    if ($build.url) {
        $actions.Add([ordered]@{ type = 'Action.OpenUrl'; title = 'Open run'; url = $build.url })
    }
    return [ordered]@{
        type = 'AdaptiveCard'
        '$schema' = 'http://adaptivecards.io/schemas/adaptive-card.json'
        version = '1.4'
        msteams = [ordered]@{ width = 'Full' }
        body = $body
        actions = $actions
    }
}

function Write-TextFile {
    param([string]$Path, [string]$Text)

    [System.IO.File]::WriteAllText($Path, $Text.Replace("`r`n", "`n"), [System.Text.UTF8Encoding]::new($false))
}

try {
    New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
    $OutputDirectory = (Resolve-Path -LiteralPath $OutputDirectory).Path

    if (Test-Path -LiteralPath $ScanResultsDirectory -PathType Container) {
        $inputs = @(Get-ChildItem -LiteralPath $ScanResultsDirectory -Directory -Filter 'comet-*' | Sort-Object Name) +
            @(Get-ChildItem -LiteralPath $ScanResultsDirectory -Recurse -File -Filter '*.json' |
                Where-Object { $_.Directory.Name -eq 'trivy' } | Sort-Object FullName)
        foreach ($item in $inputs) {
            try {
                $scan = if ($item -is [System.IO.DirectoryInfo]) { Read-CometScan -Directory $item } else { Read-TrivyScan -File $item }
            } catch {
                Write-Host "Could not read the scan results in $($item.FullName): $($_.Exception.Message)"
                $source = if ($item -is [System.IO.DirectoryInfo]) { 'comet' } else { 'trivy' }
                $scan = New-Scan -Source $source -Name ($item.BaseName -replace '^(comet|trivy)-', '')
                $scan.status = 'failed'
                $scan.message = 'The scan results could not be read.'
            }
            $scans.Add($scan)
        }
    } else {
        Write-Host "Scan results directory $ScanResultsDirectory doesn't exist."
    }
    foreach ($expected in $ExpectedScans) {
        $source, $name = "$expected".Trim().Split('/', 2)
        if (-not $name -or @($scans | Where-Object { $_.id -eq "$source/$name" }).Count -gt 0) {
            continue
        }
        $scan = New-Scan -Source $source.ToLowerInvariant() -Name $name
        $scan.message = 'No scan results were found.'
        $scans.Add($scan)
    }

    $summarySeverity = @{}
    foreach ($scan in $scans) {
        if ($scan.status -ne 'succeeded') {
            continue
        }
        $scanSeverity = @{}
        foreach ($finding in $findings) {
            if ($finding.scan -eq $scan.id) {
                Set-MaxSeverity -SeverityByKey $scanSeverity -Key $finding.id -Severity $finding.severity
            }
        }
        $scan.counts = Get-SeverityCounts -SeverityByKey $scanSeverity
        $scan.findingCount = $scanSeverity.Count
    }
    foreach ($finding in $findings) {
        $keys = if (@($finding.cves).Count -gt 0) { @($finding.cves) } else { @($finding.id) }
        foreach ($key in $keys) {
            Set-MaxSeverity -SeverityByKey $summarySeverity -Key $key -Severity $finding.severity
        }
    }

    $groups = [ordered]@{}
    $fixedVersionSets = @{}
    foreach ($finding in $findings) {
        if (-not $finding.package) {
            continue
        }
        $key = '{0}|{1}|{2}' -f $finding.ecosystem, $finding.package.ToLowerInvariant(), $finding.installedVersion
        if (-not $groups.Contains($key)) {
            $groups[$key] = [ordered]@{
                package = $finding.package
                ecosystem = $finding.ecosystem
                installedVersion = $finding.installedVersion
                severity = $finding.severity
                score = $finding.score
                targetVersion = $null
                fixedVersions = [System.Collections.Generic.List[string]]::new()
                cves = [System.Collections.Generic.SortedSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
                ids = [System.Collections.Generic.SortedSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
                platforms = [System.Collections.Generic.SortedSet[string]]::new([System.StringComparer]::Ordinal)
                scans = [System.Collections.Generic.SortedSet[string]]::new([System.StringComparer]::Ordinal)
                sources = [System.Collections.Generic.SortedSet[string]]::new([System.StringComparer]::Ordinal)
                paths = [System.Collections.Generic.SortedSet[string]]::new([System.StringComparer]::Ordinal)
            }
            $fixedVersionSets[$key] = [System.Collections.Generic.List[string[]]]::new()
        }
        $group = $groups[$key]
        if ($SeverityRank[$finding.severity] -gt $SeverityRank[$group.severity]) {
            $group.severity = $finding.severity
        }
        if ($null -ne $finding.score -and ($null -eq $group.score -or $finding.score -gt $group.score)) {
            $group.score = $finding.score
        }
        $fixed = [string[]]@(Split-FixedVersion $finding.fixedVersion)
        if ($fixed.Count -gt 0) {
            $fixedVersionSets[$key].Add($fixed)
            $group.fixedVersions.AddRange($fixed)
        }
        foreach ($cve in $finding.cves) { [void]$group.cves.Add($cve) }
        [void]$group.ids.Add($finding.id)
        [void]$group.platforms.Add((Get-PlatformLabel $finding))
        [void]$group.scans.Add($finding.scan)
        [void]$group.sources.Add($finding.source)
        foreach ($path in $finding.paths) { [void]$group.paths.Add($path) }
    }
    foreach ($key in @($groups.Keys)) {
        $group = $groups[$key]
        $group.targetVersion = Get-TargetVersion -Installed $group.installedVersion -FixedVersionSets $fixedVersionSets[$key]
        $group.fixedVersions = @(Get-SortedVersions @($group.fixedVersions))
        foreach ($name in 'cves', 'ids', 'platforms', 'scans', 'sources', 'paths') {
            $group[$name] = @($group[$name])
        }
    }
    $packages = @($groups.Values | Sort-Object -Property @{ Expression = { $SeverityRank[$_.severity] }; Descending = $true },
        @{ Expression = { @(Get-PackageVulnerabilities $_).Count }; Descending = $true },
        @{ Expression = { $_.package } }, @{ Expression = { "$($_.installedVersion)" } })
    foreach ($finding in $findings) {
        $finding.paths = @($finding.paths)
    }
    $sortedFindings = @($findings | Sort-Object -Property @{ Expression = { $SeverityRank[$_.severity] }; Descending = $true },
        @{ Expression = { Get-VulnerabilityKey $_ } }, @{ Expression = { $_.id } }, @{ Expression = { "$($_.package)" } },
        @{ Expression = { "$($_.installedVersion)" } }, @{ Expression = { $_.scan } })
    $sortedScans = @($scans | Sort-Object -Property @{ Expression = { if ($_.source -eq 'trivy') { 0 } else { 1 } } },
        @{ Expression = { $_.name } })

    $report = [ordered]@{
        schemaVersion = 1
        generatedAt = [datetime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ', [cultureinfo]::InvariantCulture)
        build = Get-BuildInfo
        images = [ordered]@{
            linux = Get-ImageReference $LinuxImage
            windows = Get-ImageReference $WindowsImage
        }
        summary = Get-SeverityCounts -SeverityByKey $summarySeverity
        scans = $sortedScans
        packages = $packages
        findings = $sortedFindings
    }

    $jsonPath = Join-Path $OutputDirectory 'cve-report.json'
    $markdownPath = Join-Path $OutputDirectory 'cve-report.md'
    Write-TextFile -Path $jsonPath -Text (($report | ConvertTo-Json -Depth 16) + "`n")
    Write-TextFile -Path $markdownPath -Text (New-MarkdownReport -Report $report -MaxRows $MaxMarkdownRows)
    Write-TextFile -Path (Join-Path $OutputDirectory 'teams-card.json') `
        -Text ((New-TeamsCard -Report $report -MaxPackages $MaxTeamsPackages | ConvertTo-Json -Depth 16) + "`n")
    Write-Host "##vso[task.addattachment type=Distributedtask.Core.Summary;name=CVE report;]$markdownPath"

    Write-Host "CVE report: $(Format-Counts $report.summary) (distinct vulnerabilities across all scans)."
    foreach ($scan in $sortedScans) {
        $detail = if ($scan.status -eq 'succeeded') { Format-Counts $scan.counts } else { $scan.message }
        Write-Host ('  {0,-36} {1,-26} {2,-9} {3}' -f $scan.id, (Get-PlatformLabel $scan), $scan.status, $detail)
    }
    foreach ($package in $packages | Where-Object { $SeverityRank[$_.severity] -ge $SeverityRank['high'] }) {
        Write-Host ('  {0,-8} {1} {2} -> {3} ({4})' -f $package.severity, $package.package, $package.installedVersion,
            (Format-UpdateTarget $package), (@($package.platforms) -join ', '))
    }
    $incomplete = @($sortedScans | Where-Object { $_.status -ne 'succeeded' })
    if ($incomplete.Count -gt 0) {
        Write-ReportWarning "$($incomplete.Count) of $($sortedScans.Count) scans have no results; the report lists them."
    }
} catch {
    Write-Host "Could not build the CVE report: $($_.Exception.Message)"
    Write-Host $_.ScriptStackTrace
    try {
        Write-TextFile -Path (Join-Path $OutputDirectory 'cve-report-error.txt') -Text "$($_.Exception.Message)`n"
    } catch {
        Write-Host "Could not write the error file: $($_.Exception.Message)"
    }
    Write-ReportWarning 'the report could not be built; see the job log.'
}

# The report never fails the build; problems only raise warnings.
$global:LASTEXITCODE = 0
