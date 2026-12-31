Add-Type @"
    using System;
    using System.Net;
    using System.Net.Security;
    using System.Security.Cryptography.X509Certificates;
    public class ServerCertificateValidationCallback
    {
        public static void Ignore()
        {
            ServicePointManager.ServerCertificateValidationCallback +=
                delegate
                (
                    Object obj,
                    X509Certificate certificate,
                    X509Chain chain,
                    SslPolicyErrors errors
                )
                {
                    return true;
                };
        }
    }
"@
function Confirm-WindowsServiceExists($name) {
    if (Get-Service $name -ErrorAction SilentlyContinue) {
        return $true
    }
    return $false
}

function Remove-WindowsServiceIfItExists($name) {
    $exists = Confirm-WindowsServiceExists $name
    if ($exists) {
        sc.exe \\server delete $name
    }
}

function Test-TcpListenerByConnect {
    param (
        [int]$port,
        [int]$timeoutMs = 2000
    )

    # Probe the listener by actually connecting to it rather than enumerating sockets.
    # On Windows Server 2025 hosts, netstat and Get-NetTCPConnection return no rows inside the
    # container even though the listener is present and accepting connections, which made the
    # previous netstat-based check fail forever and prevented telegraf from ever starting.
    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $asyncResult = $client.BeginConnect('127.0.0.1', $port, $null, $null)
        if (-not $asyncResult.AsyncWaitHandle.WaitOne($timeoutMs)) {
            return $false
        }
        $client.EndConnect($asyncResult)
        return $client.Connected
    }
    catch {
        return $false
    }
    finally {
        $client.Close()
    }
}

function Test-FluentbitTcpListener {
    param (
        [int]$port
    )

    $waitTimeSecs = [System.Environment]::GetEnvironmentVariable("WAITTIME_PORT_25229", "process")
    if (![string]::IsNullOrEmpty($waitTimeSecs)) {
        [System.Environment]::SetEnvironmentVariable("WAITTIME_PORT_25229", $waitTimeSecs, "Process")
        [System.Environment]::SetEnvironmentVariable("WAITTIME_PORT_25229", $waitTimeSecs, "Machine")
        Write-Host "Successfully set environment variable WAITTIME_PORT_25229 - $($waitTimeSecs) for target 'machine'..."
    }
    else {
        Write-Host "Failed to set environment variable WAITTIME_PORT_25229 for target 'machine' since it is either null or empty"
        $waitTimeSecs = 30
    }

    $retryCount = [int]$waitTimeSecs
    $retryAttempts = 0
    $retryDelaySeconds = 1
    # Bound the loop by wall-clock time so the configured wait window is honored regardless of
    # how long an individual connect probe takes to fail.
    $deadline = (Get-Date).AddSeconds($retryCount)
    while ((Get-Date) -lt $deadline) {
        $retryAttempts++
        Write-Host "Test-FluentbitTcpListener: Retry attempt $retryAttempts (waiting up to $retryCount seconds)..."
        if (Test-TcpListenerByConnect -port $port -timeoutMs 1000) {
            Write-Host "Test-FluentbitTcpListener: Fluentbit TCP listener is UP and running on port $port."
            return $true
        }
        Start-Sleep -Seconds $retryDelaySeconds
    }
    Write-Host "Test-FluentbitTcpListener: Failed to detect TCP listener within $retryCount seconds ($retryAttempts attempts). Exiting script."
    return $false
}

function Start-FileSystemWatcher {
    Start-Process powershell -NoNewWindow .\filesystemwatcher.ps1
}

function Set-ProcessAndMachineEnvVariables($name, $value) {
    [System.Environment]::SetEnvironmentVariable($name, $value, "Process")
    [System.Environment]::SetEnvironmentVariable($name, $value, "Machine")
}

function Set-CloudSpecificApplicationInsightsConfig {
    param (
        [string]$CloudEnvironment
    )
    Write-Host "Set-CloudSpecificApplicationInsightsConfig: Cloud environment: $CloudEnvironment"
    switch ($CloudEnvironment) {
        "azurechinacloud" {
            Write-Host "Set-CloudSpecificApplicationInsightsConfig: Setting Application Insights configuration for Azure China Cloud"
            Set-ProcessAndMachineEnvVariables "APPLICATIONINSIGHTS_AUTH" "MjkzZWY1MDAtMDJiZS1jZWNlLTk0NmMtNTU3OWNhYjZiYzEzCg=="
            Set-ProcessAndMachineEnvVariables "APPLICATIONINSIGHTS_ENDPOINT" "https://dc.applicationinsights.azure.cn/v2/track"
            Write-Host "Set-CloudSpecificApplicationInsightsConfig: Application Insights configuration set for Azure China Cloud"
        }
        "azureusgovernmentcloud" {
            Write-Host "Set-CloudSpecificApplicationInsightsConfig: Setting Application Insights configuration for Azure US Government Cloud"
            Set-ProcessAndMachineEnvVariables "APPLICATIONINSIGHTS_AUTH" "ZmQ5MTc2ODktZjlkYi1mNzU3LThiZDQtZDVlODRkNzYxNDQ3Cg=="
            Set-ProcessAndMachineEnvVariables "APPLICATIONINSIGHTS_ENDPOINT" "https://dc.applicationinsights.azure.us/v2/track"
        }
        "usnat" {
            Write-Host "Set-CloudSpecificApplicationInsightsConfig: Setting Application Insights configuration for USNat Cloud"
            Set-ProcessAndMachineEnvVariables "APPLICATIONINSIGHTS_AUTH" "YTk5NTlkNDYtYzE3Zi0xZDYxLWJhODgtZWU3NDFjMGI3MTliCg=="
            Set-ProcessAndMachineEnvVariables "APPLICATIONINSIGHTS_ENDPOINT" "https://dc.applicationinsights.azure.eaglex.ic.gov/v2/track"
        }
        "ussec" {
            Write-Host "Set-CloudSpecificApplicationInsightsConfig: Setting Application Insights configuration for USSec Cloud"
            Set-ProcessAndMachineEnvVariables "APPLICATIONINSIGHTS_AUTH" "NTc5ZDRiZjUtMTA1Mi0wODQzLThhNTYtMjU5YzEyZmJhZTkyCg=="
            Set-ProcessAndMachineEnvVariables "APPLICATIONINSIGHTS_ENDPOINT" "https://dc.applicationinsights.azure.microsoft.scloud/v2/track"
        }
        "azurebleucloud" {
            Write-Host "Set-CloudSpecificApplicationInsightsConfig: Setting Application Insights configuration for azurebleucloud"
            Set-ProcessAndMachineEnvVariables "APPLICATIONINSIGHTS_AUTH" "NTYwYmMyYjctMmNmOC1iN2Q0LWI4YTItYzNjYWJhODU3MTMz"
            Set-ProcessAndMachineEnvVariables "APPLICATIONINSIGHTS_ENDPOINT" "https://bleufrancecentral-0.in.applicationinsights.sovcloud-api.fr/v2/track"
        }
        "azuredeloscloud" {
            Write-Host "Set-CloudSpecificApplicationInsightsConfig: Setting Application Insights configuration for azuredeloscloud"
            Set-ProcessAndMachineEnvVariables "APPLICATIONINSIGHTS_AUTH" "ZjJhNGU4MWYtMzk3NC1kN2IwLWExYmItNGYzNjBiYjI3ZTdj"
            Set-ProcessAndMachineEnvVariables "APPLICATIONINSIGHTS_ENDPOINT" "https://deloscloudgermanycentral-0.in.applicationinsights.sovcloud-api.de/v2/track"
        }
        default {
            Write-Host "Set-CloudSpecificApplicationInsightsConfig: defaulting to Public Cloud Application Insights configuration"
        }
    }
}

function Set-CommonAMAEnvironmentVariables {
    Set-ProcessAndMachineEnvVariables "MONITORING_DATA_DIRECTORY" "C:\\opt\\windowsazuremonitoragent\\datadirectory"
    Set-ProcessAndMachineEnvVariables "MONITORING_ROLE_INSTANCE" "cloudAgentRoleInstanceIdentity"
    Set-ProcessAndMachineEnvVariables "MA_RoleEnvironment_OsType" "Windows"
    Set-ProcessAndMachineEnvVariables "MONITORING_VERSION" "2.0"
    Set-ProcessAndMachineEnvVariables "MONITORING_ROLE" "cloudAgentRoleIdentity"
    Set-ProcessAndMachineEnvVariables "MONITORING_IDENTITY" "use_ip_address"

    $aksResourceId = [System.Environment]::GetEnvironmentVariable("AKS_RESOURCE_ID", "process")
    if (![string]::IsNullOrEmpty($aksResourceId)) {
        [System.Environment]::SetEnvironmentVariable("AKS_RESOURCE_ID", $aksResourceId, "machine")
        Write-Host "Successfully set environment variable AKS_RESOURCE_ID - $($aksResourceId) for target 'machine'..."
    }
    else {
        Write-Host "Failed to set environment variable AKS_RESOURCE_ID for target 'machine' since it is either null or empty"
    }

    $aksRegion = [System.Environment]::GetEnvironmentVariable("AKS_REGION", "process")
    if (![string]::IsNullOrEmpty($aksRegion)) {
        [System.Environment]::SetEnvironmentVariable("AKS_REGION", $aksRegion, "machine")
        Write-Host "Successfully set environment variable AKS_REGION - $($aksRegion) for target 'machine'..."
    }
    else {
        Write-Host "Failed to set environment variable AKS_REGION for target 'machine' since it is either null or empty"
    }

    $clusterCloudEnvironment = [System.Environment]::GetEnvironmentVariable("CLUSTER_CLOUD_ENVIRONMENT", "process")
    if (![string]::IsNullOrEmpty($clusterCloudEnvironment)) {
        [System.Environment]::SetEnvironmentVariable("CLUSTER_CLOUD_ENVIRONMENT", $clusterCloudEnvironment, "machine")
        Write-Host "Successfully set environment variable CLUSTER_CLOUD_ENVIRONMENT - $($clusterCloudEnvironment) for target 'machine'..."
    }
    else {
        Write-Host "Failed to set environment variable CLUSTER_CLOUD_ENVIRONMENT since it is either null or empty"
    }

    Set-ProcessAndMachineEnvVariables "MA_RoleEnvironment_Location" $aksRegion
    Set-ProcessAndMachineEnvVariables "MA_RoleEnvironment_ResourceId" $aksResourceId
    Set-ProcessAndMachineEnvVariables "MA_ENABLE_LARGE_EVENTS" "1"
}

