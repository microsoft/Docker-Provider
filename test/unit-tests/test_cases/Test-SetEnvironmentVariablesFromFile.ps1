$ErrorActionPreference = 'Stop'
# Windows PowerShell 5.1 otherwise reads the UTF-8 framework using the ANSI code page.
$framework = Get-Content -LiteralPath (Join-Path $PSScriptRoot '..\test_framework.ps1') -Raw -Encoding UTF8
. ([scriptblock]::Create($framework))

# Runs Set-EnvironmentVariablesFromFile from kubernetes/windows/main.ps1 against settings files like
# the ones the config parsers generate. Environment writes are recorded instead of applied, so the
# test never changes the process or machine environment.
$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..\..')).ProviderPath
$tokens = $null
$errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $repoRoot 'kubernetes\windows\main.ps1'), [ref]$tokens, [ref]$errors)
if ($errors.Count) { throw "Cannot parse main.ps1: $errors" }
$function = $ast.Find({
    param($node)
    $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
        $node.Name -eq 'Set-EnvironmentVariablesFromFile'
}, $true)
if ($null -eq $function) { throw 'Cannot locate Set-EnvironmentVariablesFromFile' }

$write = '[System.Environment]::SetEnvironmentVariable($key, $envVars[$key], $scope)'
$definition = $function.Extent.Text
if ([regex]::Matches($definition, 'SetEnvironmentVariable').Count -ne 1 -or -not $definition.Contains($write)) {
    throw 'Set-EnvironmentVariablesFromFile changed how it writes the environment; update the recorder so this test cannot change the real environment'
}
. ([scriptblock]::Create($definition.Replace($write, 'Write-RecordedVariable $key $envVars[$key] $scope')))

$script:recorded = New-Object System.Collections.Generic.List[string]
function Write-RecordedVariable($Name, $Value, $Scope) {
    $script:recorded.Add("$Scope $Name=$Value")
}

function Import-Settings([string]$Directory, [string[]]$Lines, [string]$LineEnding) {
    $path = Join-Path $Directory 'settings.txt'
    [System.IO.File]::WriteAllText($path, ($Lines -join $LineEnding) + $LineEnding)
    $script:recorded.Clear()
    Set-EnvironmentVariablesFromFile $path
    return , @($script:recorded | Sort-Object)
}

$testDir = Join-Path ([System.IO.Path]::GetTempPath()) ([System.Guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $testDir | Out-Null
try {
    $lines = @(
        'AZMON_COLLECT_STDOUT_LOGS=true',
        'PATH=C:\untrusted',
        'AZMON_STDOUT_EXCLUDED_NAMESPACES=',
        'UNEXPECTED_SETTING=1',
        'azmon_collect_stderr_logs=false',
        'AZMON_=1',
        'DISABLE_TELEMETRY_SUFFIX=true',
        'not a setting',
        '',
        '   ',
        'ENABLE_CUSTOM_METRICS=true',
        'MONITORING_GCS_ACCOUNT=account',
        'WAITTIME_PORT_25229=45'
    )
    $imported = @(
        'AZMON_COLLECT_STDOUT_LOGS=true',
        'AZMON_STDOUT_EXCLUDED_NAMESPACES=',
        'ENABLE_CUSTOM_METRICS=true',
        'MONITORING_GCS_ACCOUNT=account',
        'WAITTIME_PORT_25229=45'
    )
    $expected = @(foreach ($scope in 'Machine', 'Process') { foreach ($entry in $imported) { "$scope $entry" } }) | Sort-Object
    foreach ($lineEnding in "`n", "`r`n") {
        $writes = Import-Settings $testDir $lines $lineEnding
        Assert-Equals ($expected -join '; ') ($writes -join '; ') "only generated settings are imported, including those after skipped lines ($([regex]::Escape($lineEnding)))" | Out-Null
    }

    # Every setting the config parsers write must still be imported.
    $generated = @{}
    $scripts = Join-Path $repoRoot 'build\common\installer\scripts'
    foreach ($parser in Get-ChildItem -LiteralPath $scripts -Filter '*.rb' | Where-Object { $_.Name -notlike '*_test.rb' }) {
        foreach ($match in [regex]::Matches((Get-Content -LiteralPath $parser.FullName -Raw), 'get_command_windows\("([A-Z0-9_]+)"')) {
            $generated[$match.Groups[1].Value] = $true
        }
    }
    if ($generated.Count -lt 40) { throw "Found only $($generated.Count) generated Windows settings" }
    $names = @($generated.Keys | Sort-Object)
    $writes = Import-Settings $testDir @($names | ForEach-Object { "$_=value" }) "`n"
    $importedNames = @($writes | Where-Object { $_.StartsWith('Process ') } | ForEach-Object { $_.Substring(8).Split('=')[0] } | Sort-Object)
    Assert-Equals ($names -join ',') ($importedNames -join ',') 'every generated setting is imported' | Out-Null

    $script:recorded.Clear()
    Set-EnvironmentVariablesFromFile (Join-Path $testDir 'missing.txt')
    Assert-Equals '0' ([string]$script:recorded.Count) 'a missing settings file imports nothing' | Out-Null
}
finally {
    Remove-Item -LiteralPath $testDir -Recurse -Force -ErrorAction SilentlyContinue
}

if (Print-TestSummary) { exit 0 }
exit 1
