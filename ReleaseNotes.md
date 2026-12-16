# Azure Monitor for Containers

## Code of Conduct

This project has adopted the [Microsoft Open Source Code of Conduct](https://opensource.microsoft.com/codeofconduct/).  For more
information see the [Code of Conduct FAQ](https://opensource.microsoft.com/codeofconduct/faq/) or contact
[opencode@microsoft.com](mailto:opencode@microsoft.com) with any
additional questions or comments.

## Release History
### 12/15/2026 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.13.0-<tbd> (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.13.0-<tbd> (windows)
- Linux
  - azurelinux 3.0 (<tbd>)
  - Golang - 1.27.4
  - Ruby - 3.3.14
  - MDSD - 1.46.1
  - Telegraf - 1.40.4
  - Fluent-bit - 5.2.1
  - Fluentd - 1.19.4
- Windows
  - Golang - 1.27.4
  - Ruby - 3.1.1
  - Windows AMA - 47.15.1
  - Telegraf - 1.40.3
  - Fluent-bit - 5.0.3
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Common (Linux + Windows)
    * fix(windows): upgrade AMA to 47.15.1 and remove the Troubleshooter folder by @rashmichandrashekar in https://github.com/microsoft/Docker-Provider/pull/1873
    * fix(windows): bump CertificateGenerator .NET SDK to 10.0.116 (runtime 10.0.16) by @rashmichandrashekar in https://github.com/microsoft/Docker-Provider/pull/1872

### 12/13/2026 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.12.0-ci-prod-12-13-2026-55f257de (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.12.0-ci-prod-12-13-2026-55f257de (windows)
- Linux
  - [azurelinux 3.0.20261207](https://github.com/microsoft/azurelinux/releases/tag/3.0.20261207-3.0)
  - Golang - 1.27.4
  - Ruby - 3.3.14
  - MDSD - 1.46.1
  - Telegraf - 1.40.4
  - Fluent-bit - 5.2.1
  - Fluentd - 1.19.4
- Windows
  - Golang - 1.27.4
  - Ruby - 3.1.1
  - Windows AMA - 47.14.2
  - Telegraf - 1.40.3
  - Fluent-bit - 5.0.3
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Infra
    * Disable USNat and USSec Arc extension rollouts by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1866

### 12/05/2026 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.11.0-ci-prod-12-08-2026-8c3fe347 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.11.0-ci-prod-12-08-2026-8c3fe347 (windows)
- Linux
  - [azurelinux 3.0.20261116](https://github.com/microsoft/azurelinux/releases/tag/3.0.20261116-3.0)
  - Golang - 1.27.4
  - Ruby - 3.3.14
  - MDSD - 1.46.1
  - Telegraf - 1.40.4
  - Fluent-bit - 5.2.1
  - Fluentd - 1.19.4
- Windows
  - Golang - 1.27.4
  - Ruby - 3.1.1
  - Windows AMA - 47.14.2
  - Telegraf - 1.40.3
  - Fluent-bit - 5.0.3
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Common (Linux + Windows)
    * fix(deps): address bug 41056158 x/net CVEs by @mthompson83 in https://github.com/microsoft/Docker-Provider/pull/1858
    * fix: Harden ama-logs ConfigMap handling by @gracewehner in https://github.com/microsoft/Docker-Provider/pull/1828
    * Safely persist kubelet-derived startup environment values by @rashmichandrashekar in https://github.com/microsoft/Docker-Provider/pull/1840
    * Upgrade mdsd to 1.46.1, fluent-bit to 5.2.1 and Ruby to 3.3.14 by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1849
    * chore(deps): Upgrade Go to 1.27.4 and update dependencies by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1841
    * Upgrade telegraf-agent to 1.40.4 by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1845
    * fix(windows): build CertificateGenerator on .NET 10 with pinned secure SDK by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1842
    * Use mcr.azure.cn for ama-logs images in Azure China AKS by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1843

- Infra
    * Pin GitHub Actions to full-length commit SHAs by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1859
    * Repin app-monitoring Container Insights template to ci_prod commit by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1848
    * Move AKS Container Insights onboarding scripts to Azure Monitor Profile by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1825
    * ci: publish and sign cidev images on PR (/azp run) builds by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1844
    * fix(ci): preserve compatible Go transitive dependencies by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1839
    * fix(tests): correct release E2E image tag and telemetry checks by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1836
    * fix(tests): update log generator to Azure Linux 3.0 and fix Ruby CI by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1838
    * docs: fill 3.10.0 image tag and Azure Linux version in release notes by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1835

### 11/11/2026 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.10.0-ci-prod-11-10-2026-c75cc056 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.10.0-ci-prod-11-10-2026-c75cc056 (windows)
- Linux
  - [azurelinux 3.0.20261105](https://github.com/microsoft/azurelinux/releases/tag/3.0.20261105-3.0)
  - Golang - 1.27.3
  - Ruby - arm64 - 3.3.5-7, x86_64 - 3.3.10
  - MDSD - 1.42.0
  - Telegraf - 1.40.3
  - Fluent-bit - 5.1.2
  - Fluentd - 1.19.4
- Windows
  - Golang - 1.27.3
  - Ruby - 3.1.1
  - Windows AMA - 47.14.2
  - Telegraf - 1.40.3
  - Fluent-bit - 5.0.3
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Common (Linux + Windows)
    * fix(helm): use sovereign MCR endpoints for Bleu and Delos by @rashmichandrashekar in https://github.com/microsoft/Docker-Provider/pull/1834
    * fix(windows): upgrade Telegraf to 1.40.3 by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1831
    * fix(windows): verify AMA entrypoint signatures before image assembly by @bragi92 in https://github.com/microsoft/Docker-Provider/pull/1829
    * Harden container inventory state persistence against invalid container IDs by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1826
    * Bind internal telegraf ingestion listeners to loopback by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1824
    * fix(windows): upgrade AMA to 47.14.2 for Brotli security fix by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1823
    * Reduce App Insights telemetry: throttle Extension socket exceptions, drop duplicate NodeCoreCapacity by @rashmichandrashekar in https://github.com/microsoft/Docker-Provider/pull/1799
    * chore(deps): upgrade golang.org/x/net to v0.61.0 by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1821
    * fix: configure Application Insights telemetry for Delos cloud by @rashmichandrashekar in https://github.com/microsoft/Docker-Provider/pull/1816
    * fix(linux): remediate Fluentd and resolv vulnerabilities by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1820
    * Upgrade telegraf-agent to 1.40.3 by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1818
    * (fix) harden placeholder handling in custom prometheus config generation by @sarahpeiffer in https://github.com/microsoft/Docker-Provider/pull/1817
    * fix: Refresh Windows runtime dependencies by @gracewehner in https://github.com/microsoft/Docker-Provider/pull/1814
    * fix: quote config map values written into generated shell files by @gracewehner in https://github.com/microsoft/Docker-Provider/pull/1794
    * Gangams/oci msi geneva fix by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1805

- Infra
    * Add parameter files for AKS application monitoring templates by @tokaplan in https://github.com/microsoft/Docker-Provider/pull/1827
    * Remove obsolete application monitoring AFEC registration by @tokaplan in https://github.com/microsoft/Docker-Provider/pull/1815
    * fix: remove unapproved image references from test and examples by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1819
    * docs: fill 3.9.1 image tag and Azure Linux version in release notes by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1813
    * Add AKS application monitoring ARM and Bicep templates by @tokaplan in https://github.com/microsoft/Docker-Provider/pull/1812

### 10/23/2026 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.9.1-ci-prod-10-25-2026-46052686 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.9.1-ci-prod-10-25-2026-46052686 (windows)
- Linux
  - [azurelinux 3.0.20260923](https://github.com/microsoft/azurelinux/releases/tag/3.0.20260923-3.0)
  - Golang - 1.27.3
  - Ruby - arm64 - 3.3.5-7, x86_64 - 3.3.10
  - MDSD - 1.42.0
  - Telegraf - 1.40.2
  - Fluent-bit - 5.1.2
  - Fluentd - 1.19.3
- Windows
  - Golang - 1.27.3
  - Ruby - 3.1.1
  - Windows AMA - 47.7.1
  - Telegraf - 1.40.1
  - Fluent-bit - 5.0.3
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Common (Linux + Windows)
    * fix(security): distrust compromised eMudhra CAs in Windows image; bump Go to 1.27.3 by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1808

- Infra
    * docs: fill 3.9.0 image tag and Azure Linux version in release notes by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1798

### 10/07/2026 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.9.0-ci-prod-10-07-2026-cd634797 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.9.0-ci-prod-10-07-2026-cd634797 (windows)
- Linux
  - [azurelinux 3.0.20260923](https://github.com/microsoft/azurelinux/releases/tag/3.0.20260923-3.0)
  - Golang - 1.27.0
  - Ruby - arm64 - 3.3.5-7, x86_64 - 3.3.10
  - MDSD - 1.42.0
  - Telegraf - 1.40.1
  - Fluent-bit - 5.0.4
  - Fluentd - 1.19.3
- Windows
  - Golang - 1.27.0
  - Ruby - 3.1.1
  - Windows AMA - 47.7.1
  - Telegraf - 1.40.1
  - Fluent-bit - 5.0.3
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Common (Linux + Windows)
    * fix: remove inline comment corrupting Ignore_Older and improve networkflow error logging by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1793
    * Fix Telegraf options removed in 1.40 on Linux and Windows (fieldpass -> fieldinclude, pid_tag -> tag_with) by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1764
    * Prevent shell injection in ConfigMap-derived environment settings by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1790
    * fix(windows): start telegraf on Windows Server 2025 hosts by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1782
    * Upgrade telegraf-agent to 1.40.1 by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1789
    * Upgrade Windows Telegraf to 1.40.0 by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1785

- Infra
    * Update backdoor-deployment skill to use the in-repo chart by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1795
    * [tests] validate agent version telemetry & heartbeat by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1786
    * fix(test): allow all-nodes log generator on Windows 2025 by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1791
    * Add rollbackVersion option and default releaseTrain to stable in Ev2 SDP pipelines by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1781
    * ci: emit Azure Linux base image version in build summary by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1780
    * docs: update release notes for 3.7.0 and 3.8.0 by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1779

### 09/03/2026 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.8.0-ci-prod-09-03-2026-fd42f68c (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.8.0-ci-prod-09-03-2026-fd42f68c (windows)
- Linux
  - [azurelinux 3.0.20260809](https://github.com/microsoft/azurelinux/releases/tag/3.0.20260809-3.0)
  - Golang - 1.27.0
  - Ruby - arm64 - 3.3.5-7, x86_64 - 3.3.10
  - MDSD - 1.42.0
  - Telegraf - 1.39.3
  - Fluent-bit - 5.0.4
  - Fluentd - 1.19.3
- Windows
  - Golang - 1.27.0
  - Ruby - 3.1.1
  - Windows AMA - 47.7.1
  - Telegraf - 1.24.2
  - Fluent-bit - 5.0.3
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Common (Linux + Windows)
    * fix: restore Linux Go plugin telemetry and outbound TLS (godebug tlsmlkem=0) by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1778

### 08/28/2026 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.7.0-ci-prod-08-28-2026-925ade3d (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.7.0-ci-prod-08-28-2026-925ade3d (windows)
- Linux
  - [azurelinux 3.0.20260809](https://github.com/microsoft/azurelinux/releases/tag/3.0.20260809-3.0)
  - Golang - 1.27.0
  - Ruby - arm64 - 3.3.5-7, x86_64 - 3.3.10
  - MDSD - 1.42.0
  - Telegraf - 1.39.3
  - Fluent-bit - 5.0.4
  - Fluentd - 1.19.3
- Windows
  - Golang - 1.27.0
  - Ruby - 3.1.1
  - Windows AMA - 47.7.1
  - Telegraf - 1.24.2
  - Fluent-bit - 5.0.3
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Common (Linux + Windows)
    * Harden Geneva configmap handling by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1771
    * Harden config map value handling in custom prometheus config generation by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1766
    * Fix extension chart for FF & MC by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1765
    * chore(deps): Upgrade Go to 1.26.6 and update dependencies by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1763
    * chore(deps): Upgrade Go to 1.26.6 and update dependencies by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1767
    * chore(deps): Upgrade Go to 1.26.7 and update dependencies by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1768
    * chore(deps): Upgrade Go to 1.27.0 and update dependencies by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1770
    * chore(deps): Upgrade Go to 1.27.0 and update dependencies by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1773
    * Upgrade telegraf-agent to 1.39.3 by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1760

- Infra
    * simplify ama-logs release process by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1744
    * Fix flaky arm64 multi-arch build: register binfmt with current QEMU by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1762
    * Route NuGet restore through CFS feed (SR21 CFSClean) by @bragi92 in https://github.com/microsoft/Docker-Provider/pull/1756
    * Add special clouds to ev2 rollout by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1772

### 07/28/2026 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.6.0 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.6.0 (windows)
- Linux
  - [azurelinux 3.0.20260712](https://github.com/microsoft/azurelinux/releases/tag/3.0.20260712-3.0)
  - Golang - 1.26.5
  - Ruby - arm64 - 3.3.5-7, x86_64 - 3.3.10
  - MDSD - 1.42.0
  - Telegraf - 1.39.1
  - Fluent-bit - 5.0.4
  - Fluentd - 1.19.3
- Windows
  - Golang - 1.26.5
  - Ruby - 3.1.1
  - Windows AMA - 47.7.1
  - Telegraf - 1.24.2
  - Fluent-bit - 5.0.3
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Common (Linux + Windows)
    * OTLP GRPC support by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1711

### 07/21/2026 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.5.0 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.5.0 (windows)
- Linux
  - [azurelinux 3.0.20260706](https://github.com/microsoft/azurelinux/releases/tag/3.0.20260706-3.0)
  - Golang - 1.26.5
  - Ruby - arm64 - 3.3.5-7, x86_64 - 3.3.10
  - MDSD - 1.40.3
  - Telegraf - 1.39.1
  - Fluent-bit - 5.0.4
  - Fluentd - 1.19.3
- Windows
  - Golang - 1.26.5
  - Ruby - 3.1.1
  - Windows AMA - 47.7.1
  - Telegraf - 1.24.2
  - Fluent-bit - 5.0.3
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Common (Linux + Windows)
    * 3.5.0 CVE fixes by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1728
    * fix(ci): install openssl-devel on arm64 for fluentd openssl gem build by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1740
    * fix(agent): prevent panic in parseImageDetails for digest-pinned images by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1723
    * Emit multiline telemetry from DaemonSet heartbeat by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1672
    * chore(deps): Upgrade Go to 1.26.3 and update dependencies by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1697
    * Revert "chore(deps): Upgrade Go to 1.26.3 and update dependencies (#1697)" by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1702
    * chore(deps): Upgrade Go to 1.26.4 and update dependencies by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1707
    * chore(deps): Upgrade Go to 1.26.4 and update dependencies by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1710
    * chore(deps): Upgrade Go to 1.26.4 and update dependencies by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1712
    * chore(deps): Upgrade Go to 1.26.4 and update dependencies by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1722
    * chore(deps): Upgrade Go to 1.26.4 and update dependencies by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1724
    * chore(deps): Upgrade Go to 1.26.4 and update dependencies by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1731
    * chore(deps): Upgrade Go to 1.26.4 and update dependencies by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1732
    * chore(deps): Upgrade Go to 1.26.5 and update dependencies by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1733
    * Upgrade telegraf-agent to 1.39.0 by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1713
    * Upgrade telegraf-agent to 1.39.1 by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1725

- Infra
    * Toggle File Name Fixes by @NicAtMS in https://github.com/microsoft/Docker-Provider/pull/1691
    * Sync CI toggles by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1708
    * Cleanup toggles for CI by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1743
    * clean up trivyignore by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1695
    * Arc release pipelines SDP migration by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1689
    * fix(ci): stamp unique Ev2 buildver.txt per build to prevent chart freeze by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1704
    * add canary in arc prod release pipeline by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1715
    * Fix for extension dropped config issue & revert canary release PR by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1718
    * feat(ci): re-add Arc canary stages to prod release pipeline by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1720
    * Release 3.4.1 chart by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1719
    * revert 3.4.1 chart changes by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1734
    * fix(ci): gate Stage_3 deploy on MCR image availability instead of Stage_2 completion by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1727
    * fix(ci): switch e2e helm deploy to merged azuremonitor-containerinsights chart by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1726
    * fix(ci): set Azure.Cluster.ResourceId in e2e helm deploy so AKS workloads render by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1738
    * managed ev2 pipeline for logs by @rashmichandrashekar in https://github.com/microsoft/Docker-Provider/pull/1745

### 05/28/2026 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.4.0 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.4.0 (windows)
- Linux
  - [azurelinux 3.0.20260517](https://github.com/microsoft/azurelinux/releases/tag/3.0.20260517-3.0)
  - Golang - 1.26.3
  - Ruby - arm64 - 3.3.5-7, x86_64 - 3.3.10
  - MDSD - 1.40.3
  - Telegraf - 1.38.4
  - Fluent-bit - 5.0.4
  - Fluentd - 1.16.3
- Windows
  - Golang - 1.26.3
  - Ruby - 3.1.1
  - Windows AMA - 47.7.1
  - Telegraf - 1.24.2
  - Fluent-bit - 5.0.3
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Common (Linux + Windows)
    * Fix CVE-2026-41316: upgrade erb gem to 4.0.3.1 in ama-logs Linux image by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1692
    * Fix CVE-2026-45363: upgrade jwt gem to 3.2.0 by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1693
    * chore(deps): Upgrade Go to 1.26.3 and update dependencies by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1676
    * chore(deps): Upgrade Go to 1.26.3 and update dependencies by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1690
    * chore(deps): Upgrade Go to 1.26.3 and update dependencies by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1694
    * chore(deps): Upgrade Go to 1.26.3 and update dependencies by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1696
    * Upgrade telegraf-agent to 1.38.3 by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1670
    * Upgrade telegraf-agent to 1.38.4 by @azure-monitor-assistant in https://github.com/microsoft/Docker-Provider/pull/1685
    * Upgrade fluent-bit (Linux 5.0.4, Windows 5.0.3) by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1671
    * fix: fluentd procstat pattern by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1662

- Infra
    * Fix Windows multiline test yamls by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1686
    * Migrate release pipeline to SDP by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1681
    * Update pipeline for merged chart integration by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1682
    * fix(helm): coerce OmsAgent.isUsingAADAuth to a boolean by @rashmichandrashekar in https://github.com/microsoft/Docker-Provider/pull/1679
    * fix: add --force-conflicts to helm deploy to resolve server-side apply ownership conflicts by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1667
    * ci: auto-trigger build pipeline for robot upgrade branches by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1688
    * chore: Add automated Go version upgrade workflow by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1665
    * Add automated telegraf-agent upgrade workflow by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1652
    * fix(ci): use variable reference for AllNodesClientId in e2e test stage by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1683
    * Update OmsAgent.ImageTagLinux Toggle Document by @NicAtMS in https://github.com/microsoft/Docker-Provider/pull/1684
    * Add multiline-validation skill by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1687
    * add e2e tests to all nodes clusters by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1677
    * remove deployment verification by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1678
    * pipelines: add ci-logs-dev-aks-all-nodes deploy job by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1666

### 04/22/2026 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.3.0 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.3.0 (windows)
- Linux
  - [azurelinux 3.0.20260204](https://github.com/microsoft/azurelinux/releases/tag/3.0.20260401-3.0)
  - Golang - 1.26.2
  - Ruby - arm64 - 3.3.5-7, x86_64 - 3.3.10
  - MDSD - 1.40.3
  - Telegraf - 1.38.2
  - Fluent-bit - 4.0.14
  - Fluentd - 1.16.3
- Windows
  - Golang - 1.26.2
  - Ruby - 3.1.1
  - Windows AMA - 47.7.1
  - Telegraf - 1.24.2
  - Fluent-bit - 4.0.3
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Common (Linux + Windows)
    * 3.1.36 - CVE fixes by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1631
    * Fix Telegraf Env Handling issue by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1645
    * Add nodes/pods based on k8s version by @rashmichandrashekar in https://github.com/microsoft/Docker-Provider/pull/1609

- Infra
    * let trivy fail when cves are detected by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1591
    * let ginkgo-e2e decide gotoolchain version by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1610
    * ama-logs deployment and test in dev clusters by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1625
    * Ignore unfixed telegraf cves for 3.1.36 by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1637
    * collect ama-logs process metrics through telegraf by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1629
    * guard image deploy to prod clusters by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1638
    * fix: update testkube MongoDB image tag from 8.0.15 to 8.2.5 by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1641
    * add stub pipeline YAML for configmap testing by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1642
    * fix: schedule testkube MongoDB on non-FIPS nodes by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1639
    * disable trivyscan failure by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1644
    * add test clusters by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1635    
    * Add retry logic for gem install to handle QEMU arm64 segfaults by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1648
    * fix ama-logs-windows time issue by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1647
    * enable networkflowlogs through helm chart by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1649
    * add dev cluster for configmap testing by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1651
    * Store all Current Toggle Documents for Logs by @NicAtMS in https://github.com/microsoft/Docker-Provider/pull/1630
    * auto k8s version detect by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1654

### 02/25/2026 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.35 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.35 (windows)
- Linux
  - [azurelinux 3.0.20260204](https://github.com/microsoft/azurelinux/releases/tag/3.0.20260204-3.0)
  - Golang - 1.25.7
  - Ruby - arm64 - 3.3.5-7, x86_64 - 3.3.10
  - MDSD - 1.37.0
  - Telegraf - 1.37.1
  - Fluent-bit - 4.0.14
  - Fluentd - 1.16.3
- Windows
  - Golang - 1.25.7
  - Ruby - 3.1.1
  - Windows AMA - 46.31.3
  - Telegraf - 1.24.2
  - Fluent-bit - 4.0.3
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Common
  * Zane/deploy to prod helm by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1602
  * update ai key and endpoint for bleu by @rashmichandrashekar in https://github.com/microsoft/Docker-Provider/pull/1604
  * Longw/3.1.35 address vulnerabilties by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1605

### 02/02/2026 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.34 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.34 (windows)
- Linux
  - [azurelinux 3.0.20260107](https://github.com/microsoft/azurelinux/releases/tag/3.0.20260107-3.0)
  - Golang - 1.25.5
  - Ruby - arm64 - 3.3.5, x86_64 - 3.3.8
  - MDSD - 1.37.0
  - Telegraf - 1.37.0   
  - Fluent-bit - 4.0.14
  - Fluentd - 1.16.3
- Windows
  - Golang - 1.25.5
  - Ruby - 3.1.1
  - Windows AMA - 46.31.3
  - Telegraf - 1.24.2
  - Fluent-bit - 4.0.3
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Linux
  * bug fix by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1593
  * 3.1.32 CVE fixes by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1596
  * Cosmic replicaset Kubernetes API client large scale issue by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1590
  * Fluent bit 4.0.14 by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1601

- Common
  * fix: bleu cloud name is azurebleucloud by @gracewehner in https://github.com/microsoft/Docker-Provider/pull/1598
  * Update mapping logic from extensions to aggregate by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1585
  * Fix testkube mongodb issue by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1584
  * Testkube workflow migration by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1589
  * Introducing appmonitoring release by @tokaplan in https://github.com/microsoft/Docker-Provider/pull/1597
  * Fix release pipeline by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1599
  * Revert "Introducing appmonitoring release" by @tokaplan in https://github.com/microsoft/Docker-Provider/pull/1600

### 11/25/2025 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.32 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.32 (windows)
- Linux
  - [azurelinux 3.0.20251106](https://github.com/microsoft/azurelinux/releases/tag/3.0.20251106-3.0)
  - Golang - 1.24.10
  - Ruby - arm64 - 3.3.5, x86_64 - 3.3.8
  - MDSD - 1.37.0
  - Telegraf - 1.36.4   
  - Fluent-bit - 4.0.9
  - Fluentd - 1.16.3
- Windows
  - Golang - 1.24.10
  - Ruby - 3.1.1
  - Windows AMA - 46.31.3
  - Telegraf - 1.24.2
  - Fluent-bit - 4.0.3
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Linux
  * fix k8s events DCR filter bug by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1577
  * networkflow strean rename by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1570
- Windows
  * swallow gcc14 error of implicit func declaration by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1563
  * update dotnet8 by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1565
- Common
  * Fix FIC Auth support issues by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1547
  * Fix arc prod pipeline timeout issue by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1564
  * Fix CVEs and handle intermittent errors in Ginkgo tests by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1556
  * change branch name by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1571
  * 3.1.31 CVEs fixes @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1572

### 10/28/2025 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.31 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.31 (windows)
- Linux
  - [azurelinux 3.0.20250910](https://github.com/microsoft/azurelinux/releases/tag/3.0.20250910-3.0)
  - Golang - 1.24.6
  - Ruby - arm64 - 3.3.5, x86_64 - 3.3.8
  - MDSD - 1.37.0
  - Telegraf - 1.36.1   
  - Fluent-bit - 4.0.9
  - Fluentd - 1.16.3
- Windows
  - Golang - 1.24.6
  - Ruby - 3.1.1
  - Windows AMA - 46.31.3
  - Telegraf - 1.24.2
  - Fluent-bit - 4.0.3
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Linux
  * Exclude AMACoreAgent connect logs when OTLP is disabled by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1542
  * Gangams/workload identity geneva by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1543
  * OTLP optimize telemetry by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1545
  * Upgrade Fluent Bit to 4.0.9 (cloudnative build), add missing dependencies and update container library copies by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1535
  * Adding change for networkflow logs new stream by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1551
- Windows
  * N/A
- Common
  * Added FIC auth support for Arc extension testing by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1539
  * Updated Conf test image by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1540
  * TAF pipeline fix by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1541
  * add deprecation note for helm chart by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1546

### 10/06/2025 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.30 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.30 (windows)
- Linux
  - [azurelinux 3.0.20250910](https://github.com/microsoft/azurelinux/releases/tag/3.0.20250910-3.0)
  - Golang - 1.24.6
  - Ruby - arm64 - 3.3.5, x86_64 - 3.3.8
  - MDSD - 1.37.0
  - Telegraf - 1.36.1
  - Fluent-bit - 3.1.9
  - Fluentd - 1.16.3
- Windows
  - Golang - 1.24.6
  - Ruby - 3.1.1
  - Windows AMA - 46.31.3
  - Telegraf - 1.24.2
  - Fluent-bit - 4.0.3
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Linux
  * Cert mount fix for AGC by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1518
  * Enabled OTel logs and traces support by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1527
  * CVEs Fix by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1526
  * fix amaca liveness probe issue in high scale mode by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1530
- Windows
  * N/A
- Common
  * Remove custom metrics tests from conformance tests by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1528
  * Longw/arc openshift by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1511

### 09/09/2025 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.29 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.29 (windows)
- Linux
  - [azurelinux 3.0.20250822](https://github.com/microsoft/azurelinux/releases/tag/3.0.20250822-3.0)
  - Golang - 1.23.8
  - Ruby - arm64 - 3.3.5, x86_64 - 3.3.8
  - MDSD - 1.35.7
  - Telegraf - 1.34.3
  - Fluent-bit - 3.1.9
  - Fluentd - 1.16.3
- Windows
  - Golang - 1.23.8
  - Ruby - 3.1.1
  - Windows AMA - 46.31.3
  - Telegraf - 1.24.2
  - Fluent-bit - 4.0.3
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
> Note: There are no changes to either Linux or Windows agent other than base image version update.
- Linux
  * N/A
- Windows
  * N/A
- Common
  * Fix release pipeline nodepool issue in https://github.com/microsoft/Docker-Provider/pull/1522
  * Bash script to migrate for customers to migrate from legacy to msi in https://github.com/microsoft/Docker-Provider/pull/1517
  * Add private link support for high log scale onboarding methods - Policy, ARM templates, Bicep and Terraform in  https://github.com/microsoft/Docker-Provider/pull/1512
  * ARM templates for multi-tenancy for Arc for Kubernetes - https://github.com/microsoft/Docker-Provider/pull/1506/files
  * Terraform templates for multi-tenancy for AKS - https://github.com/microsoft/Docker-Provider/pull/1505

### 07/11/2025 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.28 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.28 (windows)
- Linux
  - [azurelinux 3.0.20250702](https://github.com/microsoft/azurelinux/releases/tag/3.0.20250702-3.0)
  - Golang - 1.23.8
  - Ruby - arm64 - 3.3.5, x86_64 - 3.3.8
  - MDSD - 1.35.7
  - Telegraf - 1.34.3
  - Fluent-bit - 3.1.9
  - Fluentd - 1.16.3
- Windows
  - Golang - 1.23.8
  - Ruby - 3.1.1
  - Windows AMA - 46.31.3
  - Telegraf - 1.24.2
  - Fluent-bit - 4.0.3
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Note
  * Additional network metrics bytes_sent, bytes_recv, err_in and error_out collected for loopback interface to InsightsMetrics in the previous release is reverted back in this release.
- Linux
  * Mariner 3 upgrade by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1439
  * Filter out loopback metrics by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1444
  * Update QoS dashboard json templates by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1465
  * CVE 202543857: uninstall net-imap gem by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1480
  * mdsd version upgrade 1.35.7 by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1492

- Windows
  * fix fluentd startup failure in legacy cluster and guardian check ignore by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1467
  * Upgraded fluent-bit for windows with latest version by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1479
  * Zane/win ama agent 46.31.3 by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1493
  * Fix AMCS endpoint by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1501
  * AMCS bug fix for Geneva by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1503

- Azure Arc K8s Extension
  * Disable custom metrics for Arc by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1481
  * Add high logs scale support for ARC by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1491

- Common
  * Fix geneva resource optimization by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1447
  * Update script version for kind cluster by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1451
  * Test Automation Framework improvements by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1449
  * Update conformnace test by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1452
  * Longw/update arc pipeline by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1461
  * TAF: Check errors in process files by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1460
  * Zane/guardian fix by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1482
  * rename gdnsuppress by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1484
  * Longw/high scale and networkflow logs Bicep templates by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1470
  * remove manual suppression by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1486
  * Auto-generated baselines by 1ES Pipeline Templates by @microsoft-github-policy-service in https://github.com/microsoft/Docker-Provider/pull/1446
  * inject images to default component detection used by 1ES by @zanejohnson-azure in https://github.com/microsoft/Docker-Provider/pull/1490
  * Gangams/bleu updates by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1477
  * Longw/high scale terraform by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1488
  * geneva identity by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1489
  * Longw/containerlogv2 telemetry dcr by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1487
  * fix endpoint name for bleu by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1496
  * Longw/high scale policy by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1497
  * Longw/networkflow testkube by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1499
  * Longw/multi tenant templates by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1502

### 05/08/2025 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.27 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.27 (windows)
- Linux
  - [cbl-mariner 2.0.20250429](https://github.com/microsoft/azurelinux/releases/tag/2.0.20250429-2.0)
  - Golang - 1.23.8
  - Ruby - 3.1.3
  - MDSD - 1.35.1
  - Telegraf - 1.34.3
  - Fluent-bit - 3.0.6
  - Fluentd - 1.16.3
- Windows
  - Golang - 1.23.8
  - Ruby - 3.1.1
  - Windows AMA - 46.17.2
  - Telegraf - 1.24.2
  - Fluent-bit - 3.0.6
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Note
  * Due to Telegraf version upgrade @suyadav1 https://github.com/microsoft/Docker-Provider/pull/1420, network metrics bytes_sent, bytes_recv, err_in and error_out are collected for loopback interface and ingested to InsightsMetrics.
- Common
  * Fix CVEs though updating go packages and ruby gem @wanlonghenry https://github.com/microsoft/Docker-Provider/pull/1414
  * Update managed cluster api versions @wanlonghenry https://github.com/microsoft/Docker-Provider/pull/1419
  * Fixed token refresh issue @suyadav1 https://github.com/microsoft/Docker-Provider/pull/1409
  * add a note that local computer build is broken in README @zanejohnson-azure https://github.com/microsoft/Docker-Provider/pull/1401
  * Added Readme for test folder @suyadav1 https://github.com/microsoft/Docker-Provider/pull/1399
  * governed release yaml arc @wanlonghenry https://github.com/microsoft/Docker-Provider/pull/1392
  * Test automation framework: pull testkube images from MCR @suyadav1 https://github.com/microsoft/Docker-Provider/pull/1382
  * Add converted governed release for arc canary @wanlonghenry https://github.com/microsoft/Docker-Provider/pull/1386
  * Updated Readme for conformance image @suyadav1 https://github.com/microsoft/Docker-Provider/pull/1381
  * Fixed containerInventory image issue for guid image @suyadav1 https://github.com/microsoft/Docker-Provider/pull/1374
  * Updated conformance test image @suyadav1 https://github.com/microsoft/Docker-Provider/pull/1377
  * fix conformance test @wanlonghenry https://github.com/microsoft/Docker-Provider/pull/1350
  * Test automation: added tests for LA data flow @suyadav1 https://github.com/microsoft/Docker-Provider/pull/1366
  * multi-tenancy public preview configmap updates @ganga1980 https://github.com/microsoft/Docker-Provider/pull/1367
  * Migrate esrp from corp to ame by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1438
  * Migrate merged build pipeline to governed pipeline template  by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1442
  * Governed release yamls migration by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1448
- Linux
  * Update ARM template parameter check for enableRetinaNetworkFlags @wanlonghenry https://github.com/microsoft/Docker-Provider/pull/1421
  * retina networkflow logs @wanlonghenry https://github.com/microsoft/Docker-Provider/pull/1372
  * Upgrade Telegraf 1.34.3 by@suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1434
  * Upgrade Telegraf version to latest dalec build @suyadav1 https://github.com/microsoft/Docker-Provider/pull/1420
  * azure mdsd 1.35.1 update @ganga1980 https://github.com/microsoft/Docker-Provider/pull/1415
  * Fix build pipeline where it is broken for ARM64 Build @wanlonghenry https://github.com/microsoft/Docker-Provider/pull/1387
- Windows
  * Windows build fix for gcc issue @suyadav1 https://github.com/microsoft/Docker-Provider/pull/1416
  * Fix bug as we now introduced AZMON_WINDOWS_FLUENT_BIT_ENABLED @wanlonghenry https://github.com/microsoft/Docker-Provider/pull/1379

### 03/10/2025 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.26 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.26 (windows)
- Linux
  - [cbl-mariner 2.0.20250207](https://github.com/microsoft/azurelinux/releases/tag/2.0.20250207-2.0)
  - Golang - 1.23.5
  - Ruby - 3.1.3
  - MDSD - 1.31.4
  - Telegraf - 1.29.4-10
  - Fluent-bit - 3.0.6
  - Fluentd - 1.16.3
- Windows
  - Golang - 1.23.5
  - Ruby - 3.1.1
  - Windows AMA - 46.17.2
  - Telegraf - 1.24.2
  - Fluent-bit - 3.0.6
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Common
  * Added test framework build pipeline by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1346
  * Gangams/multi tenancy private preview customer feedback implementation by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1343
  * Fix conformance test version conflict with AutoUpgradeMinorVersion by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1349
  * Tests for containerstatus and livenssprobe by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1347
  * update golang version to fix CVEs related stdlib  by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1360
  * Updated source branch for test automation by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1365
- Linux
  * fluent-bit-upgrade-3.0.6 for linux by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1356
  * remove java db dependency for trivy by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1361
- Windows
  * Windows build fix by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1364

### 01/21/2025 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.25 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.25 (windows)
- Linux
  - [cbl-mariner 2.0.20241230](https://github.com/microsoft/azurelinux/releases/tag/2.0.20241230-2.0)
  - Golang - 1.22.5
  - Ruby - 3.1.3
  - MDSD - 1.31.4
  - Telegraf - 1.29.4-10
  - Fluent-bit - 2.2.3
  - Fluentd - 1.16.3
- Windows
  - Golang - 1.22.5
  - Ruby - 3.1.1
  - Windows AMA - 46.17.2
  - Telegraf - 1.24.2
  - Fluent-bit - 3.0.6
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Common
  * Handle empty agent config in Go client and fix build failures by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1338
  * Fix for ImageId and Repository empty in Container Inventory by @suyadav1 in https://github.com/microsoft/Docker-Provider/pull/1339
- Linux
  * Longw/Fix CVEs for linux vulnerabilities by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1340
- Windows
  * use windows ama only msi and non geneva mode for insights metrics by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1337
  * Longw/remove win rexml by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1341

### 10/07/2024 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.24 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.24 (windows)
- Linux
  - [CBL-Mariner 2.0.20240829](https://github.com/microsoft/azurelinux/releases/tag/2.0.20240829-2.0)
  - Golang - 1.22.5
  - Ruby - 3.1.3
  - MDSD - 1.31.4
  - Telegraf - 1.29.4-8
  - Fluent-bit - 2.2.3
  - Fluentd - 1.16.3
- Windows
  - Golang - 1.22.5
  - Ruby - 3.1.1
  - Windows AMA - 46.17.2
  - Telegraf - 1.24.2
  - Fluent-bit - 3.0.6
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
  * Enable telegraf livenessprobe for linux by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1299
  * Contianer insights 3.1.23 release charts update and release notes by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1300
  * Fix upgrade go version 1.22.5 by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1302
  * Bump github.com/docker/docker from 24.0.9+incompatible to 25.0.6+incompatible in /source/plugins/go/input by @dependabot in https://github.com/microsoft/Docker-Provider/pull/1303
  * strip debug symbols to reduce binary size by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1298
  * cm update for high log scale by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1304
  * Add chart change for linux Telegraf livenessprobe change by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1306
  * bump aks arm api version for addon enablement by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1307
  * Add telemetry for checking Telegraf running status when enabled by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1310
  * Add update-ca-trust command by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1314
  * Fix resource optimization bug by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1317
  * Gangams/logs multi tenancy with service by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1309
  * fix gh issue by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1319
  * Fix windows ama toggles default bug by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1320
  * Remove ruby webrick package for vulnerability by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1322
  * Gangams/graceful shutdown by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1321
  * fix windows perf telemetry bug by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1323
  * remove fluentd dependency by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1324
  * Update telegraf sign copy by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1325
  * increase retry limit by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1327
  * optimize agent telemetry by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1329
  * Gangams/multi tenancy add advanced_mode_enabled option in the configmap  by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1328
  * Gangams/update ca trust by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1330
  * Gangams/fix panic by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1331

### 07/29/2024 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.23 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.23 (windows)
- Linux
  - [CBL-Mariner 2.0.20240628](https://github.com/microsoft/azurelinux/releases/tag/2.0.20240628-2.0)
  - Golang - 1.22.5
  - Ruby - 3.1.3
  - MDSD - 1.31.4
  - Telegraf - 1.29.4
  - Fluent-bit - 2.2.3
  - Fluentd - 1.16.3
- Windows
  - Golang - 1.22.5
  - Ruby - 3.1.1
  - Windows AMA - 46.17.2
  - Telegraf - 1.24.2
  - Fluent-bit - 3.0.6
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
- Common
  * Gangams/bugfix-high-log-scale-mode by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1284
  * Gangams/conformance tests mi migration by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1286
  * add shieldGuard changes by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1287
  * User/amagraw/display image id in build summary by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1289
  * set golang to 1.22.5 by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1288
  * remove adal go package and disable ADX log route by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1294
  * wrap into string by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1295

### 06/26/2024 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.22 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.22 (windows)
- Linux
  - [CBL-Mariner 2.0.20240425](https://github.com/microsoft/azurelinux/releases/tag/2.0.20240425-2.0)
  - Golang - 1.20.14
  - Ruby - 3.1.3
  - MDSD - 1.31.4
  - Telegraf - 1.29.4
  - Fluent-bit - 2.2.3
  - Fluentd - 1.16.3
- Windows
  - Golang - 1.20.14
  - Ruby - 3.1.1
  - Windows AMA - 46.17.2
  - Telegraf - 1.24.2
  - Fluent-bit - 3.0.6
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
 > Note: Default resource request values on the Windows DaemonSet container have been changed: CPU request has been changed from 500m to 100m, and memory request has been changed from 700Mi to 150Mi.
- Common
  * Longw/metadata e2e test by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1266
  * Gangams/improve release notes by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1272
  * Add life cycle metadata to container insights dev images by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1241
  * Longw/esrp change service connection by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1274
  * Skip lifecycle annotation attach for PR by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1279
  * Bump github.com/Azure/azure-sdk-for-go/sdk/azidentity by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1281
- Linux
  * update e2e test image by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1280
  * enable syslog collection for cosmic by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1282
  * MDSD minor version update for log loss fix in high log scale mode by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1283
- Windows
  * update fluent-bit on windows to 3.0.6 by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1275

### 05/31/2024 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.21 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.21 (windows)
- Linux
  - [CBL-Mariner 2.0.20240425](https://github.com/microsoft/azurelinux/releases/tag/2.0.20240425-2.0)
  - Golang - 1.20.14
  - Ruby - 3.1.3
  - MDSD - 1.31.1
  - Telegraf - 1.29.4
  - Fluent-bit - 2.2.3
  - Fluentd - 1.16.3
- Windows
  - Golang - 1.20.14
  - Ruby - 3.1.1
  - Windows AMA - 46.17.2
  - Telegraf - 1.24.2
  - Fluent-bit - 2.0.14
  - Fluentd - 1.16.3
##### Code change log
## What's Changed
 > Note: Default resource limits on the Linux DaemonSet container have been increased: CPU limit has been raised from 500m to 3 cores, and memory limit has been increased from 750Mi to 2.5GB to support high log scale collection.
- Common
  * Add scan tools to the build pipeline by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1237
  * streamline input plugin code. by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1238
  * Telemetry optimization: adding addon token adapter traces as metrics by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1231
  * Update ai instrumentation key for USNAT/USSEC by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1239
  * apply resourceTags on DCE also by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1252
  * Longw/signing payload drop by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1246
  * sync yamls, agent log level to info and remove redundant test http server by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1256
  * update go to 1.20.14 by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1259
  * use managed identity for arc releases by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1263
  * disable custom metrics by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1260
  * Update to use red color for config parsing error messages by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1265
  * Add unit tests for containerlogv2 kubernetesmetadata by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1264
  * Update template for containerlogv2 metadata public preview by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1267
  * Upgrade golang protobuf version by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1258
- Linux
  * Geneva -send windows container inventory and perf with RS by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1233
  * Gangams/logs 50k eps per node by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1235
  * update the ruby packages to remove the vulnerabilities by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1257
  * update telegraf to 1.29.4 for Linux by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1261
  * remove high log scale preview setting by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1262
  * update fluent-bit for security patches by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1269
- Windows
  * Send insights metrics data to AMA by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1250
  * win ama fix: Update the canary mcs endpoint by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1253

### 04/22/2024 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.20 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.20 (windows)
- Linux
  - [CBL-Mariner 2.0.20240403](https://github.com/microsoft/azurelinux/releases/tag/2.0.20240403-2.0)
  - Golang - 1.20.5
  - Ruby - 3.1.3
  - MDSD - 1.29.7
  - Telegraf - 1.28.5
  - Fluent-bit - 2.2.2
  - Fluentd - 1.16.3
- Windows
  - Ruby - 3.1.1
  - Fluent-bit - 2.0.14
  - Telegraf - 1.24.2
  - Fluentd - 1.16.3
  - Windows AMA - 46.9.43
  - Golang - 1.20.5
##### Code change log
## What's Changed
- Common
  * Containerlogv2 Kubernetes Metadata Grafana Dashboard Private Preview by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1218
  * fix bugs by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1230
  * reduce podsChunkSizeMin (#1225) by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1226
  * fix version in Geneva config xml by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1227
- Linux
  * update dcr optimization error messages by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1228
  * update fluent-bit to 2.2.2 in linux by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1229

### 03/29/2024 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.19 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.19 (windows)
##### Current dependencies
- Linux
  - [CBL-Mariner 2.0.20240301](https://github.com/microsoft/azurelinux/releases/tag/2.0.20240301-2.0)
  - Golang - 1.20.5
  - Ruby - 3.1.3
  - MDSD - 1.29.7
  - Telegraf - 1.28.5
  - Fluent-bit - 2.1.10
  - Fluentd - 1.16.3
- Windows
  - Ruby - 3.1.1
  - Fluent-bit - 2.0.14
  - Telegraf - 1.24.2
  - Fluentd - 1.16.3
  - Windows AMA - 46.9.43
  - Golang - 1.20.5
##### Code change log
## What's Changed
- Common
    * Gangams/telemetry cloud specific by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1199
    * Bump github.com/docker/docker from 24.0.6+incompatible to 24.0.7+incompatible in /source/plugins/go/input by @dependabot in https://github.com/microsoft/Docker-Provider/pull/1194
    * Containerlogv2 Metadata and annotations based filtering by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1148
    * Move LOGS_AND_EVENTS_ONLY telemetry to DS by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1212
    * Fix input plugin bugs by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1207
    * collect logs from pods from excluded system ns (#1138) by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1146
    * Enable disable addon test pipeline by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1208
    * Update the pipeline to not trigger for builds by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1214
    * Gangams/add flag to enable service account timebound token by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1213
    * Bump github.com/docker/docker from 24.0.7+incompatible to 24.0.9+incompatible in /source/plugins/go/input by @dependabot in https://github.com/microsoft/Docker-Provider/pull/1209
    * Add telemetry for KubernetesMetadata size by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1216
- Windows
    * Start telegraf only when fluent tcp listener up and running by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1205
    * Solving pipeline bugs for windows ama url variable by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1215

### 03/13/2024 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.18 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.18 (windows)
##### Current dependencies
- Linux
  - [CBL-Mariner 2.0.20240301](https://github.com/microsoft/azurelinux/releases/tag/2.0.20240301-2.0)
  - Golang - 1.20.5
  - Ruby - 3.1.3
  - MDSD - 1.29.7
  - Telegraf - 1.28.5
  - Fluent-bit - 2.1.10
  - Fluentd - 1.16.3
- Windows
  - Ruby - 3.1.1
  - Fluent-bit - 2.0.14
  - Telegraf - 1.24.2
  - Fluentd - 1.16.3
  - Windows AMA - 46.9.43
  - Golang - 1.20.5
##### Code change log
## What's Changed
- Common
    * Build pipeline no disk space by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1170
    * update latest image version in yaml by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1167
    * Gangams/fix gh issue 3999 by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1168
    * Gangams/geneva msi mode bug fix by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1173
    * make multiline filter first in pipeline by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1151
    * fix telegraf config related fixes by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1176
    * update multiline parser config logic by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1180
    * Update .trivyignore by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1187
    * Gangams/expose disable telemetry config option by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1189
    * Updating the out_oms packages and Golang version to 1.21 by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1182
    * Integrating fluent-bit input plugins for Linux/Windows  by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1144
    * fix bugs in fluent-bit input plugins by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1200
    * Update trivyignore by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1203
- Linux
    * Gangams/telegraf update to 1.28.5 by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1159
    * Disable component based on logs profile (#1141) by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1145
    * explicity set LOGS_AND_EVENTS_ONLY by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1177
    * fix bugs for geneva and legacy mode for toggle components by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1174
    * update v2 schema configmap by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1175
    * add syslog option to linux daemonset for Arc by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1179
    * update mdsd for aarch64 patch by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1183
    * suppress errors and do a quiet grep by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1184
    * Upgrade fluentd to 1.16.3 for linux by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1185
    * fix script errors by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1190
    * fix configmap parse error by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1191
    * Gangams/extend arc k8s msi arm templates for ampls by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1192
    * Golang downgrade back to 1.20.5 by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1198
- Windows
    * Longw/fluentd upgrade win by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1193
    * Update the code to take toggle for env vars in windows by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1196
    * Update windows_fluent_bit default to disable by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1201

### 01/31/2024 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.17 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.17 (windows)
##### Release branch: https://github.com/microsoft/Docker-Provider/commits/release-ciprod-3.1.17/
##### Current dependencies
- Linux
  - [CBL-Mariner 2.0.20240123](https://github.com/microsoft/CBL-Mariner/releases/tag/2.0.20240123-2.0)
  - Golang - 1.20.5
  - Ruby - 3.1.3
  - MDSD - 1.29.4
  - Telegraf - 1.27.3
  - Fluent-bit - 2.0.9
  - Fluentd - 1.14.6
- Windows
  - Ruby - 3.1.1
  - Fluent-bit - 2.0.14
  - Telegraf - 1.24.2
  - Fluentd - 1.14.6
  - Windows AMA - 46.9.43
  - Golang - 1.20.5
##### Code change log
## What's Changed
- Common
    * Longw/esrp signing and dynamic scripts refactoring by @wanlonghenry in #1087
    * Add user agent to KubeAPI and CAdvisor clients by @pfrcks in #1108
    * Gangams/dotnet core version update by @ganga1980 in #1110
    * Fix bug by @pfrcks in #1111
    * Update pipeline build image from ubuntu 18 to 20 by @wanlonghenry in #1119
    * Add telegraf enabled/disabled info in TelegrafMetricsSentCount by @jatakiajanvi12 in #1121
    * Telemetry gap: Adding missing heartbeat telemetry by @jatakiajanvi12 in #1129
    * Telemetry optimization - Add K8sAPI and CAdvisorAPI response code telemetry in customMetrics by @jatakiajanvi12 in #1122
    * Telemetry gap: Add PerfMetricsCount and HPACount metrics by @jatakiajanvi12 in #1131
    * Telemetry optimization: Sending mdsd error traces as metrics by @jatakiajanvi12 in #1147
    * Make multiline languages configurable by @pfrcks in #1149
    * Change multiline default config to disable all by @wanlonghenry in #1153
    * Upgrade pipeline ubuntu image version by @wanlonghenry in #1156
- Linux
    * Fix telegraf rs false errors by @pfrcks in #1105
    * Update the fluent-bit plugins and telegraf to version 1.27.3 by @jatakiajanvi12 in #1107
    * Gangams/mdsd update for FIPS and FedRamp compliance by @ganga1980 in #1135
- Windows
    * Send kubemonagent event using windows ama by @jatakiajanvi12 in #1127
    * Removing the exit condition if credentials not provided for proxy in Windows by @jatakiajanvi12 in #1136
    * Removing the certificate creation for geneva non MSI by @jatakiajanvi12 in #1137
    * Fix the geneva logs multi-tenancy regression in legacy mode by @ganga1980 in #1161
- Azure Arc K8s Extension
    * Gangams/fix arc k8s windows custom metrics bug by @ganga1980 in #1118

### 12/08/2023 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.16 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.15 (windows)
##### Release branch: https://github.com/microsoft/Docker-Provider/commits/user/amagraw/3.1.16
##### Commit: https://github.com/microsoft/Docker-Provider/commit/7b7335d94a436b086c8fe2a8c883b865deae3990
##### Current dependencies
- Linux
  - [CBL-Mariner 2.0.20231004](https://github.com/microsoft/CBL-Mariner/releases/tag/2.0.20231004-2.0)
  - Golang - 1.20.5
  - Ruby - 3.1.3
  - MDSD - 1.28.11
  - Telegraf - 1.27.2
  - Fluent-bit - 2.0.9
  - Fluentd - 1.14.6
- Windows
  - Ruby - 3.1.1
  - Fluent-bit - 2.0.14
  - Telegraf - 1.24.2
  - Fluentd - 1.14.6
  - Windows AMA - 46.9.43
  - Golang - 1.20.5
##### Code change log
## What's Changed
- Linux
    * Update mdsd to 1.28.11 by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1106
- Azure Arc K8s Extension
    * Change mcr path in mooncake cloud to public mcr by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1132

### 10/25/2023 - HOTFIX
##### ARC Version - 3.1.15.1
##### Commit: https://github.com/microsoft/Docker-Provider/commit/fac0c9381f52009bafbcb6fcae52165073e63035
##### Code change log
## What's Changed
* Revert token changes for arc due to Telegraf bug by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1101

### 10/13/2023 -
##### Version microsoft/oms:3.1.15 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.15 (linux)
##### Version microsoft/oms:win-3.1.15 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.15 (windows)
##### Current dependencies
- Linux
  - [CBL-Mariner 2.0.20230924](https://github.com/microsoft/CBL-Mariner/releases/tag/2.0.20230924-2.0)
  - Golang - 1.20.5
  - Ruby - 3.1.3
  - MDSD - 1.27.4
  - Telegraf - 1.27.2
  - Fluent-bit - 2.0.9
  - Fluentd - 1.14.6
- Windows
  - Ruby - 3.1.1
  - Fluent-bit - 2.0.14
  - Telegraf - 1.24.2
  - Fluentd - 1.14.6
  - Windows AMA - 46.9.43
  - Golang - 1.20.5
##### Code change log
## What's Changed
- Linux
  * use omfwd for syslog and update mdsd to 1.27.4 by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1093
  * syslog fix mounting bug by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1095
- Windows
  * Windows AMA <> Container Log/LogV2 integration by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1071
  * Add tailing of the MonAgentHost logs by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1094
- Common
  * Telemetry optimization: Removing the exception writing to AppInsights telemetry by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1092
  * Update multiline comments in configmap by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1097

### 10/04/2023 -
##### Version microsoft/oms:3.1.14 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.14 (linux)
##### Version microsoft/oms:win-3.1.14 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.14 (windows)
##### Current dependencies
- Linux
  - [CBL-Mariner 2.0.20230630](https://github.com/microsoft/CBL-Mariner/releases/tag/2.0.20230805-2.0)
  - Golang - 1.20.5
  - Ruby - 3.1.3
  - MDSD - 1.26.1
  - Telegraf - 1.27.2
  - Fluent-bit - 2.0.9
  - Fluentd - 1.14.6
- Windows
  - Ruby - 3.1.1
  - Fluent-bit - 2.0.14
  - Telegraf - 1.24.2
  - Fluentd - 1.14.6
  - Windows AMA - 46.3.2
  - Golang - 1.20.5
##### Code change log
- Common
  * Gangams/implement timebound token and token refresh by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1075
  * Add nil check for non existence of the fields to avoid nil class exception by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1080
  * Force 1hour expiry for default 1 year valid tokens by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1086
  * Remove wait time for stable MCR release by @wanlonghenry in https://github.com/microsoft/Docker-Provider/pull/1077
  * Fix component governance and sbom generation by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1089
  * Remove all ApplicationInsights code by @tokaplan in https://github.com/microsoft/Docker-Provider/pull/1088
- Windows
  * Update the pipeline to take WINDOWS_AMA_URL from the pipeline by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1059
  * Moving the thread pool env var to dockerfile by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1079
### 09/15/2023 -
##### Version microsoft/oms:3.1.13 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.13 (linux)
##### Version microsoft/oms:win-3.1.13 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.13 (windows)
##### Current dependencies
- Linux
  - [CBL-Mariner 2.0.20230630](https://github.com/microsoft/CBL-Mariner/releases/tag/2.0.20230805-2.0)
  - Golang - 1.20.5
  - Ruby - 3.1.3
  - MDSD - 1.26.1
  - Telegraf - 1.27.2
  - Fluent-bit - 2.0.9
  - Fluentd - 1.14.6
- Windows
  - Ruby - 3.1.1
  - Fluent-bit - 2.0.14
  - Telegraf - 1.24.2
  - Fluentd - 1.14.6
  - Windows AMA - 46.3.2
  - Golang - 1.20.5
##### Code change log
- Common
  * Telemetry optimization - Remove unnecessary customDimensions field and shortening some fields by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1056
  * Add separate flags for windows and linux in configmap for geneva logs… by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1064
- Windows
  * Gangams/fix insights metrics issue geneva logs by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1054
  * Not install windows pods for arc extension by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1063
### 08/17/2023 -
##### Version microsoft/oms:3.1.12 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.12 (linux)
##### Version microsoft/oms:win-3.1.12 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.12 (windows)
##### Current dependencies
- Linux
  - [CBL-Mariner 2.0.20230630](https://github.com/microsoft/CBL-Mariner/releases/tag/2.0.20230805-2.0)
  - Golang - 1.20.5
  - Ruby - 3.1.3
  - MDSD - 1.26.1
  - Telegraf - 1.27.2
  - Fluent-bit - 2.0.9
  - Fluentd - 1.14.6
- Windows
  - Ruby - 3.1.1
  - Fluent-bit - 2.0.14
  - Telegraf - 1.24.2
  - Fluentd - 1.14.6
  - Windows AMA - 46.3.2
  - Golang - 1.20.5
##### Code change log
- Common
  * Make infra geneva config optional in multi tenancy by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1050
  * Retry only retriable http status codes by @ganga1980 in https://github.com/microsoft/Docker-Provider/pull/1046
- Linux
  * Set mdsd limits by @pfrcks in https://github.com/microsoft/Docker-Provider/pull/1027
  * Updating telegraf to version 1.27.2 by @jatakiajanvi12 in https://github.com/microsoft/Docker-Provider/pull/1048

### 08/03/2023 -
##### Version microsoft/oms:3.1.11 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.11 (linux)
##### Version microsoft/oms:win-3.1.11 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.11 (windows)
##### Current dependencies
- Linux
  - [CBL-Mariner 2.0.20230630](https://github.com/microsoft/CBL-Mariner/releases/tag/2.0.20230630-2.0)
  - Golang - 1.20.5
  - Ruby - 3.1.3
  - MDSD - 1.26.1
  - Telegraf - 1.26.0
  - Fluent-bit - 2.0.9
  - Fluentd - 1.14.6
- Windows
  - Ruby - 3.1.1
  - Fluent-bit - 2.0.14
  - Telegraf - 1.24.2
  - Fluentd - 1.14.6
  - Windows AMA - 46.3.2
  - Golang - 1.20.5
##### Code change log
- Common
  - Add java and python stacktrace for multiline
  - Add multiline test yamls
  - Disable threaded by default and make optional
  - Update golang version to 1.20.5
  - Add CI templates support for containerlogv2
  - Add streams params in templates
  - Add env vars: CONTAINER_MEMORY_LIMIT_IN_BYTES and HOSTNAME to ama-logs-yaml
- Linux
  - Remove amd64 requirement in ARC
  - Remove the use of dnf package
  - Remove fluentd cert pem files causing CVEs
  - Update the frequency duration to 1s, grafana dashboard for 1P
  - Add test workloads
  - Expose mdsd config for high log customers
  - Add env variable HOSTNAME to all linux pods in ARC K8s

### 06/30/2023 -
##### Version microsoft/oms:3.1.10 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.10 (linux)
##### Version microsoft/oms:win-3.1.10 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.10 (windows)
##### Current dependencies
- Linux
  - [CBL-Mariner 2.0.20230526](https://github.com/microsoft/CBL-Mariner/releases/tag/2.0.20230526-2.0)
  - Golang - 1.20.3
  - Ruby - 3.1.3
  - MDSD - 1.26.1
  - Telegraf - 1.26.0
  - Fluent-bit - 2.0.9
  - Fluentd - 1.14.6
- Windows
  - Ruby - 3.1.1
  - Fluent-bit - 2.0.14
  - Telegraf - 1.24.2
  - Fluentd - 1.14.6
  - Windows AMA - 46.3.2
  - Golang - 1.20.3
##### Code change log
- Common
  - Add Containerlogv2 support in dataCollectionSettings
  - Update troubleshoot doc for MSI GA
- Linux
  - Update HPA api version to v2
  - Update environment variable Geneva Helm chart
- Windows
  - Add gem ipaddress package for fluentd
  - Fix window vulnerability for CVE-2013-3900
  - Address windows spin-wait thread pool issue
  - Update fluent-bit version from 2.0.5 to 2.0.14 for addressing memory leak issue

### 06/08/2023 -
##### Version microsoft/oms:3.1.9 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.9 (linux)
##### Version microsoft/oms:win-3.1.9 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.9 (windows)
##### Current dependencies
- Linux
  - [CBL-Mariner 2.0.20230526](https://github.com/microsoft/CBL-Mariner/releases/tag/2.0.20230526-2.0)
  - Golang - 1.20.3
  - Ruby - 3.1.3
  - MDSD - 1.26.1
  - Telegraf - 1.26.0
  - Fluent-bit - 2.0.9
  - Fluentd - 1.14.6
- Windows
  - Ruby - 3.1.1
  - Fluent-bit - 2.0.5
  - Telegraf - 1.24.2
  - Fluentd - 1.14.6
  - Windows AMA - 46.3.2
  - Golang - 1.20.3
##### Code change log
- Common
  - Allow scheduling ama-logs pods on tainted nodes in Arc K8S clusters via amalogs.scheduleOnTaintedNodes option
  - Add azure policy, terraform, and bicep support for MSI onboarding
  - Cost optimization GA changes
- Linux
  - Fix bug which causes ama-logs pod to restart continously for docker container runtime clusters
  - Remove vim package from image to vulnerabilities footprint
  - Update Dockerfile for trivy vulnerabilities scan
  - Update Mariner version from 2.0.20230426 to 2.0.20230526
- Windows
  - Fix chocolatey version to 1.4.0
  - Mute telegraf if monitor_kubernetes_pods is false or N/A
  - Use IPV4 address for AKS clusters with dual stacks for cadvisor calls
  - Update BouncyCastle version to 1.8.9 from 1.8.6.1

### 05/16/2023 -
##### Version microsoft/oms:3.1.8 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.8 (linux)
##### Version microsoft/oms:win-3.1.8 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.8 (windows)
##### Current dependencies
- Linux
  - [CBL-Mariner 2.0.20230426](https://github.com/microsoft/CBL-Mariner/releases/tag/2.0.20230426-2.0)
  - Golang - 1.20.3
  - Ruby - 3.1.3
  - MDSD - 1.26.1
  - Telegraf - 1.26.0
  - Fluent-bit - 2.0.9
  - Fluentd - 1.14.6
- Windows
  - Ruby - 3.1.1
  - Fluent-bit - 2.0.5
  - Telegraf - 1.24.2
  - Fluentd - 1.14.6
  - Windows AMA - 46.3.2
  - Golang - 1.20.3
##### Code change log
- Common
  - Retire unused pipeline files and Dockerfile
  - Update release pipeline for override tag
  - Update LogCollection troubleshoot script for ARO clusters
- Linux
  - Add KataRuntimePod check in kubernetes_container_inventory
  - Update MDSD version from 1.17.1 to 1.26.1
  - Update Telegraf version from 1.25.2 to 1.26.0 for vulnerabilities fixes
  - Update Dockerfile for trivy vulnerabilities scan

### 04/26/2023 -
##### Version microsoft/oms:3.1.7 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.7 (linux)
##### Version microsoft/oms:win-3.1.7 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.7 (windows)
##### Current dependencies
- Linux
  - CBL-Mariner 2.0
  - Golang - 1.20.3
  - Ruby - 3.1.3
  - MDSD - 1.17.1-build.master.377
  - Telegraf - 1.25.2
  - Fluent-bit - 2.0.9
  - Fluentd - 1.14.6
- Windows
  - Ruby - 3.1.1
  - Fluent-bit - 2.0.5
  - Telegraf - 1.24.2
  - Fluentd - 1.14.6
  - Windows AMA - 46.3.2
  - Golang - 1.20.3
##### Code change log
- Common
  - Adding the multiline changes in fluent-bit-common
- Linux
  - Migration of base image Ubuntu 18.04 to CBL-Mariner 2.0
  - Update golang version from 1.18.3 to 1.20.3
  - Updated the default wait times for the telegraf network port listeners
  - Exposed the wait times through config maps for testing and support

### 04/07/2023 -
##### Version microsoft/oms:3.1.6 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.6 (linux)
##### Version microsoft/oms:win-3.1.6 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.6 (windows)
##### Code change log
- Common
  - Geneva logs integration for single and multi tenancy
  - Change output fwd plugin settings configurable
  - Add multiline logs feature with configmap
  - Config AMA specific envvars only if 1p mode is configured
  - Update prometheus.io/scheme default description in configmap
  - Add support to specify azure autonomous resource endpoint parameter for the Extension chart for custom metrics
  - Add autonomous fqdn to endpoint for metrics
  - Add devskim as github action and codeql as enabled in ADO pipeline
  - AgentLogCollection.sh update for collecting more detailed logs
  - Fix pod ready condition issue for pods that are job ready
  - Updating packages for go vulnerabilities
  - Remove the necessary askcoin references in troubleshooter and readme
  - Change md5 to sha256 for the omslogger
  - Log message and yaml to sync with AKS RP
  - Add nil check in kubelet
  - Fix fluent-bit output plugin crash when the tags are missing for the telegraf metrics
- Linux Agent
  - Use -p when creating dirs in main.sh
  - Disable telegraf on replicaset by default. For resource optimization, telegraf in replicaset only enabled either the cluster level Prometheus Scraping or NPM configured
  - Remove unused default gem openssl, gem find, gem rvm & python installed

### 03/21/2023 -
##### Version microsoft/oms:3.1.4 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.4 (linux)
##### Version microsoft/oms:win-3.1.5 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.5 (windows)
##### Code change log
- Windows Agent
  - Downgrade telegraf to version 1.24.2 due to Telegraf Data Collector Service error

Note: Starting 03/01/2023 we have moved to the semver versioning system for naming image tags with the release 3.1.4
### 03/01/2023 -
##### Version microsoft/oms:3.1.4 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:3.1.4 (linux)
##### Version microsoft/oms:win-3.1.4 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-3.1.4 (windows)
##### Code change log
- Common
  - Move to semver versioning system for naming imageTags
  - Fix bug in overwriting prometheus namespace
  - Fix kube events timestamp using metadata timestamp
  - Moved syslog telemetry from AI to pod inventory
  - Update telegraf to version 1.25.2
  - Fix bug wherein sidecar container was not muted by default
  - Removed labelSelector from ama-logs.yaml and helm charts
  - Update fluent-bit to version 2.0.5
  - Enabled multiline support for ContainerLogV2 via configmap
- Linux Agent
  - Update ruby to version 3.1.3
- Windows Agent
  - Fix podName missing bug in ContainerLogV2

Note : The agent version(s) below has dates (ciprod\<mmddyyyy\>), which indicate the agent build dates (not release dates)

### 01/18/2023 -
##### Version microsoft/oms:ciprod01182023-095c864a Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod01182023-095c864a (linux)
##### Version microsoft/oms:win-ciprod01182023-095c864a Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod01182023-095c864a (windows)
##### Code change log
- Linux Agent
  - Replace ifconfig.co url with mcr.microsoft.com for network connectivity test
  - Add xvda in devices so that telegraf can fetch the Disk IO data from xvda disk as well
- Common
  - Added the config option to ignore proxy settings for the AMPLS + Proxy environment
  - Changes to the MSI Onboarding ARM templates for handling DCR naming and handling the scenario where DCR name is more than 64 characters and also removing the spaces in the workspace region if user inputs the workspace region name with spaces
  - Add specific master/control-plane toleration key to fix the node upgrade issue in Arc extension.
  - AKS, Arc K8s and Provisioned cluster template updates for Data collection settings.
  - Implementation of Data collection settings for Cost optimization feature
  - Telemetry to track data collection settings enablement and settings
  - Agent rename changes for the Azure Arc Provisioned cluster onboarding templates
  - Update for troubleshooting script for collecting syslog data

### 12/03/2022 -
##### Version microsoft/oms:ciprod12032022-c9f3dc30 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod12032022-c9f3dc30 (linux)
##### Version microsoft/oms:win-ciprod12032022-c9f3dc30 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod12032022-c9f3dc30 (windows)
##### Code change log
- Linux Agent
  - Enable syslog support
- Windows Agent
  - Use ghrelease as gcc download path
  - Move fluent-bit conf update before fluent-bit start
  - Make containerd and secure port as default for windows same as linux
- Common (Linux & Windows Agent)
  - Add FluentBit Telegraf Plugin buffer and chunk config options to configmap
  - Remove references to healthservice in troubleshooting script
  - Add pods namespace label name for all telegraf conf
  - Update telegraf version from 1.23.2 to 1.24.2
  - Address Computer Name mismatch in KubeEvents

### 10/05/2022 -
##### Version microsoft/oms:ciprod10042022-3c05dd1b Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod10042022-3c05dd1b (linux)
##### Version microsoft/oms:win-ciprod10042022-3c05dd1b Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod10042022-3c05dd1b (windows)
##### Code change log

- Common
  - Rename resource names from omsagent based to ama-logs based #823
  - Chart major version bumped to 3.0.0 (no auto update)
  - Change image tag format from ciprod\<mmddyyyy\> to ciprod\<mmddyyyy\>-\<short-commit-id\> where commit-id is the id of the last commit to be included in the release
  - Add gatekeeper-system to exlude namespace #833
  - flag to ignore proxy settings which are automatically set by arc k8s extension #824
  - Added new rule group and rule properties #818
  - fix: Update DCR creation to Clusters resource group instead of workspace (ARM Template update) #819
  - Support LCM #820
  - Bug fixes
    - https://github.com/microsoft/Docker-Provider/pull/834

### 08/10/2022 -
##### Version microsoft/oms:ciprod08102022 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod08102022 (linux)
##### Version microsoft/oms:win-ciprod08102022 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod08102022 (windows)
##### Code change log
- Linux Agent
  - Consume ruby from RVM instead of brightbox ppa

- Common
  - Update to Ruby 3.1.1
  - Update telegraf to 1.23.2
  - Updates fluentd to 1.14.6
  - Use default JSON gem instead of yajl-json
  - Consume tomlrb as a gem instead of committed source code
  - Move from beta.kubernetes.io to kubernetes.io
  - Bug fixes
    - Fix bug in processing fractional memory limits
    - Fix log loss due to inode reuse

### 07/27/2022 -
##### Version microsoft/oms:ciprod06272022-hotfix Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod06272022-hotfix (linux)
- Fixes for sending the proper node allocatable cpu and memory value for the container which does not specify limits.

### 06/27/2022 -
##### Version microsoft/oms:ciprod06272022 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod06272022 (linux)
##### Code change log
- Fixes for following bugs in ciprod06142022 which are caught in AKS Canary region deployment
  - Fix the exceptions related to file write & read access of the MDM inventory state file
  - Fix for missing Node GPU allocatable & capacity metrics for the clusters which are whitelisted for AKS LargeCluster Private Preview feature

### 6/14/2022 -
##### Version microsoft/oms:ciprod06142022 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod06142022 (linux)
##### Version microsoft/oms:win-ciprod06142022 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod06142022 (windows)
##### Code change log
- Linux Agent
  - Prometheus sidecar memory optimization
  - Fix for issue of Telegraf connecting to FluentD Port 25228 during container startup
  - Add integration for collecting Subnets IP usage metrics for Azure CNI (turned OFF by default)
  - Replicaset Agent improvements related to supporting of 5K Node cluster scale
- Common (Linux & Windows Agent)
  - Make custom metrics endpoint configurable to support edge environments
- Misc
  - Moved Trivy image scan to Azure Pipeline


### 5/19/2022 -
##### Version microsoft/oms:ciprod05192022 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod05192022 (linux)
##### Version microsoft/oms:win-ciprod05192022 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod05192022 (windows)
##### Code change log
- Linux Agent
  - PodReadyPercentage metric bug fix
  - add cifs & fuse file systems to ignore list
  - CA Cert Fix for Mariner Hosts in Air Gap
  - Disk usage metrics will no longer be collected for the paths "/mnt/containers" and "/mnt/docker"
- Windows Agent
  - Ruby version upgrade from 2.6.5.1 to 2.7.5.1
  - Added Support for Windows Server 2022
  - Multi-Arch Image to support both Windows 2019 and Windows 2022
- Common (Linux & Windows Agent)
  - Telegraf version update from 1.20.3 to 1.22.2 to fix the vulnerabilitis
  - Removal of Health feature as part of deprecation plan
  - AAD Auth MSI feature support for  Arc K8s  (not usable externally yet)
  - MSI onboarding ARM template updates for both AKS & Arc K8s
  - Fixed the bug related to windows metrics in MSI mode for AKS
  - Configmap updates for log collection settings for v2 schema
- Misc
  - Improvements related to CI/CD Multi-arc image
      - Do trivy rootfs checks
      - Disable push to ACR for PR and PR updates
      - Enable batch builds
      - Scope Dev/Prod pipelines to respective branches
      - Shorten datetime component of image tag
  - Troubleshooting script updates for MSI onboarding
  - Instructions for testing of agent in MSI auth mode
  - Add CI Windows Build to MultiArch Dev pipeline
  - Updates related to building of Multi-arc image for windows in Build Pipeline and local dev builds
  - Test yamls to test container logs and prometheus scraping on both WS2019 & WS2022
  - Arc K8s conformance test updates
  - Script to collect the Agent logs for troubleshooting
  - Force run trivy stage for Linux
  - Fix docker msi download link in windows install-build-pre-requisites.ps1 script
  - Added Onboarding templates for legacy auth for internal testing
  - Update the Build pipelines to have separate phase for Windows

### 3/17/2022 -
##### Version microsoft/oms:ciprod03172022 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod03172022 (linux)
##### Version microsoft/oms:win-ciprod03172022 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod03172022 (windows)
##### Code change log
- Linux Agent
  - Multi-Arch Image to support both AMD64 and ARM64
  - Ruby upgraded to version 2.7 from 2.6
  - Fix Telegraf Permissions
  - Fix ADX bug with database name
  - Vulnerability fixes
  - MDSD updated to 1.17.0
    - HTTP Proxy support
    - Retries for Log Analytics Ingestion
    - ARM64 support
    - Memory leak fixes for network failure scenario
- Windows Agent
  - Bug fix for FluentBit stdout and stderr log filtering
- Common
  - Upgrade Go lang version from 1.14.1 to 1.15.14
  - MSI onboarding ARM template update
  - AKS HTTP Proxy support
  - Go packages upgrade to address vulnerabilities

### 1/31/2022 -
##### Version microsoft/oms:ciprod01312022 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod01312022 (linux)
##### Version microsoft/oms:win-ciprod01312022 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod01312022 (windows)
##### Code change log
- Linux Agent
  - Configurable DB name via configmap for ADX (default DB name:containerinsights)
  - Default to cAdvisor port to 10250 and container runtime to  Containerd
  - Update AgentVersion annotation in yamls (omsagent and chart) with released MDSD agent version
  - Incresing windows agent CPU limits from 200m to 500m
  - Ignore new disk path that comes from containerd starting with k8s version >= 1.19.x, which was adding unnecessary InsightsMetrics logs and increasing cost
  - Route the AI SDK logs to log file instead of stdout
  - Telemetry to collect ContainerLog Records with empty Timestamp
  - FluentBit version upgrade from 1.6.8 to 1.7.8
- Windows Agent
  - Update to use FluentBit for container log collection and removed FluentD dependency for container log collection
  - Telemetry to track if any of the variable fields of windows container inventory records has field size >= 64KB
  - Add windows os check in in_cadvisor_perf plugin to avoid making call in MDSD in MSI auth mode
  - Bug fix for placeholder_hostname in telegraf metrics
  - FluentBit version upgrade from 1.4.0 to 1.7.8
- Common
    - Upgrade FluentD gem version from 1.12.2 to 1.14.2
    - Upgrade Telegraf version from 1.18.0 to 1.20.3
    - Fix for exception in node allocatable
    - Telemetry to track nodeCount & containerCount
- Other changes
   - Updates to Arc K8s Extension ARM Onboarding templates with GA API version
   - Added ARM Templates for MSI Based Onboarding for AKS
   - Conformance test updates relates to sidecar container
   - Troubelshooting script to detect issues related to Arc K8s Extension onboarding
   - Remove the dependency SP for CDPX since configured to use MSI
   - Linux Agent Image build improvements
   - Update msys2 version to fix windows agent build
   - Add explicit exit code 1 across all the PS scripts


### 10/13/2021 -
##### Version microsoft/oms:ciprod10132021 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod10132021 (linux)
##### Version microsoft/oms:win-ciprod10132021 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod10132021 (windows)
##### Code change log
- Linux Agent
  - MDSD Proxy support for non-AKS
  - log rotation for mdsd log files {err,warn, info & qos}
  - Onboarding status
  - AAD Auth MSI changes  (not usable externally yet)
  - Upgrade k8s and adx go packages to fix vulnerabilities
  - Fix missing telegraf metrics (TelegrafMetricsSentCount & TelegrafMetricsSendErrorCount) in mdsd route
  - Improve fluentd liveness probe checks to handle both supervisor and worker process
  - Fix telegraf startup issue when endpoint is unreachable
- Windows Agent
  - Windows liveness probe optimization
- Common
    - Add new metrics to MDM for allocatable % calculation of cpu and memory usage
- Other changes
   - Helm chart updates for removal of rbac api version and deprecation of.Capabilities.KubeVersion.GitVersion to .Capabilities.KubeVersion.Version
   - Updates to build and release ev2
   - Scripts to collect troubleshooting logs
   - Unit test tooling
   - Yaml updates in parity with aks rp yaml
   - upgrade golang version for windows in pipelines
   - Conformance test updates

### 09/02/2021 -
##### Version microsoft/oms:ciprod08052021-1 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod08052021-1 (linux)
##### Code change log
- Bumping image tag for some tooling (no code changes except the IMAGE_TAG environment variable)

### 08/05/2021 -
##### Version microsoft/oms:ciprod08052021 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod08052021 (linux)
##### Code change log
- Linux Agent
  - Fix for CPU spike which occurrs at around 6.30am UTC on every day because of unattended package upgrades
  - Update MDSD build which has fixes for the following issues
     - Undeterministic Core dump issue because of the non 200 status code and runtime exception stack unwindings
     - Reduce the verbosity of the error logs for OMS & ODS code paths.
     - Increase Timeout for OMS Homing service API calls from 30s to 60s
   - Fix for https://github.com/Azure/AKS/issues/2457
   - In replicaset, tailing of the mdsd.err log file to agent telemetry


### 07/13/2021 -
##### Version microsoft/oms:win-ciprod06112021-2 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod06112021-2 (windows)
##### Code change log
- Hotfix for fixing NODE_IP environment variable not set issue for non sidecar mode

### 07/02/2021 -
##### Version microsoft/oms:ciprod06112021-1 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod06112021-1 (linux)
##### Version microsoft/oms:win-ciprod06112021 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod06112021 (windows)
##### Code change log
- Hotfix for crash in clean_cache in in_kube_node_inventory plugin
- We didn't rebuild windows container, so the image version for windows container stays the same as last release (ciprod:win-ciprod06112021) before this hotfix

### 06/11/2021 -
##### Version microsoft/oms:ciprod06112021 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod06112021 (linux)
##### Version microsoft/oms:win-ciprod06112021 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod06112021 (windows)
 - Linux Agent
   - Removal of base omsagent dependency
   - Using MDSD version 1.10.1  as base agent for all the supported LA data types
   - Ruby version upgrade to 2.6 i.e. same version as windows agent
   - Upgrade FluentD gem version to 1.12.2
   - All the Ruby Fluentd Plugins upgraded to v1 as per Fluentd guidance
   - Fluent-bit tail plugin Mem_Buf_limit is configurable via ConfigMap
 - Windows Agent
   - CA cert changes for airgapped clouds
   - Send perf metrics to MDM from windows daemonset
   - FluentD gem version upgrade from 1.10.2 to 1.12.2 to make same version as Linux Agent
  - Doc updates
   - README updates related to OSM preview release for Arc K8s
   - README updates related to recommended alerts

### 05/20/2021 -
##### Version microsoft/oms:ciprod05202021 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod05202021 (linux)
##### No Windows changes with this release, win-ciprod04222021 still current.
##### Code change log
- Telegraf now waits 30 seconds on startup for network connections to complete (Linux only)
- Change adding telegraf to the liveness probe reverted (Linux only)

### 05/12/2021 -
##### Version microsoft/oms:ciprod05122021 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod05122021 (linux)
##### No Windows changes with this release, win-ciprod04222021 still current.
##### Code change log
- Upgrading oneagent to version 1.8 (only for Linux)
- Enabling oneagent for container logs for East US 2

### 04/22/2021 -
##### Version microsoft/oms:ciprod04222021 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod04222021 (linux)
##### Version microsoft/oms:win-ciprod04222021 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod04222021 (windows)
##### Code change log
- Bug fixes for metrics cpuUsagePercentage and memoryWorkingSetPercentage for windows nodes
- Added metrics for threshold violation
- Made Job completion metric configurable
- Udated default buffer sizes in fluent-bit
- Updated recommended alerts
- Fixed bug where logs written before agent starts up were not collected
- Fixed bug which kept agent logs from being rotated
- Bug fix for Windows Containerd container log collection
- Bug fixes
- Doc updates
- Minor telemetry changes

### 03/26/2021 -
##### Version microsoft/oms:ciprod03262021 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod03262021 (linux)
##### Version microsoft/oms:win-ciprod03262021 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod03262021 (windows)
##### Code change log
- Started collecting new metric - kubelet running pods count
- Onboarding script fixes to add explicit json output
- Proxy and token updates for ARC
- Doc updates for Microsoft charts repo release
- Bug fixes for trailing whitespaces in enable-monitoring.sh script
- Support for higher volume of prometheus metrics by scraping metrics from sidecar
- Update to get new version of telegraf - 1.18
- Add label and field selectors for prometheus scraping using annotations
- Support for OSM integration
- Removed wireserver calls to get CA certs since access is removed
- Added liveness timeout for exec for linux containers

### 02/23/2021 -
##### Version microsoft/oms:ciprod02232021 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod02232021 (linux)
##### Version microsoft/oms:win-ciprod02232021 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod02232021 (windows)
##### Code change log
- ContainerLogV2 schema support for LogAnalytics & ADX (not usable externally yet)
- Fix nodemetrics (cpuusageprecentage & memoryusagepercentage) metrics not flowing. This is fixed upstream for k8s versions >= 1.19.7 and >=1.20.2.
- Fix cpu & memory usage exceeded threshold container metrics not flowing when requests and/or limits were not set
- Mute some unused exceptions from going to telemetry
- Collect containerimage (repository, image & imagetag) from spec (instead of runtime)
- Add support for extension MSI for k8s arc
- Use cloud specific instrumentation keys for telemetry
- Picked up newer version for apt
- Add priority class to daemonset (in our chart only)

### 01/11/2021 -
##### Version microsoft/oms:ciprod01112021 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod01112021 (linux)
##### Version microsoft/oms:win-ciprod01112021 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod01112021 (windows)
##### Code change log
- Fixes for Linux Agent Replicaset Pod OOMing issue
- Update fluentbit (1.14.2 to 1.6.8) for the Linux Daemonset
- Make Fluentbit settings: log_flush_interval_secs, tail_buf_chunksize_megabytes and tail_buf_maxsize_megabytes configurable via configmap
- Support for PV inventory collection
- Removal of Custom metric region check for Public cloud regions and update to use cloud environment variable to determine the custom metric support
- For daemonset pods, add the dnsconfig to use ndots: 3 from ndots:5 to optimize the number of DNS API calls made
- Fix for inconsistency in the collection container environment variables for the pods which has high number of containers
- Fix for disabling of std{out;err} log_collection_settings via configmap issue in windows daemonset
- Update to use workspace key from mount file rather than environment variable for windows daemonset agent
- Remove per container info logs in the container inventory
- Enable ADX route for windows container logs
- Remove logging to termination log in windows agent liveness probe

### 11/09/2020 -
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod11092020 (linux)
##### Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod11092020 (windows)
##### Code change log
- Fix for duplicate windows metrics

### 10/27/2020 -
##### Version microsoft/oms:ciprod10272020 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod10272020 (linux)
##### Version microsoft/oms:win-ciprod10272020 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod10272020 (windows)
##### Code change log
- Activate oneagent in few AKS regions (koreacentral,norwayeast)
- Disable syslog
- Fix timeout for Windows daemonset liveness probe
- Make request == limit for Windows daemonset resources (cpu & memory)
- Schema v2 for container log (ADX only - applicable only for select customers for piloting)

### 10/05/2020 -
##### Version microsoft/oms:ciprod10052020 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod10052020 (linux)
##### Version microsoft/oms:win-ciprod10052020 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod10052020 (windows)
##### Code change log
- Health CRD to version v1 (from v1beta1) for k8s versions >= 1.19.0
- Collection of PV usage metrics for PVs mounted by pods (kube-system pods excluded by default)(doc-link-needed)
- Zero fill few custom metrics under a timer, also add zero filling for new PV usage metrics
- Collection of additional Kubelet metrics ('kubelet_running_pod_count','volume_manager_total_volumes','kubelet_node_config_error','process_resident_memory_bytes','process_cpu_seconds_total','kubelet_runtime_operations_total','kubelet_runtime_operations_errors_total'). This also includes updates to 'kubelet' workbook to include these new metrics
- Collection of Azure NPM (Network Policy Manager) metrics (basic & advanced. By default, NPM metrics collection is turned OFF)(doc-link-needed)
- Support log collection when docker root is changed with knode. Tracked by [this](https://github.com/Azure/AKS/issues/1373) issue
- Support for Pods in 'Terminating' state for nodelost scenarios
- Fix for reduction in telemetry for custom metrics ingestion failures
- Fix CPU capacity/limits metrics being 0 for Virtual nodes (VK)
- Add new custom metric regions (eastus2,westus,australiasoutheast,brazilsouth,germanywestcentral,northcentralus,switzerlandnorth)
- Enable strict SSL validation for AppInsights Ruby SDK
- Turn off custom metrics upload for unsupported cluster types
- Install CA certs from wire server for windows (in certain clouds)

### 09/16/2020 -
> Note: This agent release targetted ONLY for non-AKS clusters via Azure Monitor for containers HELM chart update
##### Version microsoft/oms:ciprod09162020 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod09162020 (linux)
##### Version microsoft/oms:win-ciprod09162020 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod09162020 (windows)
##### Code change log
- Collection of Azure Network Policy Manager Basic and Advanced metrics
- Add support in Windows Agent for Container log collection of CRI runtimes such as ContainerD
- Alertable metrics support Arc K8s cluster to parity with AKS
- Support for multiple container log mount paths when docker is updated through knode
- Bug fix related to MDM telemetry

### 08/07/2020 -
##### Version microsoft/oms:ciprod08072020 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod08072020 (linux)
##### Version microsoft/oms:win-ciprod08072020 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod08072020 (windows)
##### Code change log
- Collection of KubeState metrics for deployments and HPA
- Add the Proxy support for Windows agent
- Fix for ContainerState in ContainerInventory to handle Failed state and collection of environment variables for terminated and failed containers
- Change /spec to /metrics/cadvisor endpoint to collect node capacity metrics
- Disable Health Plugin by default and can enabled via configmap
- Pin version of jq to 1.5+dfsg-2
- Bug fix for showing node as 'not ready' when there is disk pressure
- oneagent integration (disabled by default)
- Add region check before sending alertable metrics to MDM
- Telemetry fix for agent telemetry for sov. clouds


### 07/15/2020 -
##### Version microsoft/oms:ciprod07152020 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod07152020 (linux)
##### Version microsoft/oms:win-ciprod05262020-2 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod05262020-2 (windows)
##### Code change log
- Following hotfixes which are applicable only for Linux agent
  - Fix the issue related to collection of multi-containers in pod for the ContainerInventory table
  - Fix the containerhostname field value to have podname rather than nodename in ContainerInventory table
  - Fix OOM issue during container startup if there are high number of pods or containers on the node
  - Fix the ContainerName field value same as before in ContainerInventory table
- We didn't rebuild windows container, so the image version for windows container stays the same as last release (ciprod:win-ciprod05262020-2) before this hotfix

### 06/30/2020 -
##### Version microsoft/oms:ciprod06302020 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod06302020 (linux)
##### Version microsoft/oms:win-ciprod05262020-2 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod05262020-2 (windows)
##### Code change log
- Hotfix for nested JSON log parsing bug (applicable only to Linux Daemonset)
- We didn't rebuild windows container, so the image version for windows container stays the same as last release (ciprod:win-ciprod05262020-2) before this hotfix

### 05/27/2020 -
##### Version microsoft/oms:win-ciprod05262020 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod05262020-2 (windows)
##### Code change log
- Update [application insights instrumentation key](https://github.com/microsoft/OMS-docker/pull/410) for windows image to point to the production instance

### 05/22/2020 -
##### Version microsoft/oms:ciprod05222020 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod05222020 (linux)
##### Version microsoft/oms:win-ciprod05222020 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:win-ciprod05222020 (windows)
##### Code change log
- Windows Daemonset - Collection of Windows std/stderr logs
- More Alerable Metrics (going to Metrics Store/custom metrics - see Customer Impact section below for metrics list)
- Fix OOM-ing at high prometheus scrape volume
- Update fluentbit (0.14.4 to 1.4.2)
- Drop non-numeric metrics thru Telegraf
- Reduce Health exception (when API server response is nil)
- Add 'Computer' dimension to all telemetry (internal use)
- Support for specifiying HTTP & HTTPS Proxy for outbound/egress (applicable only for non-AKS clusters)
- Move to rbac.authorization.k8s.io/v1 for ClusterRole & ClusterRoleBinding
- Move to apiextensions.k8s.io/v1 for Health CRD

##### Customer Impact
- Windows Logs - Customers will see agent automatically start collecting windows container STDOUT/STDERR logs sending them to same loganaytics workspace (containerlogs table)
- Alertable metrics - Customers will see the below metrics & namespaces in 'Metrics' TOC for AKS clusters
     - Metrics
         - diskUsagePercentage
         - completedJobsCount
         - oomKilledContainerCount
         - podReadyPercentage
         - restartingContainerCount
         - cpuExceededPercentage
         - memoryRssExceededPercentage
         - memoryWorkingSetExceededPercentage
     - Metric Namespaces
         - insights.container/containers
- HTTP/S Proxy support - For non-AKS clusters, proxy can be configured when installing thru HELM. Please see documentation for more details


### 04/16/2020 -
> Note: This agent release targetted ONLY for non-AKS clusters via Azure Monitor for containers HELM chart update
##### Version microsoft/oms:ciprod04162020 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod04162020
##### Code change log
- Add support for rate limiting
- Add support for Container Runtime Interface compatible container runtime(s) like CRI-O and ContainerD
     - cAdvisor APIs are used to collect the container inventory for Docker/Moby and CRI runtime K8s environments
     - Based on the container runtime, corresponding container log FluentBit parser(docker/cri) selected

##### Customer Impact
- Ingestion will throttle the workspaces if the agent on the cluster sending the beyond Log Analytics Workspace throttling  limits i.e. 500 MB/s
- On Docker runtime environments, Inventory of the containers obtained  earlier via Docker REST API.
  Agent now uses the cAdvisor APIs to get the inventory of the containers for Docker and non-Docker container runtime environments.

### 03/02/2020 -
##### Version microsoft/oms:ciprod03022020 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod03022020
##### Code change log
- Collection of GPU metrics as InsightsMetrics
- Enable config map settings to enable collection of 'Normal' kube events
- Fix kubehealth exceptions to handle empty/nil kube api responses
- Get resource limits for health and MDM from kubelet instead of kube api
- Bug fix for windows node image collection where image name contains multiple slashes
- Exclude ARO master node for data collection
- Telemetry for kube events flushed
- Changes to support msi for mdm if service principal doesnt exist
- Changes for AKS telemetry to ping ods endpoint first and then network check
- KubeEvents bug fix for KubeEvent type

##### Customer Impact
- Providing capability for customers to collect 'Normal' kube events using config map
- Metrics for GPU are collected and ingested to customers workspace if they have GPU enabled nodes
- Bug fix for windows container image collection allows customers to get the right data in the ContainerInventory table for windows       containers.

### 01/07/2020 -
##### Version microsoft/oms:ciprod01072020 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod01072020
##### Code change log
- Switch between 10255(old) and 10250(new) ports for cadvisor for older and newer versions of kubernetes

##### Customer Impact
- Node cpu, node memory, container cpu and container memory metrics were obtained earlier by querying kubelet readonly port(http://$NODE_IP:10255). Agent now supports getting these metrics from kubelet port(https://$NODE_IP:10250) as well. During the agent startup, it checks for connectivity to kubelet port(https://$NODE_IP:10250), and if it fails the metrics source is defaulted to readonly port(http://$NODE_IP:10255).

### 12/04/2019 -
##### Version microsoft/oms:ciprod12042019 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod12042019
- Fix scheduler for all input plugins
- Fix liveness probe
- Reduce chunk sizes for all fluentD buffers to support larger clusters (nodes & pods)
- Chunk Kubernetes API calls (pods,nodes,events)
- Use HTTP.start instead of HTTP.new
- Merge KubePerf into KubePods & KubeNodes
- Merge KubeServices into KubePod
- Use stream based yajl for JSON parsing
- Health - Query only kube-system pods
- Health - Use keep_if instead of select
- Container log enrichment (turned OFF by default for ContainerName & ContainerImage)
- Application Insights Telemetry - Async
- Fix metricTime to be batch time for all metric input plugins
- Close socket connections properly for DockerAPIClient
- Fix top un handled exceptions in Kubernetes API Client and pod inventory
- Fix retries, wait between retries, chunk size, thread counts to be consistent for all FluentD workflows
- Back-off for containerlog enrichment K8S API calls
- Add new regions (3) for Azure Monitor Custom metrics
- Increase the cpu(1 core) & memory(750Mi) limits for replica-set to support larger clusters (nodes & pods)
- Move to Ubuntu 18.04 LTS
- Support for Kubernetes 1.16
- Use ifconfig for detecting network connectivity issues
- Collect eventType != Normal

### 10/11/2019 -
##### Version microsoft/oms:ciprod10112019 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod10112019
- Update prometheus config scraping capability to restrict collecting metrics from pods in specific namespaces.
- Feature to send custom configuration/prometheus scrape errors to KubeMonAgentEvents table in customer's workspace.
- Bug fix to collect data for init containers for Container Logs, KubePodInventory and Perf.
- Bug fix for empty array being a valid setting in custom config in configmap.
- Restrict kubelet_docker_operations and kubelet_docker_operations_errors to create_containers, remove_containers and pull_image operations.
- Fix top exceptions in telemetry

### 08/22/2019 -
##### Version microsoft/oms:ciprod08222019 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod08222019
- Cluster Health Private Preview based on config map setting
- Update resource requests for replicaset to 110m and 250Mi
- Update custom metrics supported regions
- Fix for promethus config map telemetry
- Telemetry for controller kind
- Update url to use one of the whitelisted urls for cp monitor telemetry
- Configmap with clusterid for AKS to be used by Application Insights

### 07/09/2019 -
##### Version microsoft/oms:ciprod07092019 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod07092019
- Prometheus custom metric collection using config map allowing omsagent to
  * Scrape metrics from user defined urls
  * Scrape kubernetes pods with prometheus annotations
  * Scrape metrics from kubernetes services
- Exception fixes in daemonset and replicaset
- Container Inventory plugin changes to get image id from the repo digest and populate repository for image with
only image digest
- Remove telegraf errors from being sent to ApplicationInsights and instead log it to stderr to provide visibility for
customers
- Bug fixes for region names with spaces being processed incorrectly while sending mdm metrics
- Add log size in telemetry
- Remove buffer chunk size and buffer max size from fluentbit configuration
### 06/14/2019 -
##### Version microsoft/oms:ciprod06142019 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod06142019
- MDM pod metrics bug fixes - MDM rejecting pod metrics due to nodename or controllername dimensions being empty
- Prometheus metrics collection by default in every node for kubelet docker operations and kubelet docker operation errors
- Telegraf metric collection for diskio and networkio metrics
- Agent Configuration/ Settings for data collection
  * Cluster level log collection enable/disable option
  * Ability to enable/disable stdout and/or stderr logs collection per namespace
  * Cluster level environment variable collection enable/disable option
  * Config file version & config schema version
  * Pod annotation for supported config schema version(s)
- Log collection optimization/tuning for better performance
  * Derive k8s namespaces from log file name (instead of making call to k8s api service)
  * Do not tail log files for containers in the excluded namespace list (if excluded both in stdout & stderr)
  * Limit buffer size to 1M and flush logs more frequently [every 10 secs (instead of 30 secs)]
  * Tuning of several other fluent bit settings
-	Increase requests
  * Replica set memory request by 75M (100M to 175M)
  * Daemonset CPU request by 25m (50m to 75m)
- Will be pushing image only to MCR ( no more Docker) starting this release. AKS-engine will also start to pull our agent image from MCR

### 04/23/2019 -
##### Version microsoft/oms:ciprod043232019 Version mcr.microsoft.com/azuremonitor/containerinsights/ciprod:ciprod04232019
- Windows node monitoring (metrics & inventory)
- Telegraf integration (Telegraf metrics to LogAnalytics)
- Node Disk usage metrics (used, free, used%) as InsightsMetrics
- Resource stamping for all types (inventory, metrics (perf), metrics (InsightsMetrics), logs) [Applicable only for AKS clusters]
- Upped daemonset memory request (not limit) from 150Mi to 225 Mi
- Added liveness probe for fluentbit
- Fix for MDM filter plugin when kubeapi returns non-200 response

### 03/12/2019 - Version microsoft/oms:ciprod03122019
- Fix for closing response.Body in outoms
- Update Mem_Buf_Limit to 5m for fluentbit
- Tail only files that were modified since 5 minutes
- Remove some unwanted logs that are chatty in outoms
- Fix for MDM disablement for AKS-Engine
- Fix for Pod count metric (same as container count) in MDM

### 02/21/2019 - Version microsoft/oms:ciprod02212019
- Container logs enrichment optimization
  * Get container meta data only for containers in current node (vs cluster before)
- Update fluent bit 0.13.7 => 0.14.4
  * This fixes the escaping issue in the container logs
- Mooncake cloud support for agent (AKS only)
  * Ability to disable agent telemetry
  * Ability to onboard and ingest to mooncake cloud
- Add & populate 'ContainerStatusReason'  column to KubePodInventory
- Alertable (custom) metrics (to AzureMonitor - only for AKS clusters)
  * Cpuusagenanocores & % metric
  * MemoryWorkingsetBytes & % metric
  * MemoryRssBytes & % metric
  * Podcount by node, phase & namespace metric
  * Nodecount metric
- ContainerNodeInventory_CL to fixed type

### 01/09/2018 - Version microsoft/oms:ciprod01092019
- Omsagent - 1.8.1.256 (nov 2018 release)
- Persist fluentbit state between container restarts
- Populate 'TimeOfCommand' for agent ingest time for container logs
- Get node cpu usage from cpuusagenanoseconds (and convert to cpuusgaenanocores)
- Container Node Inventory - move to fluentD from OMI
- Mount docker.sock (Daemon set) as /var/run/host
- Add omsagent user to docker group
- Move to fixed type for kubeevents & kubeservices
- Disable collecting ENV for our oms agent container (daemonset & replicaset)
- Disable container inventory collection for 'sandbox' containers & non kubernetes managed containers
- Agent telemetry - ContainerLogsAgentSideLatencyMs
- Agent telemetry - PodCount
- Agent telemetry - ControllerCount
- Agent telemetry - K8S Version
- Agent telemetry - NodeCoreCapacity
- Agent telemetry - NodeMemoryCapacity
- Agent telemetry - KubeEvents (exceptions)
- Agent telemetry - Kubenodes (exceptions)
- Agent telemetry - kubepods (exceptions)
- Agent telemetry - kubeservices (exceptions)
- Agent telemetry - Daemonset , Replicaset as dimensions (bug fix)

### 11/29/2018 - Version microsoft/oms:ciprod11292018
- Disable Container Image inventory workflow
- Kube_Events memory leak fix for replica-set
- Timeout (30 secs) for outOMS
- Reduce critical lock duration for quicker log processing (for log enrichment)
- Disable OMI based Container Inventory workflow to fluentD based Container Inventory
- Moby support for the new Container Inventory workflow
- Ability to disable environment variables collection by individual container
- Bugfix - No inventory data due to container status(es) not available
- Agent telemetry cpu usage & memory usage (for DaemonSet and ReplicaSet)
- Agent telemetry - log generation rate
- Agent telemetry - container count per node
- Agent telemetry - collect container logs from agent (DaemonSet and ReplicaSet) as AI trace
- Agent telemetry - errors/exceptions for Container Inventory workflow
- Agent telemetry - Container Inventory Heartbeat

### 10/16/2018 - Version microsoft/oms:ciprod10162018-2
- Fix for containerID being 00000-00000-00000
- Move from fluentD to fluentbit for container log collection
- Seg fault fixes in json parsing for container inventory & container image inventory
- Telemetry enablement
- Remove ContainerPerf, ContainerServiceLog, ContainerProcess fluentd-->OMI workflows
- Update log level for all fluentD based workflows

### 7/31/2018 - Version microsoft/oms:ciprod07312018
- Changes for node lost scenario (roll-up pod & container statuses as Unknown)
- Discover unscheduled pods
- KubeNodeInventory - delimit multiple true node conditions for node status
- UTF Encoding support for container logs
- Container environment variable truncated to 200K
- Handle json parsing errors for OMI provider for docker
- Test mode enablement for ACS-engine testing
- Latest OMS agent (1.6.0-163)
- Latest OMI (1.4.2.5)


### 6/7/2018 - Version microsoft/oms:ciprod06072018
- Remove node-0 dependency
- Remove passing WSID & Key as environment variables and pass them as kubernetes secret (for non-AKS; we already pass them as secret for AKS)
- Please note that if you are manually deploying thru yaml you need to -
- Provide workspaceid & key as base64 encoded strings with in double quotes (.yaml has comments to do so as well)
- Provide cluster name twice (for each container – daemonset & replicaset)

### 5/8/2018 - Version microsoft/oms:ciprod05082018
- Kubernetes RBAC enablement
- Latest released omsagent (1.6.0-42)
- Bug fix so that we do not collect kube-system namespace container logs when kube api calls fail occasionally (Bug #215107)
- .yaml changes (for RBAC)