function Set-AMA3PEnvironmentVariables {
    $aksRegion = [System.Environment]::GetEnvironmentVariable("AKS_REGION", "process")
    $aksResourceId = [System.Environment]::GetEnvironmentVariable("AKS_RESOURCE_ID", "process")
    Set-ProcessAndMachineEnvVariables "MONITORING_MCS_MODE" "1"
    Set-ProcessAndMachineEnvVariables "customRegion" $aksRegion
    Set-ProcessAndMachineEnvVariables "customResourceId" $aksResourceId
    Set-ProcessAndMachineEnvVariables "MCS_CUSTOM_RESOURCE_ID" $aksResourceId
    $domain = Get-LogAnalyticsWorkspaceDomain
    $cloud_environment = Get-ClusterCloudEnvironment($domain)
    $mcs_azure_resource_endpoint = Get-McsAzureResourceEndpoint($cloud_environment)
    $mcs_globalendpoint = Get-McsGlobalEndpoint($cloud_environment)
    Set-ProcessAndMachineEnvVariables "MCS_AZURE_RESOURCE_ENDPOINT" $mcs_azure_resource_endpoint
    Set-ProcessAndMachineEnvVariables "MCS_GLOBAL_ENDPOINT" $mcs_globalendpoint
}

function Generate-GenevaTenantNameSpaceConfig {
    $genevaLogsTenantNameSpaces = [System.Environment]::GetEnvironmentVariable("GENEVA_LOGS_TENANT_NAMESPACES", "process")
    if (![string]::IsNullOrEmpty($genevaLogsTenantNameSpaces)) {
        [System.Environment]::SetEnvironmentVariable("GENEVA_LOGS_TENANT_NAMESPACES", $genevaLogsTenantNameSpaces, "machine")
        $genevaLogsTenantNameSpacesArray = $genevaLogsTenantNameSpaces.Split(",")
        for ($i = 0; $i -lt $genevaLogsTenantNameSpacesArray.Length; $i = $i + 1) {
            $tenantName = $genevaLogsTenantNameSpacesArray[$i]
            Copy-Item C:/etc/fluent-bit/fluent-bit-geneva-logs_tenant.conf -Destination C:/etc/fluent-bit/fluent-bit-geneva-logs_$tenantName.conf
            (Get-Content -Path C:/etc/fluent-bit/fluent-bit-geneva-logs_$tenantName.conf  -Raw) -replace '<TENANT_NAMESPACE>', $tenantName | Set-Content C:/etc/fluent-bit/fluent-bit-geneva-logs_$tenantName.conf
        }
    }
    Remove-Item C:/etc/fluent-bit/fluent-bit-geneva-logs_tenant.conf
}

function Generate-GenevaInfraNameSpaceConfig {
    $genevaLogsInfraNameSpaces = [System.Environment]::GetEnvironmentVariable("GENEVA_LOGS_INFRA_NAMESPACES", "process")
    if (![string]::IsNullOrEmpty($genevaLogsInfraNameSpaces)) {
        [System.Environment]::SetEnvironmentVariable("GENEVA_LOGS_INFRA_NAMESPACES", $genevaLogsInfraNameSpaces, "machine")
        $genevaLogsInfraNameSpacesArray = $genevaLogsInfraNameSpaces.Split(",")
        for ($i = 0; $i -lt $genevaLogsInfraNameSpacesArray.Length; $i = $i + 1) {
            $infraNameSpaceName = $genevaLogsInfraNameSpacesArray[$i]
            $infraNamespaceWithoutSuffix = $infraNameSpaceName.TrimEnd("_*")
            Copy-Item C:/etc/fluent-bit/fluent-bit-geneva-logs_infra.conf -Destination C:/etc/fluent-bit/fluent-bit-geneva-logs_$infraNamespaceWithoutSuffix.conf
            (Get-Content -Path C:/etc/fluent-bit/fluent-bit-geneva-logs_$infraNamespaceWithoutSuffix.conf  -Raw) -replace '<INFRA_NAMESPACE>', $infraNameSpaceName | Set-Content C:/etc/fluent-bit/fluent-bit-geneva-logs_$infraNamespaceWithoutSuffix.conf
        }
    }
    Remove-Item C:/etc/fluent-bit/fluent-bit-geneva-logs_infra.conf
}

function Is-SupportedCloudEnvironment {
    param (
        [string]$cloudEnvironment
    )
    $supportedCloudEnvironments = @("azurepubliccloud", "azurechinacloud", "azureusgovernmentcloud", "usnat", "ussec", "azurebleucloud", "azuredeloscloud")
    if ($supportedCloudEnvironments -contains $cloudEnvironment) {
        return $true
    }
    return $false
}

function Get-ClusterCloudEnvironment {
    param (
        [string]$logAnalyticsWorkspaceDomain
    )
    $cloud_environment = "azurepubliccloud"
    $clusterCloudEnvironment = [System.Environment]::GetEnvironmentVariable("CLUSTER_CLOUD_ENVIRONMENT", "process")
    if (![string]::IsNullOrEmpty($clusterCloudEnvironment) -and (Is-SupportedCloudEnvironment $clusterCloudEnvironment)) {
        $cloud_environment = $clusterCloudEnvironment
    }
    else {
        Write-Host "CLUSTER_CLOUD_ENVIRONMENT environment variable is not set. Falling back to determine the cloud environment based on the Log Analytics Workspace DOMAIN"
        if (![string]::IsNullOrEmpty($logAnalyticsWorkspaceDomain)) {
            switch ($logAnalyticsWorkspaceDomain.ToLower()) {
                "opinsights.azure.com" { $cloud_environment = "azurepubliccloud" }
                "opinsights.azure.cn" { $cloud_environment = "azurechinacloud" }
                "opinsights.azure.us" { $cloud_environment = "azureusgovernmentcloud" }
                "opinsights.azure.eaglex.ic.gov" { $cloud_environment = "usnat" }
                "opinsights.azure.microsoft.scloud" { $cloud_environment = "ussec" }
                "opinsights.sovcloud-api.fr" { $cloud_environment = "azurebleucloud" }
                "opinsights.sovcloud-api.de" { $cloud_environment = "azuredeloscloud" }
            }
        }
        else {
            Write-Host "Domain name either null or empty. Defaulting to azurepubliccloud."
            $cloud_environment = "azurepubliccloud"
        }
    }
    return $cloud_environment
}

function Get-LogAnalyticsWorkspaceDomain() {
    $defaultDomain = "opinsights.azure.com"
    $domainFile = "/etc/ama-logs-secret/DOMAIN"
    if (Test-Path $domainFile) {
        $domain = (Get-Content $domainFile).Trim()
        if (![string]::IsNullOrEmpty($domain)) {
            switch ($domain.ToLower()) {
                "opinsights.azure.cn" { return "opinsights.azure.cn" }
                "opinsights.azure.us" { return "opinsights.azure.us" }
                "opinsights.azure.eaglex.ic.gov" { return "opinsights.azure.eaglex.ic.gov" }
                "opinsights.azure.microsoft.scloud" { return "opinsights.azure.microsoft.scloud" }
                "opinsights.sovcloud-api.fr" { return "opinsights.sovcloud-api.fr" }
                "opinsights.azure.com" { return "opinsights.azure.com" }
                default { Write-Host "Unknown domain '$domain'. Defaulting to opinsights.azure.com."; return $defaultDomain }
            }
        }
        else {
            Write-Host "Domain name either null or empty. Defaulting to opinsights.azure.com."
            return $defaultDomain
        }
    }
    else {
        Write-Host "Domain file not found. Defaulting to opinsights.azure.com."
        return $defaultDomain
    }
}

function Get-McsAzureResourceEndpoint {
    param (
        [string]$cloud_environment
    )
    $mcs_azure_resource_endpoint = "https://monitor.azure.com/"
    if (![string]::IsNullOrEmpty($cloud_environment)) {
        switch ($cloud_environment.ToLower()) {
            "azurepubliccloud" { $mcs_azure_resource_endpoint = "https://monitor.azure.com/" }
            "azurechinacloud" { $mcs_azure_resource_endpoint = "https://monitor.azure.cn/" }
            "azureusgovernmentcloud" { $mcs_azure_resource_endpoint = "https://monitor.azure.us/" }
            "usnat" { $mcs_azure_resource_endpoint = "https://monitor.azure.eaglex.ic.gov/" }
            "ussec" { $mcs_azure_resource_endpoint = "https://monitor.azure.microsoft.scloud/" }
            "azurebleucloud" { $mcs_azure_resource_endpoint = "https://monitor.sovcloud-api.fr/" }
            "azuredeloscloud" { $mcs_azure_resource_endpoint = "https://monitor.sovcloud-api.de/" }
        }
    }
    return $mcs_azure_resource_endpoint
}

