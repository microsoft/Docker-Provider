<#
.SYNOPSIS
    Posts the CVE report's Adaptive Card to Teams.

.DESCRIPTION
    Sends teams-card.json, written by New-CveReport.ps1, to a Teams Workflows webhook: a workflow
    that starts "When a Teams webhook request is received" and posts the card to a channel or chat.
    The webhook URL comes from the CVE_REPORT_TEAMS_WEBHOOK_URI environment variable and is never
    printed. Posting is best effort: a missing webhook or a failed post only raises a warning.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$CardPath,

    [ValidateRange(1, 5)]
    [int]$MaxAttempts = 3
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$webhook = "$env:CVE_REPORT_TEAMS_WEBHOOK_URI".Trim()

function Write-ReportWarning {
    # Keep warnings generic: pipeline issues can surface in GitHub checks, which are public.
    param([string]$Message)

    Write-Host "##vso[task.logissue type=warning]CVE report: $Message"
}

function Protect-Text {
    # Removes the webhook URL and any signature from text before it's logged.
    param([string]$Text)

    if ($webhook) {
        $Text = $Text.Replace($webhook, '***')
    }
    $Text = $Text -replace '(?i)(sig=)[^&\s"'']+', '$1***'
    if ($Text.Length -gt 500) {
        $Text = $Text.Substring(0, 500) + '...'
    }
    return $Text
}

try {
    # An undefined pipeline variable reaches the script as its macro text, $(...).
    if (-not $webhook -or $webhook.StartsWith('$(')) {
        Write-ReportWarning 'the CveReportTeamsWebhookUri pipeline variable is not set, so the report was not posted to Teams.'
        return
    }
    $uri = $null
    if (-not [uri]::TryCreate($webhook, [UriKind]::Absolute, [ref]$uri) -or $uri.Scheme -ne 'https') {
        Write-ReportWarning 'the CveReportTeamsWebhookUri pipeline variable is not an HTTPS URL, so the report was not posted to Teams.'
        return
    }
    if (-not (Test-Path -LiteralPath $CardPath -PathType Leaf)) {
        Write-ReportWarning 'no Teams card was generated, so the report was not posted to Teams.'
        return
    }
    $card = (Get-Content -LiteralPath $CardPath -Raw -Encoding utf8).Trim()
    # Fails on an invalid card before anything is sent.
    $null = $card | ConvertFrom-Json -AsHashtable
    $body = '{"type":"message","attachments":[{"contentType":"application/vnd.microsoft.card.adaptive","contentUrl":null,"content":' +
        $card + '}]}'
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($body)

    for ($attempt = 1; $attempt -le $MaxAttempts; $attempt++) {
        $status = $null
        try {
            $response = Invoke-WebRequest -Uri $uri -Method Post -Body $bytes -ContentType 'application/json; charset=utf-8' `
                -SkipHttpErrorCheck -TimeoutSec 60
            $status = [int]$response.StatusCode
            if ($status -ge 200 -and $status -lt 300) {
                # Workflows accept the request (HTTP 202) before the workflow posts the card.
                Write-Host "Teams accepted the CVE report card (HTTP $status)."
                return
            }
            Write-Host "Teams post attempt $attempt of $MaxAttempts returned HTTP ${status}: $(Protect-Text "$($response.Content)")"
        } catch {
            Write-Host "Teams post attempt $attempt of $MaxAttempts failed: $(Protect-Text $_.Exception.Message)"
        }
        # Retrying won't help a request the webhook rejected.
        if ($null -ne $status -and $status -ge 400 -and $status -lt 500 -and $status -notin 408, 429) {
            break
        }
        if ($attempt -lt $MaxAttempts) {
            Start-Sleep -Seconds (10 * $attempt)
        }
    }
    Write-ReportWarning 'posting the report to Teams failed; see the job log.'
} catch {
    Write-Host "Could not post the CVE report to Teams: $(Protect-Text $_.Exception.Message)"
    Write-ReportWarning 'posting the report to Teams failed; see the job log.'
} finally {
    # A Teams problem never fails the build.
    $global:LASTEXITCODE = 0
}
