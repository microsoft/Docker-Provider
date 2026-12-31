$ErrorActionPreference = 'Stop'
$framework = Get-Content -LiteralPath (Join-Path $PSScriptRoot '..\test_framework.ps1') -Raw -Encoding UTF8
. ([scriptblock]::Create($framework))

$root = Join-Path $PSScriptRoot '..\..\..'
$tokens = $null
$errors = $null
$path = Join-Path $root 'kubernetes\windows\main.ps1'
$ast = [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$tokens, [ref]$errors)
if ($errors.Count) { throw "Cannot parse main.ps1: $errors" }
$loader = $ast.Find({
    param($node)
    $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
        $node.Name -eq 'Set-EnvironmentVariablesFromFile'
}, $true)
if ($null -eq $loader) { throw 'Cannot locate Set-EnvironmentVariablesFromFile' }
. ([scriptblock]::Create($loader.Extent.Text))

# Exercise the real file reader without changing the test machine's environment.
function Set-ProcessAndMachineEnvVariables($name, $value) {
    $script:applied[$name] = $value
}

$dir = Setup-TestEnv
try {
    $script:applied = @{}
    Mock-File 'setenv.txt' (@(
        'AZMON_LOG_TAIL_PATH=C:\logs\a=b=c.log'
        'AZMON_STDERR_EXCLUDED_NAMESPACES='
        'AZMON_COLLECT_STDOUT_LOGS'
        "AZMON_COLLECT_STDERR_LOGS=true$([char]0)invalid"
        'DISABLE_TELEMETRY=true'
        'unknown_setting=123'
        'azmon_container_logs_route=v1'
        'AZMON_CONTAINER_LOG_SCHEMA_VERSION=v2'
    ) -join "`n")
    Set-EnvironmentVariablesFromFile (Join-Path $dir 'setenv.txt')
    Assert-Equals 3 $script:applied.Count 'only exact settings for this file' | Out-Null
    Assert-Equals 'C:\logs\a=b=c.log' $script:applied.AZMON_LOG_TAIL_PATH 'preserve equals signs' | Out-Null
    Assert-Equals 'True' $script:applied.ContainsKey('AZMON_STDERR_EXCLUDED_NAMESPACES') 'preserve empty values' | Out-Null
    Assert-Equals 'v2' $script:applied.AZMON_CONTAINER_LOG_SCHEMA_VERSION 'continue after invalid records' | Out-Null

    $script:applied.Clear()
    Mock-File 'other.txt' 'DISABLE_TELEMETRY=true'
    Set-EnvironmentVariablesFromFile (Join-Path $dir 'other.txt')
    Assert-Equals 0 $script:applied.Count 'ignore unknown files' | Out-Null

    # Fail CI when a parser adds a setting without updating its file's allowlist.
    $scripts = Join-Path $root 'build\common\installer\scripts'
    $parsers = @{
        'setcommonagentenv.txt' = 'tomlparser-common-agent-config.rb'
        'setenv.txt' = 'tomlparser.rb'
        'setagentenv.txt' = 'tomlparser-agent-config.rb'
        'setgenevaconfigenv.txt' = 'tomlparser-geneva-config.rb'
        'setmdmenv.txt' = 'tomlparser-mdm-metrics-config.rb'
        'setpromenv.txt' = 'tomlparser-prom-customconfig.rb'
    }
    foreach ($file in $parsers.Keys) {
        $source = Get-Content -LiteralPath (Join-Path $scripts $parsers[$file]) -Raw
        $keys = [regex]::Matches($source, 'get_command_windows\("(\w+)"') |
            ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique
        if (-not $keys) { throw "No settings found for $file" }
        $script:applied.Clear()
        Mock-File $file (($keys | ForEach-Object { "$_=value" }) -join "`n")
        Set-EnvironmentVariablesFromFile (Join-Path $dir $file)
        Assert-Equals ($keys -join ',') (($script:applied.Keys | Sort-Object) -join ',') $file | Out-Null
    }
}
finally {
    Cleanup-TestEnv
}

if (Print-TestSummary) { exit 0 }
exit 1