function Get-McsEndpoint {
    param (
        [string]$cloud_environment
    )
    $mcs_endpoint = "monitor.azure.com"
    if (![string]::IsNullOrEmpty($cloud_environment)) {
        switch ($cloud_environment.ToLower()) {
            "azurepubliccloud" { $mcs_endpoint = "monitor.azure.com" }
            "azurechinacloud" { $mcs_endpoint = "monitor.azure.cn" }
            "azureusgovernmentcloud" { $mcs_endpoint = "monitor.azure.us" }
            "usnat" { $mcs_endpoint = "monitor.azure.eaglex.ic.gov" }
            "ussec" { $mcs_endpoint = "monitor.azure.microsoft.scloud" }
            "azurebleucloud" { $mcs_endpoint = "monitor.sovcloud-api.fr" }
            "azuredeloscloud" { $mcs_endpoint = "monitor.sovcloud-api.de" }
        }
    }
    return $mcs_endpoint
}

function Is-CanaryRegion {
    param (
        [string]$aksRegion
    )
    $canaryRegions = @("eastus2euap", "centraluseuap")
    if ($canaryRegions -contains $aksRegion.ToLower()) {
        return $true
    }
    return $false
}


function Get-McsGlobalEndpoint {
    param (
        [string]$cloud_environment
    )
    $mcs_globalendpoint = "https://global.handler.control.monitor.azure.com"
    $aksRegion = [System.Environment]::GetEnvironmentVariable("AKS_REGION", "process")
    if (Is-CanaryRegion($aksRegion)) {
        $mcs_globalendpoint = "https://global.handler.canary.control.monitor.azure.com"
    }
    else {
        if (![string]::IsNullOrEmpty($cloud_environment)) {
            switch ($cloud_environment.ToLower()) {
                "azurepubliccloud" { $mcs_globalendpoint = "https://global.handler.control.monitor.azure.com" }
                "azurechinacloud" { $mcs_globalendpoint = "https://global.handler.control.monitor.azure.cn" }
                "azureusgovernmentcloud" { $mcs_globalendpoint = "https://global.handler.control.monitor.azure.us" }
                "usnat" { $mcs_globalendpoint = "https://global.handler.control.monitor.azure.eaglex.ic.gov" }
                "ussec" { $mcs_globalendpoint = "https://global.handler.control.monitor.azure.microsoft.scloud" }
                "azurebleucloud" { $mcs_globalendpoint = "https://global.handler.control.monitor.sovcloud-api.fr" }
                "azuredeloscloud" { $mcs_globalendpoint = "https://global.handler.control.monitor.sovcloud-api.de" }
            }
        }
    }
    return $mcs_globalendpoint
}

#register fluentd as a windows service

function Set-EnvironmentVariables {
    $domain = Get-LogAnalyticsWorkspaceDomain
    $cloud_environment = Get-ClusterCloudEnvironment($domain)
    $mcs_endpoint = Get-McsEndpoint($cloud_environment)

    Write-Host "Log analytics domain: $($domain)"
    Write-Host "MCS endpoint: $($mcs_endpoint)"
    Write-Host "Cloud Environment: $($cloud_environment)"

    # Set DOMAIN
    Set-ProcessAndMachineEnvVariables "DOMAIN" $domain
    Write-Host "Successfully set environment variable DOMAIN - $($domain) for target 'machine'..."
    # Set MCS Endpoint
    Set-ProcessAndMachineEnvVariables "MCS_ENDPOINT" $mcs_endpoint
    Write-Host "Successfully set environment variable MCS_ENDPOINT - $($mcs_endpoint) for target 'machine'..."
    # Set CLOUD_ENVIRONMENT
    Set-ProcessAndMachineEnvVariables "CLOUD_ENVIRONMENT" $cloud_environment
    Write-Host "Successfully set environment variable CLOUD_ENVIRONMENT - $($cloud_environment) for target 'machine'..."

    $wsID = ""
    if (Test-Path /etc/ama-logs-secret/WSID) {
        $wsID = Get-Content /etc/ama-logs-secret/WSID
    }

    # Set WSID
    [System.Environment]::SetEnvironmentVariable("WSID", $wsID, "Process")
    [System.Environment]::SetEnvironmentVariable("WSID", $wsID, "Machine")

    # Don't store WSKEY as environment variable
    $isIgnoreProxySettings = [System.Environment]::GetEnvironmentVariable("IGNORE_PROXY_SETTINGS", "process")
    if (![string]::IsNullOrEmpty($isIgnoreProxySettings)) {
        [System.Environment]::SetEnvironmentVariable("IGNORE_PROXY_SETTINGS", $isIgnoreProxySettings, "Process")
        [System.Environment]::SetEnvironmentVariable("IGNORE_PROXY_SETTINGS", $isIgnoreProxySettings, "Machine")
        Write-Host "Successfully set environment variable IGNORE_PROXY_SETTINGS - $($isIgnoreProxySettings) for target 'machine'..."
    }
    if (![string]::IsNullOrEmpty($isIgnoreProxySettings) -and $isIgnoreProxySettings.ToLower() -eq 'true') {
        Write-Host "Ignoring Proxy Setttings since IGNORE_PROXY_SETTINGS is - $($isIgnoreProxySettings)"
    }
    else {
        $proxy = ""
        if (Test-Path /etc/ama-logs-secret/PROXY) {
            # TODO: Change to ama-logs-secret before merging
            $proxy = Get-Content /etc/ama-logs-secret/PROXY
            Write-Host "Validating the proxy configuration since proxy configuration provided"
            # valide the proxy endpoint configuration
            if (![string]::IsNullOrEmpty($proxy)) {
                $proxy = [string]$proxy.Trim();
                if (![string]::IsNullOrEmpty($proxy)) {
                    $proxy = [string]$proxy.Trim();
                    $parts = $proxy -split "@"
                    if ($parts.Length -ne 2) {
                        Write-Host "Proxy is not using credentials..."
                    }
                    $subparts1 = $parts[0] -split "//"
                    if ($subparts1.Length -ne 2) {
                        Write-Host "Invalid ProxyConfiguration. EXITING....."
                        exit 1
                    }
                    $protocol = $subparts1[0].ToLower().TrimEnd(":")
                    if (!($protocol -eq "http") -and !($protocol -eq "https")) {
                        Write-Host "Unsupported protocol in ProxyConfiguration $($proxy). EXITING....."
                        exit 1
                    }

                }
            }
            Write-Host "Provided Proxy configuration is valid"
        }


        if (Test-Path /etc/ama-logs-secret/PROXYCERT.crt) {
            Write-Host "Importing Proxy CA cert since Proxy CA cert configured"
            Import-Certificate -FilePath /etc/ama-logs-secret/PROXYCERT.crt -CertStoreLocation 'Cert:\LocalMachine\Root' -Verbose
        }

        # Set PROXY
        [System.Environment]::SetEnvironmentVariable("PROXY", $proxy, "Process")
        [System.Environment]::SetEnvironmentVariable("PROXY", $proxy, "Machine")
    }

    Set-CloudSpecificApplicationInsightsConfig $cloud_environment

    # Setting environment variables required by the fluentd plugins
    $aksResourceId = [System.Environment]::GetEnvironmentVariable("AKS_RESOURCE_ID", "process")
    if (![string]::IsNullOrEmpty($aksResourceId)) {
        [System.Environment]::SetEnvironmentVariable("AKS_RESOURCE_ID", $aksResourceId, "machine")
        Write-Host "Successfully set environment variable AKS_RESOURCE_ID - $($aksResourceId) for target 'machine'..."
    }
    else {
        Write-Host "Failed to set environment variable AKS_RESOURCE_ID for target 'machine' since it is either null or empty"
    }

    $aksRegion = [System.Environment]::GetEnvironmentVariable("AKS_REGION", "process")
    if (![string]::IsNullOrEmpty($aksRegion)) {
        [System.Environment]::SetEnvironmentVariable("AKS_REGION", $aksRegion, "machine")
        Write-Host "Successfully set environment variable AKS_REGION - $($aksRegion) for target 'machine'..."
    }
    else {
        Write-Host "Failed to set environment variable AKS_REGION for target 'machine' since it is either null or empty"
    }

    $controllerType = [System.Environment]::GetEnvironmentVariable("CONTROLLER_TYPE", "process")
    if (![string]::IsNullOrEmpty($controllerType)) {
        [System.Environment]::SetEnvironmentVariable("CONTROLLER_TYPE", $controllerType, "machine")
        Write-Host "Successfully set environment variable CONTROLLER_TYPE - $($controllerType) for target 'machine'..."
    }
    else {
        Write-Host "Failed to set environment variable CONTROLLER_TYPE for target 'machine' since it is either null or empty"
    }

    $osType = [System.Environment]::GetEnvironmentVariable("OS_TYPE", "process")
    if (![string]::IsNullOrEmpty($osType)) {
        [System.Environment]::SetEnvironmentVariable("OS_TYPE", $osType, "machine")
        Write-Host "Successfully set environment variable OS_TYPE - $($osType) for target 'machine'..."
    }
    else {
        Write-Host "Failed to set environment variable OS_TYPE for target 'machine' since it is either null or empty"
    }

    $userMsi = [System.Environment]::GetEnvironmentVariable("USER_ASSIGNED_IDENTITY_CLIENT_ID", "process")
    if (![string]::IsNullOrEmpty($userMsi)) {
        [System.Environment]::SetEnvironmentVariable("USER_ASSIGNED_IDENTITY_CLIENT_ID", $userMsi, "machine")
        Write-Host "Successfully set environment variable USER_ASSIGNED_IDENTITY_CLIENT_ID - $($userMsi) for target 'machine'..."
    }

    $hostName = [System.Environment]::GetEnvironmentVariable("HOSTNAME", "process")
    if (![string]::IsNullOrEmpty($hostName)) {
        [System.Environment]::SetEnvironmentVariable("HOSTNAME", $hostName, "machine")
        Write-Host "Successfully set environment variable HOSTNAME - $($hostName) for target 'machine'..."
    }
    else {
        Write-Host "Failed to set environment variable HOSTNAME for target 'machine' since it is either null or empty"
    }

    # check if its AAD Auth MSI mode via USING_AAD_MSI_AUTH environment variable
    $isAADMSIAuth = [System.Environment]::GetEnvironmentVariable("USING_AAD_MSI_AUTH", "process")
    if (![string]::IsNullOrEmpty($isAADMSIAuth)) {
        [System.Environment]::SetEnvironmentVariable("AAD_MSI_AUTH_MODE", $isAADMSIAuth, "Process")
        [System.Environment]::SetEnvironmentVariable("AAD_MSI_AUTH_MODE", $isAADMSIAuth, "Machine")
        Write-Host "Successfully set environment variable AAD_MSI_AUTH_MODE - $($isAADMSIAuth) for target 'machine'..."
    }

    # check if use token proxy endpoint set via USE_IMDS_TOKEN_PROXY_END_POINT environment variable
    $useIMDSTokenProxyEndpoint = [System.Environment]::GetEnvironmentVariable("USE_IMDS_TOKEN_PROXY_END_POINT", "process")
    if (![string]::IsNullOrEmpty($useIMDSTokenProxyEndpoint)) {
        [System.Environment]::SetEnvironmentVariable("USE_IMDS_TOKEN_PROXY_END_POINT", $useIMDSTokenProxyEndpoint, "Process")
        [System.Environment]::SetEnvironmentVariable("USE_IMDS_TOKEN_PROXY_END_POINT", $useIMDSTokenProxyEndpoint, "Machine")
        Write-Host "Successfully set environment variable USE_IMDS_TOKEN_PROXY_END_POINT - $($useIMDSTokenProxyEndpoint) for target 'machine'..."
    }
    $nodeIp = [System.Environment]::GetEnvironmentVariable("NODE_IP", "process")
    if (![string]::IsNullOrEmpty($nodeIp)) {
        [System.Environment]::SetEnvironmentVariable("NODE_IP", $nodeIp, "machine")
        Write-Host "Successfully set environment variable NODE_IP - $($nodeIp) for target 'machine'..."
    }
    else {
        Write-Host "Failed to set environment variable NODE_IP for target 'machine' since it is either null or empty"
    }

    $agentVersion = [System.Environment]::GetEnvironmentVariable("AGENT_VERSION", "process")
    if (![string]::IsNullOrEmpty($agentVersion)) {
        [System.Environment]::SetEnvironmentVariable("AGENT_VERSION", $agentVersion, "machine")
        Write-Host "Successfully set environment variable AGENT_VERSION - $($agentVersion) for target 'machine'..."
    }
    else {
        Write-Host "Failed to set environment variable AGENT_VERSION for target 'machine' since it is either null or empty"
    }

    $kubernetesPort = [System.Environment]::GetEnvironmentVariable("KUBERNETES_PORT_443_TCP_PORT", "process")
    if (![string]::IsNullOrEmpty($kubernetesPort)) {
        [System.Environment]::SetEnvironmentVariable("KUBERNETES_PORT_443_TCP_PORT", $kubernetesPort, "machine")
        Write-Host "Successfully set environment variable KUBERNETES_PORT_443_TCP_PORT - $($kubernetesPort) for target 'machine'..."
    }
    else {
        Write-Host "Failed to set environment variable KUBERNETES_PORT_443_TCP_PORT for target 'machine' since it is either null or empty"
    }

    $kubernetesServiceHost = [System.Environment]::GetEnvironmentVariable("KUBERNETES_SERVICE_HOST", "process")
    if (![string]::IsNullOrEmpty($kubernetesServiceHost)) {
        [System.Environment]::SetEnvironmentVariable("KUBERNETES_SERVICE_HOST", $kubernetesServiceHost, "machine")
        Write-Host "Successfully set environment variable KUBERNETES_SERVICE_HOST - $($kubernetesServiceHost) for target 'machine'..."
    }
    else {
        Write-Host "Failed to set environment variable KUBERNETES_SERVICE_HOST for target 'machine' since it is either null or empty"
    }
}

