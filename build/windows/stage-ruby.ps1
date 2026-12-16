# Stages the Ruby runtime and gems shipped in the Windows image, starting from the Ruby on PATH.
# CI uses the 1ES agent's preinstalled toolcache Ruby (UseRubyVersion@0), so the image build no longer
# downloads Chocolatey, Ruby or MSYS2. MSYS2 compiles native gems here but is not shipped.
param(
    [Parameter(Mandatory = $true)]
    [string]$Destination
)

$ErrorActionPreference = 'Stop'

# Keep in step with the C:\ruby33 paths in kubernetes/windows/Dockerfile and the pipeline signing steps.
$expectedRubyMinor = '3.3'
$gems = [ordered]@{
    'oj'            = '3.16.1'
    'fluentd'       = '1.16.3'
    'win32-service' = '2.3.2'
    'win32-ipc'     = '0.7.0'
    'win32-event'   = '0.6.3'
    'tomlrb'        = '2.0.1'
    'gyoku'         = '1.3.1'
    'ipaddress'     = '0.8.3'
    'jwt'           = '3.2.0'
}
# Not used by the agent and carry known CVEs (rexml: CVE-2025-58767, net-imap: CVE-2025-43857).
$removeGems = @('rexml', 'net-imap')

function Invoke-Checked {
    param([string]$FilePath, [string[]]$Arguments)
    & $FilePath @Arguments
    if ($LASTEXITCODE -ne 0) { throw "'$FilePath $($Arguments -join ' ')' failed with exit code $LASTEXITCODE" }
}

$sourceRuby = (Get-Command ruby.exe -ErrorAction SilentlyContinue).Source
if ([string]::IsNullOrEmpty($sourceRuby)) {
    throw "ruby.exe was not found on PATH. Install Ruby $expectedRubyMinor (x64-mingw-ucrt, RubyInstaller with MSYS2 devkit)."
}
# Ruby snippets avoid double quotes: Windows PowerShell 5.1 (used by the pipeline) does not escape them for native commands.
$sourceInfo = @(& $sourceRuby -e 'puts RUBY_VERSION, RUBY_PLATFORM')
if (-not $sourceInfo[0].StartsWith("$expectedRubyMinor.") -or $sourceInfo[1] -ne 'x64-mingw-ucrt') {
    throw "Ruby $($sourceInfo -join ' ') at $sourceRuby is not Ruby $expectedRubyMinor x64-mingw-ucrt."
}

# Native gems (oj, cool.io, yajl-ruby, ...) compile with the source Ruby's MSYS2 UCRT toolchain.
if ([string]::IsNullOrEmpty($env:MSYS2_PATH)) {
    $msysPath = "$(& $sourceRuby -e 'print RubyInstaller::Runtime.msys2_installation.msys_path rescue nil')".Trim()
    if ([string]::IsNullOrEmpty($msysPath)) {
        throw "No MSYS2 installation found for $sourceRuby. Run 'ridk install 3' or set MSYS2_PATH."
    }
    $env:MSYS2_PATH = $msysPath
}
Write-Host "Staging Ruby $($sourceInfo[0]) from $sourceRuby to $Destination (MSYS2: $env:MSYS2_PATH)"

$sourceHome = Split-Path -Parent (Split-Path -Parent $sourceRuby)
if (Test-Path -Path $Destination) { Remove-Item -Path $Destination -Recurse -Force }
New-Item -ItemType Directory -Path $Destination | Out-Null
# A RubyInstaller+Devkit install may keep MSYS2 inside the Ruby directory; it is a build-only dependency.
Get-ChildItem -Path $sourceHome -Force | Where-Object { $_.Name -ne 'msys64' } |
    Copy-Item -Destination $Destination -Recurse -Force
$ruby = Join-Path $Destination 'bin\ruby.exe'

# Install into the staged Ruby's own gem directory, never a user or agent gem home.
Remove-Item Env:GEM_HOME, Env:GEM_PATH, Env:GEMRC, Env:BUNDLE_GEMFILE -ErrorAction SilentlyContinue

foreach ($gem in $gems.GetEnumerator()) {
    Invoke-Checked $ruby @('-S', 'gem', 'install', $gem.Key, '-v', $gem.Value, '--no-document')
}
foreach ($gem in $removeGems) {
    & $ruby -S gem list --installed "^$gem$" | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Invoke-Checked $ruby @('-S', 'gem', 'uninstall', $gem, '--all', '--force', '--executables')
    }
}

# Gems built with the updated MSYS2 toolchain import newer libwinpthread symbols (strptime needs clock_gettime64) than
# RubyInstaller's ruby_builtin_dlls copy, which Ruby loads via its manifest. Ship the MSYS2 copy, as ci_prod does (#1877).
Copy-Item -Path (Join-Path $env:MSYS2_PATH 'ucrt64\bin\libwinpthread-1.dll') -Destination (Join-Path $Destination 'bin\ruby_builtin_dlls\libwinpthread-1.dll') -Force

$gemDir = (& $ruby -e 'print Gem.default_dir').Trim()
Remove-Item -Path (Join-Path $gemDir 'cache\*.gem') -Force -ErrorAction SilentlyContinue
Invoke-Checked $ruby @('-S', 'gem', 'sources', '--clear-all')

# The image has no MSYS2, so load the gems without its DLL directory to catch a missing runtime DLL here.
Invoke-Checked $ruby @('-e', 'RubyInstaller::Runtime.msys2_installation.disable_dll_search_paths; %w[fluent/version fluent/supervisor fluent/plugin/in_tail fluent/plugin/out_forward certstore oj win32/service win32/event win32/ipc tomlrb gyoku ipaddress jwt cool.io yajl msgpack http_parser strptime].each { |f| require f }; puts Fluent::VERSION, RUBY_VERSION')
Write-Host "Staged Ruby runtime at $Destination" -ForegroundColor Green