function Read-Configs {
    #Parse the configmap to set the right environment variables for agent config.
    ruby /opt/amalogswindows/scripts/ruby/tomlparser-common-agent-config.rb
    Set-EnvironmentVariablesFromFile "/opt/amalogswindows/scripts/powershell/setcommonagentenv.txt"

    # check if high log scale mode enabled
    $enableHighLogScaleMode = [System.Environment]::GetEnvironmentVariable("ENABLE_HIGH_LOG_SCALE_MODE", "process")
    if (![string]::IsNullOrEmpty($enableHighLogScaleMode)) {
        Set-ProcessAndMachineEnvVariables "IS_HIGH_LOG_SCALE_MODE" $enableHighLogScaleMode
        Write-Host "Successfully set environment variable IS_HIGH_LOG_SCALE_MODE - $($enableHighLogScaleMode) for target 'machine'..."
    }

    # run config parser
    ruby /opt/amalogswindows/scripts/ruby/tomlparser.rb
    Set-EnvironmentVariablesFromFile "/opt/amalogswindows/scripts/powershell/setenv.txt"

    #Parse the configmap to set the right environment variables for agent config.
    ruby /opt/amalogswindows/scripts/ruby/tomlparser-agent-config.rb
    Set-EnvironmentVariablesFromFile "/opt/amalogswindows/scripts/powershell/setagentenv.txt"

    ruby /opt/amalogswindows/scripts/ruby/tomlparser-geneva-config.rb
    Set-EnvironmentVariablesFromFile "/opt/amalogswindows/scripts/powershell/setgenevaconfigenv.txt"

    $genevaLogsIntegration = [System.Environment]::GetEnvironmentVariable("GENEVA_LOGS_INTEGRATION", "process")
    if (![string]::IsNullOrEmpty($genevaLogsIntegration)) {
        if ($genevaLogsIntegration.ToLower() -eq 'true') {
            [System.Environment]::SetEnvironmentVariable("GENEVA_LOGS_INTEGRATION", $genevaLogsIntegration, "machine")
            Write-Host "Successfully set environment variable GENEVA_LOGS_INTEGRATION - $($genevaLogsIntegration) for target 'machine'..."
        }
    }
    else {
        Write-Host "Failed to set environment variable GENEVA_LOGS_INTEGRATION for target 'machine' since it is either null or empty"
    }

    #Replace placeholders in fluent-bit.conf
    ruby /opt/amalogswindows/scripts/ruby/fluent-bit-conf-customizer.rb

    $enableFbitInternalMetrics = [System.Environment]::GetEnvironmentVariable("ENABLE_FBIT_INTERNAL_METRICS", "process")
    if (![string]::IsNullOrEmpty($enableFbitInternalMetrics)) {
        [System.Environment]::SetEnvironmentVariable("ENABLE_FBIT_INTERNAL_METRICS", $enableFbitInternalMetrics, "machine")
        Write-Host "Successfully set environment variable ENABLE_FBIT_INTERNAL_METRICS - $($enableFbitInternalMetrics) for target 'machine'..."
    }
    else {
        Write-Host "Failed to set environment variable ENABLE_FBIT_INTERNAL_METRICS for target 'machine' since it is either null or empty"
    }

    if (![string]::IsNullOrEmpty($enableFbitInternalMetrics) -and $enableFbitInternalMetrics.ToLower() -eq 'true') {
        Write-Host "Fluent-bit Internal metrics configured"
    }
    else {
        Clear-Content C:/etc/fluent-bit/fluent-bit-internal-metrics.conf
    }

    $genevaLogsMultitenancy = [System.Environment]::GetEnvironmentVariable("GENEVA_LOGS_MULTI_TENANCY", "process")
    if (![string]::IsNullOrEmpty($genevaLogsMultitenancy)) {
        if ($genevaLogsMultitenancy.ToLower() -eq 'true') {
            [System.Environment]::SetEnvironmentVariable("GENEVA_LOGS_MULTI_TENANCY", $genevaLogsMultitenancy, "machine")
            Write-Host "Successfully set environment variable GENEVA_LOGS_MULTI_TENANCY - $($genevaLogsMultitenancy) for target 'machine'..."
        }
    }
    else {
        Write-Host "Failed to set environment variable GENEVA_LOGS_MULTI_TENANCY for target 'machine' since it is either null or empty"
    }

    $azmonLogsMultitenancy = [System.Environment]::GetEnvironmentVariable("AZMON_MULTI_TENANCY_LOG_COLLECTION", "process")
    if (![string]::IsNullOrEmpty($azmonLogsMultitenancy)) {
        if ($azmonLogsMultitenancy.ToLower() -eq 'true') {
            [System.Environment]::SetEnvironmentVariable("AZMON_MULTI_TENANCY_LOG_COLLECTION", $azmonLogsMultitenancy, "machine")
            Write-Host "Successfully set environment variable AZMON_MULTI_TENANCY_LOG_COLLECTION - $($azmonLogsMultitenancy) for target 'machine'..."
        }
    }

    $azmonLogsMultitenancyAdvancedMode = [System.Environment]::GetEnvironmentVariable("AZMON_MULTI_TENANCY_LOG_COLLECTION_ADVANCED_MODE", "process")
    if (![string]::IsNullOrEmpty($azmonLogsMultitenancyAdvancedMode)) {
        if ($azmonLogsMultitenancyAdvancedMode.ToLower() -eq 'true') {
            [System.Environment]::SetEnvironmentVariable("AZMON_MULTI_TENANCY_LOG_COLLECTION_ADVANCED_MODE", $azmonLogsMultitenancyAdvancedMode, "machine")
            Write-Host "Successfully set environment variable AZMON_MULTI_TENANCY_LOG_COLLECTION_ADVANCED_MODE - $($azmonLogsMultitenancyAdvancedMode) for target 'machine'..."
        }
    }

    $azmonLogsMultitenancyNamespaces = [System.Environment]::GetEnvironmentVariable("AZMON_MULTI_TENANCY_NAMESPACES", "process")
    if (![string]::IsNullOrEmpty($azmonLogsMultitenancyNamespaces)) {
        [System.Environment]::SetEnvironmentVariable("AZMON_MULTI_TENANCY_NAMESPACES", $azmonLogsMultitenancyNamespaces, "machine")
        Write-Host "Successfully set environment variable AZMON_MULTI_TENANCY_NAMESPACES - $($azmonLogsMultitenancyNamespaces) for target 'machine'..."
    }

    if (![string]::IsNullOrEmpty($genevaLogsIntegration) -and $genevaLogsIntegration.ToLower() -eq 'true') {
        Write-Host "Setting Geneva Windows AMA Environment variables"
        Set-CommonAMAEnvironmentVariables
        if (![string]::IsNullOrEmpty($genevaLogsMultitenancy) -and $genevaLogsMultitenancy.ToLower() -eq 'true') {
            ruby /opt/amalogswindows/scripts/ruby/fluent-bit-geneva-conf-customizer.rb "common"
            ruby /opt/amalogswindows/scripts/ruby/fluent-bit-geneva-conf-customizer.rb "tenant"
            ruby /opt/amalogswindows/scripts/ruby/fluent-bit-geneva-conf-customizer.rb "infra"
            ruby /opt/amalogswindows/scripts/ruby/fluent-bit-geneva-conf-customizer.rb "tenant_filter"
            ruby /opt/amalogswindows/scripts/ruby/fluent-bit-geneva-conf-customizer.rb "infra_filter"
            Generate-GenevaTenantNameSpaceConfig
            Generate-GenevaInfraNameSpaceConfig
        }
        else {
            Clear-Content C:/etc/fluent-bit/fluent-bit-geneva-logs_tenant.conf
            Clear-Content C:/etc/fluent-bit/fluent-bit-geneva-logs_tenant_filter.conf
        }
    }
    else {
        $isAADMSIAuth = [System.Environment]::GetEnvironmentVariable("USING_AAD_MSI_AUTH", "process")
        if (![string]::IsNullOrEmpty($isAADMSIAuth) -and $isAADMSIAuth.ToLower() -eq 'true') {
            Set-CommonAMAEnvironmentVariables
            Set-AMA3PEnvironmentVariables
        }
    }

    # run mdm config parser
    ruby /opt/amalogswindows/scripts/ruby/tomlparser-mdm-metrics-config.rb
    Set-EnvironmentVariablesFromFile "/opt/amalogswindows/scripts/powershell/setmdmenv.txt"
}

function Set-EnvironmentVariablesFromFile {
    param ($filePath)

    if (-not (Test-Path -LiteralPath $filePath -PathType Leaf)) {
        Write-Host "The specified file path '$filePath' does not exist or is not valid."
        return
    }

    # Each parser owns only the settings in its own output file.
    $settingsByFile = @{
        'setcommonagentenv.txt' = @(
            'DISABLE_TELEMETRY', 'ENABLE_HIGH_LOG_SCALE_MODE', 'ENABLE_CUSTOM_METRICS',
            'AZMON_COLLECT_AMA_LOGS_PROCESS_METRICS', 'AZMON_KUBERNETES_METADATA_CACHE_TTL_SECONDS'
        )
        'setenv.txt' = @(
            'AZMON_COLLECT_STDOUT_LOGS', 'AZMON_LOG_TAIL_PATH', 'AZMON_LOG_TAIL_PATH_DIR',
            'AZMON_LOG_EXCLUSION_REGEX_PATTERN', 'AZMON_STDOUT_EXCLUDED_NAMESPACES',
            'AZMON_STDOUT_INCLUDED_SYSTEM_PODS', 'AZMON_COLLECT_STDERR_LOGS',
            'AZMON_STDERR_EXCLUDED_NAMESPACES', 'AZMON_STDERR_INCLUDED_SYSTEM_PODS',
            'AZMON_CLUSTER_COLLECT_ENV_VAR', 'AZMON_CLUSTER_LOG_TAIL_EXCLUDE_PATH',
            'AZMON_CLUSTER_CONTAINER_LOG_ENRICH', 'AZMON_CLUSTER_COLLECT_ALL_KUBE_EVENTS',
            'AZMON_CONTAINER_LOGS_ROUTE', 'AZMON_CONTAINER_LOG_SCHEMA_VERSION',
            'AZMON_MULTILINE_ENABLED', 'AZMON_MULTILINE_LANGUAGES',
            'AZMON_KUBERNETES_METADATA_ENABLED', 'AZMON_KUBERNETES_METADATA_INCLUDES_FIELDS',
            'AZMON_ANNOTATION_BASED_LOG_FILTERING', 'AZMON_MULTI_TENANCY_LOG_COLLECTION',
            'AZMON_MULTI_TENANCY_FALLBACK_INGESTION_DISABLED', 'AZMON_MULTI_TENANCY_LOG_COLLECTION_ADVANCED_MODE',
            'AZMON_MULTI_TENANCY_NAMESPACES', 'AZMON_MULTI_TENANCY_STORAGE_MAX_CHUNKS_UP'
        )
        'setagentenv.txt' = @(
            'ENABLE_FBIT_INTERNAL_METRICS', 'FBIT_SERVICE_FLUSH_INTERVAL', 'FBIT_TAIL_BUFFER_CHUNK_SIZE',
            'FBIT_TAIL_BUFFER_MAX_SIZE', 'FBIT_TAIL_MEM_BUF_LIMIT', 'FBIT_TAIL_IGNORE_OLDER',
            'FBIT_STORAGE_MAX_CHUNKS_UP', 'FBIT_STORAGE_TYPE', 'ENABLE_FBIT_THREADING',
            'AZMON_FBIT_CHUNK_SIZE', 'AZMON_FBIT_BUFFER_SIZE', 'AZMON_FBIT_MEM_BUF_LIMIT',
            'STORAGE_TOTAL_LIMIT_SIZE_MB', 'OUTPUT_FORWARD_WORKERS_COUNT', 'OUTPUT_FORWARD_RETRY_LIMIT',
            'REQUIRE_ACK_RESPONSE', 'IGNORE_PROXY_SETTINGS', 'AZMON_MULTILINE_ENABLED', 'WAITTIME_PORT_25229'
        )
        'setgenevaconfigenv.txt' = @(
            'GENEVA_LOGS_INTEGRATION', 'GENEVA_LOGS_MULTI_TENANCY', 'ENABLE_FBIT_THREADING',
            'MONITORING_GCS_ENVIRONMENT', 'MONITORING_GCS_NAMESPACE', 'MONITORING_GCS_ACCOUNT',
            'MONITORING_CONFIG_VERSION', 'MONITORING_GCS_REGION', 'MONITORING_GCS_AUTH_ID_TYPE',
            'MONITORING_MANAGED_ID_IDENTIFIER', 'MONITORING_MANAGED_ID_VALUE',
            'GENEVA_LOGS_INFRA_NAMESPACES', 'GENEVA_LOGS_TENANT_NAMESPACES'
        )
        'setmdmenv.txt' = @('AZMON_ALERT_CONTAINER_CPU_THRESHOLD', 'AZMON_ALERT_CONTAINER_MEMORY_WORKING_SET_THRESHOLD')
        'setpromenv.txt' = @('TELEMETRY_CUSTOM_PROM_MONITOR_PODS')
    }
    $keys = $settingsByFile[[System.IO.Path]::GetFileName($filePath)]
    if (-not $keys) {
        Write-Host "Skipping unknown settings file '$filePath'"
        return
    }
    $allowedKeys = [System.Collections.Generic.HashSet[string]]::new([string[]]$keys, [StringComparer]::Ordinal)
    $envVars = @{}
    Get-Content -LiteralPath $filePath | ForEach-Object {
        if ([string]::IsNullOrWhiteSpace($_)) { return }
        $parts = $_ -split '=', 2
        $key = $parts[0]
        if ($parts.Count -lt 2 -or $_.IndexOf([char]0) -ge 0) {
            Write-Host "Skipping malformed environment entry in '$filePath'"
            return
        }
        if (-not $allowedKeys.Contains($key)) {
            Write-Host "Skipping unknown setting in '$filePath'"
            return
        }
        $envVars[$key] = $parts[1]
    }

    foreach ($key in $envVars.Keys) {
        Set-ProcessAndMachineEnvVariables $key $envVars[$key]
    }
}

function Set-AgentConfigSchemaVersion {
    #set agent config schema version
    $schemaVersionFile = '/etc/config/settings/schema-version'
    if (Test-Path $schemaVersionFile) {
        $schemaVersion = Get-Content $schemaVersionFile | ForEach-Object { $_.TrimEnd() }
        if ($schemaVersion.GetType().Name -eq 'String') {
            [System.Environment]::SetEnvironmentVariable("AZMON_AGENT_CFG_SCHEMA_VERSION", $schemaVersion, "Process")
            [System.Environment]::SetEnvironmentVariable("AZMON_AGENT_CFG_SCHEMA_VERSION", $schemaVersion, "Machine")
        }
        $env:AZMON_AGENT_CFG_SCHEMA_VERSION
    }
}
function Get-ContainerRuntime {
    # containerd is the default runtime on AKS windows
    $containerRuntime = "containerd"
    #Defaults to use secure port: 10250
    $cAdvisorIsSecure = "true"
    $response = ""
    $NODE_IP = ""
    try {
        if (![string]::IsNullOrEmpty([System.Environment]::GetEnvironmentVariable("NODE_IP", "PROCESS"))) {
            $NODE_IP = [System.Environment]::GetEnvironmentVariable("NODE_IP", "PROCESS")
        }
        elseif (![string]::IsNullOrEmpty([System.Environment]::GetEnvironmentVariable("NODE_IP", "USER"))) {
            $NODE_IP = [System.Environment]::GetEnvironmentVariable("NODE_IP", "USER")
        }
        elseif (![string]::IsNullOrEmpty([System.Environment]::GetEnvironmentVariable("NODE_IP", "MACHINE"))) {
            $NODE_IP = [System.Environment]::GetEnvironmentVariable("NODE_IP", "MACHINE")
        }

        if (![string]::IsNullOrEmpty($NODE_IP)) {
            $isPodsAPISuccess = $false
            Write-Host "Value of NODE_IP environment variable : $($NODE_IP)"
            try {
                Write-Host "Making API call to https://$($NODE_IP):10250/pods"
                # ignore certificate validation since kubelet uses self-signed cert
                [ServerCertificateValidationCallback]::Ignore()
                $response = Invoke-WebRequest -Uri https://$($NODE_IP):10250/pods  -Headers @{'Authorization' = "Bearer $(Get-Content /var/run/secrets/kubernetes.io/serviceaccount/token)" } -UseBasicParsing
                Write-Host "Response status code of API call to https://$($NODE_IP):10250/pods : $($response.StatusCode)"
            }
            catch {
                Write-Host "API call to https://$($NODE_IP):10250/pods failed"
            }

            if (![string]::IsNullOrEmpty($response) -and $response.StatusCode -eq 200) {
                Write-Host "API call to https://$($NODE_IP):10250/pods succeeded"
                $isPodsAPISuccess = $true
            }
            else {
                try {
                    Write-Host "Making API call to http://$($NODE_IP):10255/pods"
                    $response = Invoke-WebRequest -uri http://$($NODE_IP):10255/pods  -UseBasicParsing
                    Write-Host "Response status code of API call to http://$($NODE_IP):10255/pods : $($response.StatusCode)"
                    if (![string]::IsNullOrEmpty($response) -and $response.StatusCode -eq 200) {
                        Write-Host "API call to http://$($NODE_IP):10255/pods succeeded"
                        $isPodsAPISuccess = $true
                        $cAdvisorIsSecure = "false"
                    }
                }
                catch {
                    Write-Host "API call to http://$($NODE_IP):10255/pods failed"
                }
            }

            # set IS_SECURE_CADVISOR_PORT env for debug and telemetry purpose
            Write-Host "Setting IS_SECURE_CADVISOR_PORT environment variable as $($cAdvisorIsSecure)"
            [System.Environment]::SetEnvironmentVariable("IS_SECURE_CADVISOR_PORT", $cAdvisorIsSecure, "Process")
            [System.Environment]::SetEnvironmentVariable("IS_SECURE_CADVISOR_PORT", $cAdvisorIsSecure, "Machine")

            if ($isPodsAPISuccess) {
                if (![string]::IsNullOrEmpty($response.Content)) {
                    $podList = $response.Content | ConvertFrom-Json
                    if (![string]::IsNullOrEmpty($podList)) {
                        $podItems = $podList.Items
                        if ($podItems.Length -gt 0) {
                            Write-Host "found pod items: $($podItems.Length)"
                            for ($index = 0; $index -le $podItems.Length ; $index++) {
                                Write-Host "current podItem index : $($index)"
                                $pod = $podItems[$index]
                                if (![string]::IsNullOrEmpty($pod) -and
                                    ![string]::IsNullOrEmpty($pod.status) -and
                                    ![string]::IsNullOrEmpty($pod.status.phase) -and
                                    $pod.status.phase -eq "Running" -and
                                    $pod.status.ContainerStatuses.Length -gt 0) {
                                    $containerID = $pod.status.ContainerStatuses[0].containerID
                                    $detectedContainerRuntime = $containerID.split(":")[0].trim()
                                    Write-Host "detected containerRuntime as : $($detectedContainerRuntime)"
                                    if (![string]::IsNullOrEmpty($detectedContainerRuntime)) {
                                        $containerRuntime = $detectedContainerRuntime
                                    }
                                    Write-Host "using containerRuntime as : $($containerRuntime)"
                                    break
                                }
                            }
                        }
                        else {
                            Write-Host "got podItems count is 0 hence using default container runtime:  $($containerRuntime)"
                        }
                    }
                    else {
                        Write-Host "got podList null or empty hence using default container runtime:  $($containerRuntime)"
                    }
                }
                else {
                    Write-Host "got empty response content for /Pods API call hence using default container runtime:  $($containerRuntime)"
                }
            }
        }
        else {
            Write-Host "got empty NODE_IP environment variable"
        }
        # set CONTAINER_RUNTIME env for debug and telemetry purpose
        [System.Environment]::SetEnvironmentVariable("CONTAINER_RUNTIME", $containerRuntime, "Process")
        [System.Environment]::SetEnvironmentVariable("CONTAINER_RUNTIME", $containerRuntime, "Machine")
    }
    catch {
        $e = $_.Exception
        Write-Host $e
        Write-Host "exception occured on getting container runtime hence using default container runtime: $($containerRuntime)"
    }

    return $containerRuntime
}

function Start-Fluent-Telegraf {

    Set-ProcessAndMachineEnvVariables "TELEMETRY_CUSTOM_PROM_MONITOR_PODS" "false"
    # run prometheus custom config parser
    Write-Host "**********Running config parser for custom prometheus scraping**********"
    ruby /opt/amalogswindows/scripts/ruby/tomlparser-prom-customconfig.rb

    Set-EnvironmentVariablesFromFile "/opt/amalogswindows/scripts/powershell/setpromenv.txt"

    Write-Host "**********End running config parser for custom prometheus scraping**********"

    $containerRuntime = Get-ContainerRuntime

    $monitorKubernetesPods = [System.Environment]::GetEnvironmentVariable('TELEMETRY_CUSTOM_PROM_MONITOR_PODS')
    if ([string]::IsNullOrEmpty($monitorKubernetesPods) -or $monitorKubernetesPods.ToLower() -eq 'false') {
        Write-Host "Disabling telegraf tcp input plugin since TELEMETRY_CUSTOM_PROM_MONITOR_PODS is not set or set to false"
        Clear-Content C:/etc/fluent-bit/fluent-bit-telegraf-tcp.conf
    }

    if (![string]::IsNullOrEmpty($containerRuntime) -and [string]$containerRuntime.StartsWith('docker') -eq $false) {
        # change parser from docker to cri if the container runtime is not docker
        Write-Host "changing parser from Docker to CRI since container runtime : $($containerRuntime) and which is non-docker"
        (Get-Content -Path C:/etc/fluent-bit/fluent-bit.conf -Raw) -replace 'docker', 'cri' | Set-Content C:/etc/fluent-bit/fluent-bit.conf
        (Get-Content -Path C:/etc/fluent-bit/fluent-bit-common.conf -Raw) -replace 'docker', 'cri' | Set-Content C:/etc/fluent-bit/fluent-bit-common.conf
    }
    $genevaLogsIntegration = [System.Environment]::GetEnvironmentVariable("GENEVA_LOGS_INTEGRATION", "process")
    $genevaLogsMultitenancy = [System.Environment]::GetEnvironmentVariable("GENEVA_LOGS_MULTI_TENANCY", "process")
    $azmonLogsMultitenancy = [System.Environment]::GetEnvironmentVariable("AZMON_MULTI_TENANCY_LOG_COLLECTION", "process")
    $azmonLogsMultitenancyAdvancedMode = [System.Environment]::GetEnvironmentVariable("AZMON_MULTI_TENANCY_LOG_COLLECTION_ADVANCED_MODE", "process")
    if (![string]::IsNullOrEmpty($azmonLogsMultitenancy) -and $azmonLogsMultitenancy.ToLower() -eq 'true') {
        if (![string]::IsNullOrEmpty($azmonLogsMultitenancyAdvancedMode) -and $azmonLogsMultitenancyAdvancedMode.ToLower() -eq 'true') {
            $fluentbitConfFile = "C:/etc/fluent-bit/fluent-bit-azmon-multi-tenancy.conf"
            Write-Host "Using fluent-bit config: $($fluentbitConfFile)"
            # Run fluent-bit service first so that we do not miss any logs being forwarded by the telegraf service.
            # Run fluent-bit as a background job. Switch this to a windows service once fluent-bit supports natively running as a windows service
            Start-Job -ScriptBlock { Start-Process -NoNewWindow -FilePath "C:\opt\fluent-bit\bin\fluent-bit.exe" -ArgumentList @("-c", "C:/etc/fluent-bit/fluent-bit-azmon-multi-tenancy.conf", "-e", "C:\opt\amalogswindows\out_oms.so") }
        }
        else {
            $fluentbitConfFile = "C:/etc/fluent-bit/fluent-bit.conf"
            Write-Host "Using fluent-bit config: $($fluentbitConfFile)"
            # Run fluent-bit service first so that we do not miss any logs being forwarded by the telegraf service.
            # Run fluent-bit as a background job. Switch this to a windows service once fluent-bit supports natively running as a windows service
            Start-Job -ScriptBlock { Start-Process -NoNewWindow -FilePath "C:\opt\fluent-bit\bin\fluent-bit.exe" -ArgumentList @("-c", "C:/etc/fluent-bit/fluent-bit.conf", "-e", "C:\opt\amalogswindows\out_oms.so") }
        }
    }
    elseif (![string]::IsNullOrEmpty($genevaLogsIntegration) -and $genevaLogsIntegration.ToLower() -eq 'true' -and ![string]::IsNullOrEmpty($genevaLogsMultitenancy) -and $genevaLogsMultitenancy.ToLower() -eq 'true') {
        $fluentbitConfFile = "C:/etc/fluent-bit/fluent-bit-geneva.conf"
        Write-Host "Using fluent-bit config: $($fluentbitConfFile)"
        # Run fluent-bit service first so that we do not miss any logs being forwarded by the telegraf service.
        # Run fluent-bit as a background job. Switch this to a windows service once fluent-bit supports natively running as a windows service
        Start-Job -ScriptBlock { Start-Process -NoNewWindow -FilePath "C:\opt\fluent-bit\bin\fluent-bit.exe" -ArgumentList @("-c", "C:/etc/fluent-bit/fluent-bit-geneva.conf", "-e", "C:\opt\amalogswindows\out_oms.so") }
    }
    else {
        $fluentbitConfFile = "C:/etc/fluent-bit/fluent-bit.conf"
        Write-Host "Using fluent-bit config: $($fluentbitConfFile)"
        # Run fluent-bit service first so that we do not miss any logs being forwarded by the telegraf service.
        # Run fluent-bit as a background job. Switch this to a windows service once fluent-bit supports natively running as a windows service
        Start-Job -ScriptBlock { Start-Process -NoNewWindow -FilePath "C:\opt\fluent-bit\bin\fluent-bit.exe" -ArgumentList @("-c", "C:/etc/fluent-bit/fluent-bit.conf", "-e", "C:\opt\amalogswindows\out_oms.so") }
    }

    # Start telegraf only in sidecar scraping mode
    $sidecarScrapingEnabled = [System.Environment]::GetEnvironmentVariable('SIDECAR_SCRAPING_ENABLED')
    if (![string]::IsNullOrEmpty($sidecarScrapingEnabled) -and $sidecarScrapingEnabled.ToLower() -eq 'true') {
        Start-Telegraf
    }

    $enableCustomMetrics = [System.Environment]::GetEnvironmentVariable("ENABLE_CUSTOM_METRICS", "process")
    if (![string]::IsNullOrEmpty($enableCustomMetrics) -and $enableCustomMetrics.ToLower() -eq 'true') {
        Move-Item -Path "C:/etc/fluent/fluent-cm.conf" -Destination "C:/etc/fluent/fluent.conf" -Force
    }

    $isAADMSIAuth = [System.Environment]::GetEnvironmentVariable("USING_AAD_MSI_AUTH")
    # Start fluentd as a windows service only if custom metrics is enabled or legacy mode
    if ((![string]::IsNullOrEmpty($enableCustomMetrics) -and $enableCustomMetrics.ToLower() -eq 'true') -or [string]::IsNullOrEmpty($isAADMSIAuth) -or $isAADMSIAuth.ToLower() -eq "false") {
        fluentd --reg-winsvc i --reg-winsvc-auto-start --winsvc-name fluentdwinaks --reg-winsvc-fluentdopt '-c C:/etc/fluent/fluent.conf -o C:/etc/fluent/fluent.log'
    }

    # start a telegraf instance for collecting process metrics inside ama-logs containers (if enabled via ConfigMap)
    $collectAmaLogsProcessMetrics = [System.Environment]::GetEnvironmentVariable('AZMON_COLLECT_AMA_LOGS_PROCESS_METRICS')
    if (![string]::IsNullOrEmpty($collectAmaLogsProcessMetrics) -and $collectAmaLogsProcessMetrics.ToLower() -eq 'true') {
        $amaLogsProcessMetricsConfFile = "C:\etc\telegraf\telegraf-ama-logs-process-metrics.conf"
        if (Test-Path $amaLogsProcessMetricsConfFile) {
            $podName = [System.Environment]::GetEnvironmentVariable('PODNAME')
            (Get-Content $amaLogsProcessMetricsConfFile).replace('placeholder_hostname', $hostName).replace('placeholder_podname', $podName) | Set-Content $amaLogsProcessMetricsConfFile
            # Set AKS resource ID
            $aksResourceId = [System.Environment]::GetEnvironmentVariable('AKS_RESOURCE_ID')
            if (![string]::IsNullOrEmpty($aksResourceId)) {
                (Get-Content $amaLogsProcessMetricsConfFile).replace('placeholder_aksresourceid', $aksResourceId) | Set-Content $amaLogsProcessMetricsConfFile
            }
            # Set App Insights instrumentation key (Base64 decode)
            $appInsightsAuth = [System.Environment]::GetEnvironmentVariable('APPLICATIONINSIGHTS_AUTH')
            if (![string]::IsNullOrEmpty($appInsightsAuth) -and ![string]::IsNullOrEmpty($aksResourceId)) {
                $appInsightsKey = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($appInsightsAuth)).Trim()
                (Get-Content $amaLogsProcessMetricsConfFile).replace('placeholder_appinsights_key', $appInsightsKey) | Set-Content $amaLogsProcessMetricsConfFile
                Write-Host "Starting telegraf for collecting process metrics inside ama-logs containers (Windows)"
                Install-TelegrafService -ServiceName telegraf-ama-logs-process-metrics
                Start-Service -Name telegraf-ama-logs-process-metrics -ErrorAction Stop
            } else {
                Write-Host "APPLICATIONINSIGHTS_AUTH or AKS_RESOURCE_ID not set, skipping ama-logs process metrics monitoring"
            }
        } else {
            Write-Host "telegraf-ama-logs-process-metrics.conf not found, skipping ama-logs process metrics monitoring"
        }
    } else {
        Write-Host "ama-logs process metrics monitoring not enabled (set agent_settings.collect_ama_logs_process_metrics.enabled=true in ConfigMap)"
    }

    Notepad.exe | Out-Null
}

function Install-TelegrafService {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet("telegraf", "telegraf-ama-logs-process-metrics")]
        [string]$ServiceName
    )

    $serviceHost = "C:\opt\amalogswindows\scripts\ruby\telegraf-windows-service.rb"
    if (!(Test-Path -LiteralPath $serviceHost -PathType Leaf)) {
        throw "Telegraf Windows service host not found: $serviceHost"
    }
    $ruby = (Get-Command ruby.exe -ErrorAction Stop).Source
    $role = "prometheus"
    $displayName = "Telegraf Data Collector Service"
    if ($ServiceName -eq "telegraf-ama-logs-process-metrics") {
        $role = "process-metrics"
        $displayName = "Telegraf AMA Logs Process Metrics"
    }

    # The stock executable's service detection requires SCM in session 0, while
    # Windows containers can run SCM in another session. Reuse the shipped Ruby
    # service dispatcher and run the unchanged executable as its console child.
    $binaryPath = "`"$ruby`" `"$serviceHost`" $role"
    New-Service -Name $ServiceName -BinaryPathName $binaryPath -DisplayName $displayName -StartupType Automatic -ErrorAction Stop | Out-Null
}

function Start-Telegraf {
    # Set default telegraf environment variables for prometheus scraping
    Write-Host "**********Setting default environment variables for telegraf prometheus plugin..."
    .\setdefaulttelegrafenvvariables.ps1

    $monitorKubernetesPods = [System.Environment]::GetEnvironmentVariable('TELEMETRY_CUSTOM_PROM_MONITOR_PODS')
    if (![string]::IsNullOrEmpty($monitorKubernetesPods) -and $monitorKubernetesPods.ToLower() -eq 'true') {
        Write-Host "Starting telegraf..."
        # Set required environment variable for telegraf prometheus plugin to run properly
        Write-Host "Setting required environment variables for telegraf prometheus input plugin to run properly..."
        $kubernetesServiceHost = [System.Environment]::GetEnvironmentVariable("KUBERNETES_SERVICE_HOST", "process")
        if (![string]::IsNullOrEmpty($kubernetesServiceHost)) {
            [System.Environment]::SetEnvironmentVariable("KUBERNETES_SERVICE_HOST", $kubernetesServiceHost, "machine")
            Write-Host "Successfully set environment variable KUBERNETES_SERVICE_HOST - $($kubernetesServiceHost) for target 'machine'..."
        }
        else {
            Write-Host "Failed to set environment variable KUBERNETES_SERVICE_HOST for target 'machine' since it is either null or empty"
        }

        $kubernetesServicePort = [System.Environment]::GetEnvironmentVariable("KUBERNETES_SERVICE_PORT", "process")
        if (![string]::IsNullOrEmpty($kubernetesServicePort)) {
            [System.Environment]::SetEnvironmentVariable("KUBERNETES_SERVICE_PORT", $kubernetesServicePort, "machine")
            Write-Host "Successfully set environment variable KUBERNETES_SERVICE_PORT - $($kubernetesServicePort) for target 'machine'..."
        }
        else {
            Write-Host "Failed to set environment variable KUBERNETES_SERVICE_PORT for target 'machine' since it is either null or empty"
        }
        $nodeIp = [System.Environment]::GetEnvironmentVariable("NODE_IP", "process")
        if (![string]::IsNullOrEmpty($nodeIp)) {
            [System.Environment]::SetEnvironmentVariable("NODE_IP", $nodeIp, "machine")
            Write-Host "Successfully set environment variable NODE_IP - $($nodeIp) for target 'machine'..."
        }
        else {
            Write-Host "Failed to set environment variable NODE_IP for target 'machine' since it is either null or empty"
        }

        $hostName = [System.Environment]::GetEnvironmentVariable("HOSTNAME", "process")
        Write-Host "nodename: $($hostName)"
        Write-Host "replacing nodename in telegraf config"
        (Get-Content "C:\etc\telegraf\telegraf.conf").replace('placeholder_hostname', $hostName) | Set-Content "C:\etc\telegraf\telegraf.conf"

        Write-Host "Installing telegraf service"
        Install-TelegrafService -ServiceName telegraf

        if (Test-FluentbitTcpListener -port 25229) {
            Write-Host "Fluentbit tcp listener is running on port 25229"
            # Setting delay auto start for telegraf since there have been known issues with windows server and telegraf -
            # https://github.com/influxdata/telegraf/issues/4081
            # https://github.com/influxdata/telegraf/issues/3601
            try {
                $serverName = [System.Environment]::GetEnvironmentVariable("PODNAME", "process")
                if (![string]::IsNullOrEmpty($serverName)) {
                    sc.exe \\$serverName config telegraf start= delayed-auto
                    Write-Host "Successfully set delayed start for telegraf"

                }
                else {
                    Write-Host "Failed to get environment variable PODNAME to set delayed telegraf start"
                }
            }
            catch {
                $e = $_.Exception
                Write-Host $e
                Write-Host "exception occured in delayed telegraf start.. continuing without exiting"
            }
            Write-Host "Running telegraf service in test mode"
            C:\opt\telegraf\telegraf.exe --console --config "C:\etc\telegraf\telegraf.conf" --test
            Write-Host "Starting telegraf service"
            Start-Service -Name telegraf -ErrorAction Stop

            # Trying to start telegraf again if it did not start due to fluent bit not being ready at startup
            Get-Service telegraf | findstr Running
            if ($? -eq $false) {
                Write-Host "trying to start telegraf in again in 30 seconds, since fluentbit might not have been ready..."
                Start-Sleep -s 30
                Start-Service -Name telegraf -ErrorAction Stop
                Get-Service telegraf
            }
        }
        else {
            Write-Host "Telegraf not started since Fluentbit tcp listener is not up and running on port 25229"
        }
    }
}

function Generate-Certificates {
    Write-Host "Generating Certificates"
    C:\\opt\\amalogswindows\\certgenerator\\certificategenerator.exe
}

function Test-CertificatePath {
    $certLocation = $env:CI_CERT_LOCATION
    $keyLocation = $env:CI_KEY_LOCATION
    if (!(Test-Path $certLocation)) {
        Write-Host "Certificate file not found at $($certLocation). EXITING....."
        exit 1
    }
    else {
        Write-Host "Certificate file found at $($certLocation)"
    }

    if (! (Test-Path $keyLocation)) {
        Write-Host "Key file not found at $($keyLocation). EXITING...."
        exit 1
    }
    else {
        Write-Host "Key file found at $($keyLocation)"
    }
}

function Bootstrap-CACertificates {
    try {
        # This is required when the root CA certs are different for some clouds.
        $certMountPath = "C:\ca"
        Get-ChildItem $certMountPath |
        Foreach-Object {
            $absolutePath = $_.FullName
            Write-Host "cert path: $($absolutePath)"
            Import-Certificate -FilePath $absolutePath -CertStoreLocation 'Cert:\LocalMachine\Root' -Verbose
        }
    }
    catch {
        $e = $_.Exception
        Write-Host $e
        Write-Host "exception occured in Bootstrap-CACertificates..."
    }
}

function IsGenevaMode() {
    $isGenevaLogsIntegration = $false
    $isGenevaLogsMultitenancy = $false
    $genevaLogsIntegration = [System.Environment]::GetEnvironmentVariable("GENEVA_LOGS_INTEGRATION")
    $genevaLogsMultitenancy = [System.Environment]::GetEnvironmentVariable("GENEVA_LOGS_MULTI_TENANCY")
    $genevaLogsInfraNameSpaces = [System.Environment]::GetEnvironmentVariable("GENEVA_LOGS_INFRA_NAMESPACES")
    $isGenevaLogsInfraNameSpacesEmpty = $true

    if (![string]::IsNullOrEmpty($genevaLogsIntegration) -and $genevaLogsIntegration.ToLower() -eq 'true') {
        $isGenevaLogsIntegration = $true
    }
    if (![string]::IsNullOrEmpty($genevaLogsMultitenancy) -and $genevaLogsMultitenancy.ToLower() -eq 'true') {
        $isGenevaLogsMultitenancy = $true
    }
    if (![string]::IsNullOrEmpty($genevaLogsInfraNameSpaces)) {
        $isGenevaLogsInfraNameSpacesEmpty = $false
    }
    if ($isGenevaLogsIntegration -and (!$isGenevaLogsMultitenancy -or !$isGenevaLogsInfraNameSpacesEmpty)) {
        return $true
    }
    return $false
}

Start-Transcript -Path main.txt

Remove-WindowsServiceIfItExists "fluentdwinaks"
Set-AgentConfigSchemaVersion
Read-Configs
Set-EnvironmentVariables
Start-FileSystemWatcher

#Bootstrapping CA certs for non public clouds and AKS clusters
$aksResourceId = [System.Environment]::GetEnvironmentVariable("AKS_RESOURCE_ID")
$requiresCertBootstrap = [System.Environment]::GetEnvironmentVariable("REQUIRES_CERT_BOOTSTRAP")
if (![string]::IsNullOrEmpty($requiresCertBootstrap) -and `
        $requiresCertBootstrap.ToLower() -eq 'true' -and `
        ![string]::IsNullOrEmpty($aksResourceId) -and `
        $aksResourceId.ToLower().Contains("/microsoft.containerservice/managedclusters/")) {
    Bootstrap-CACertificates
}

$isAADMSIAuth = [System.Environment]::GetEnvironmentVariable("USING_AAD_MSI_AUTH")
$isGenevaModeVar = IsGenevaMode

if ($isGenevaModeVar) {
    Write-Host "Starting Windows AMA in 1P Mode"
    #start Windows AMA
    Start-Job -ScriptBlock { Start-Process -NoNewWindow -FilePath "C:\opt\windowsazuremonitoragent\windowsazuremonitoragent\Monitoring\Agent\MonAgentLauncher.exe" -ArgumentList @("-useenv") }
    if (![string]::IsNullOrEmpty($isAADMSIAuth) -and $isAADMSIAuth.ToLower() -eq 'true') {
        Write-Host "skipping agent onboarding via cert since AAD MSI Auth configured"
    }
    else {
        Write-Host "Starting Windows in Cert Auth Mode"
        Generate-Certificates
        Test-CertificatePath
    }
}
else {
    if (![string]::IsNullOrEmpty($isAADMSIAuth) -and $isAADMSIAuth.ToLower() -eq 'true') {
        Write-Host "skipping agent onboarding via cert since AAD MSI Auth configured"

        #start Windows AMA
        Start-Job -ScriptBlock { Start-Process -NoNewWindow -FilePath "C:\opt\windowsazuremonitoragent\windowsazuremonitoragent\Monitoring\Agent\MonAgentLauncher.exe" -ArgumentList @("-useenv") }
        $version = Get-Content -Path "C:\opt\windowsazuremonitoragent\version.txt"
        Write-Host $version
    }
    else {
        Write-Host "Starting Windows in Cert Auth Mode"
        Generate-Certificates
        Test-CertificatePath
    }
}


Start-Fluent-Telegraf

# List all powershell processes running. This should have main.ps1 and filesystemwatcher.ps1
Get-WmiObject Win32_process | Where-Object { $_.Name -match 'powershell' } | Format-Table -Property Name, CommandLine, ProcessId

#check if fluentd service is running
Get-Service fluentdwinaks