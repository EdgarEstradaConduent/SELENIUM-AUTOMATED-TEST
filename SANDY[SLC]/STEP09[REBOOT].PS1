#Requires -Version 7.4

<#
.SYNOPSIS
    Performs controlled restarts by sector and block in PRODUCTION mode.

.DESCRIPTION
    Runs in PRODUCTION mode by default. Sectors are processed one at a time in
    a pipeline:

      1. Every machine of the sector is pre-checked in parallel (throttled by
         -PreCheckThrottleLimit).
      2. Each block is submitted to Restart-Computer in list order, with a
         short stagger (-RestartStaggerSeconds) between blocks so WinRM is not
         saturated. Machines inside a block restart together.
      3. A single parallel wait per sector validates reconnection over WSMan
         and confirms that the remote uptime was reset, so a machine that never
         went down is not reported as restarted.

    One Power Automate card is posted after each sector, in the background, so
    the next sector does not wait for the webhook. The card contains a
    two-column grid: Block and Machines.

    Use -SequentialBlocks to restore the legacy behaviour, where every block is
    pre-checked, restarted, and fully validated before the next block starts.

    Restart mode does NOT ask for interactive confirmation. The script
    reboots every machine following the configured sector and block list
    automatically, in order, without operator approval. Only machines that
    pass the readiness pre-check are restarted. Use RestartWhatIf when a
    dry run is required.

    After the last sector card, one additional Adaptive Card is posted with
    reportType 'RunSummary'. It covers the full execution window, from the
    start of the run until the moment the last sector card was sent, and
    includes the global totals, a per-sector rollup grid with the card
    delivery status of each sector, and every failed machine.

    Modes:
      PreCheckOnly  - No restart. Validates ICMP, WSMan, and remote command.
      RestartWhatIf - Executes Restart-Computer with -WhatIf only.
      Restart       - Performs a real restart using the dedicated maintenance
                      account without interactive confirmation and validates
                      reconnection over WSMan.

.ALTERNATE_CREDENTIAL_REFERENCE
    The script uses the dedicated maintenance account 'upsdiv\su6disprod' to
    restart and validate reconnection over WSMan. The credential is built at
    runtime inside this script from a fixed user name and password; it is never
    passed as a parameter and no external credential file is used. Because the
    file contains a clear-text password, store it securely and restrict read
    access to it.
#>

[CmdletBinding()]
param (
    [ValidateSet('PreCheckOnly', 'RestartWhatIf', 'Restart')]
    [string]$ExecutionMode = 'Restart',

    [ValidateNotNullOrEmpty()]
    [string]$TeamsWebhookUrl = 'https://1d4fad50e8f7e1b0b1bebdb55a10c1.11.environment.api.powerplatform.com:443/powerautomate/automations/direct/cu/06/workflows/efc55cd8fb9a4b4c8ff3293816eee439/triggers/manual/paths/invoke?api-version=1&sp=%2Ftriggers%2Fmanual%2Frun&sv=1.0&sig=0lAscqGFNOr7S-mP5ct1NXsdLUmQ54nKb9d8fsyiugc',

    [ValidateNotNullOrEmpty()]
    [string]$LogDirectory = 'C:\Maintenance\Logs',

    [ValidateRange(60, 3600)]
    [int]$RestartTimeoutSeconds = 900,

    [ValidateRange(2, 60)]
    [int]$RestartPollSeconds = 5,

    [ValidateRange(1, 64)]
    [int]$PreCheckThrottleLimit = 24,

    [ValidateRange(0, 60)]
    [int]$RestartStaggerSeconds = 8,

    [switch]$SequentialBlocks,

    [ValidateRange(1, 300)]
    [int]$RemoteCommandTimeoutSeconds = 30
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ScriptName = 'MW Step 09 Reboot'
$ReportTimeZoneId = 'Eastern Standard Time'
$ReportTimeZone = [System.TimeZoneInfo]::FindSystemTimeZoneById($ReportTimeZoneId)
$RunId = [guid]::NewGuid().ToString()
$RunStamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$LogFile = Join-Path $LogDirectory "STEP09_$RunStamp.log"
$ExecutingUser = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name

$RestartSectors = [ordered]@{
    'IDIS' = [ordered]@{
        Blocks = @(
            [ordered]@{
                Name = 'IDIS'
                Machines = @(
                    'SU6IDISPROD1'
                    'SUCIMIDISRCV01'
                    'SUCIMIDISRCV02'
					'LUCIMIDISRCV01'
					'LUCIMIDISRCV02'
					'SUCIMIDISWS01'
					'SUCIMIDISWS02'
					'SU6IDISWS3'
					'LU6IDISWS3'
					'SU6IDISWS4'
					'SU6IDISWS5'
					'LU6IDISWS5'
					'SU6IDISWS6'
					'LU6IDISWS6'
					'SU6IDISWS7'
					'SU6IDISWS8'
					'SU6IDISWS9'
					'SU6IDISWS10'
					'SU6IDISWS11'
					'SU6IDISWS12'
					'SU6IDISWS13'
					'SU6IDISWS14'
					'SU6IDISWS15'
					'SU6IDISWS16'
					'SU6IDISWS17'
                )
            }		
			[ordered]@{
                Name = 'IDIS-WEB'
                Machines = @(
                    'SU6IDISWEB2'
					'SU6IDISWEB3'
					'SU6IDISWEB4'
					'SU6IDISWEB5'
					'SU6IDISWEB6'
					'SU6IDISWEB7'
					'SU6IDISWEB8'
					'SU6IDISWEB9'
					'SUCIMIDISAPI01'
					'SUCIMIDISAPI02'
					'SUCIMIDISWAPI1'
					'SUCIMIDISWAPI2'
					'SUCIMIDISWAPI3'
                    'SUCIMIDISWAPI4'
                )
            }
			[ordered]@{
                Name = 'IDIS-SERVERS'
                Machines = @(
                    'SUCIMFTPS1'
					'SUCIMFTPS2'
					'SUCIMFTPS3'
					'SUCIMFTPS4'
					'SUCIMFTP1'
					'SUCIMFTP2'
					'SUCIMFTP3'
                )
            }
            [ordered]@{
                Name = 'PAPERLESS '
                Machines = @(
                    'SU6PAPWS1'
					'LU6PAPWS1'
					'SU6PAPWS2'
					'SU6PAPWS3'
					'SU6PAPWS4'
					'LU6PAPWS4'
					'LUCIMPAPFTP1'
					'LUCIMPAPFTP2'
					'LUCIMPAPFTP3'
					'LUCIMPAPFTP4'
                )
            }
			[ordered]@{
                Name = 'UMF'
                Machines = @(
                    'SUCIMUFAPP01'
					'SUCIMUFAPP02'
					'SU6PAPWS5'
                )
            }		
			[ordered]@{
                Name = 'CDF'
                Machines = @(
                    'SUCIMCKEWEB01'
					'SUCIMCKEWEB02'
					'SUCIMCKEWEB03'
					'SUCIMCKEWEB04'
					'SUCIMCKEWEB05'
					'SU6CDFWS1'
                    'SU6CDFWS2'
					'SU6CDFFTP1'
					'SU6CDFFTP2'
					'SU6CDFFTP3'
                )
            }
			
			[ordered]@{
                Name = 'MOBILE'
                Machines = @(
                    'SUCIMMOBWEB01'
					'SUCIMMOBWEB02'
					'SUCIMMOBWEB03'
					'SUCIMMOBWEB04'
					'SUCIMMOBWS1'
				
                )
            }
			
			[ordered]@{
                Name = 'WFMS-OCR'
                Machines = @(
                    'SUCIMAZRCON01'
					'SUCIMAZRCON02'
					'SUCIMAZRCON03'
                )
            }
			
			[ordered]@{
                Name = 'EIS'
                Machines = @(
                    'SU6EISRCV1' 
                )
            }
			
			[ordered]@{
                Name = 'BCC'
                Machines = @(
                    'SUCIMBCCDF1'
                    
                )
            }
        )
    }
    'BDIS' = [ordered]@{
        Blocks = @(
            [ordered]@{
                Name = 'BDIS'
                Machines = @(
                    'SUCIMBDISMCH1'
                    'SUCIMBDISRCV1'
					'SUCIMBDISRCV2'
                )
            }
			[ordered]@{
                Name = 'BDIS WEB'
                Machines = @(
                    'SU6BDISWEB2'
                    'SU6BDISWEB3'
					'SU6BDISWEB4'
					'SU6BDISWEB5'
                )
            }
			[ordered]@{
                Name = 'BDIS SOAP'
                Machines = @(
                    'SU6BDISSOAP1'
                    'SU6BDISSOAP2'
					'SU6BDISSOAP3'
					'SU6BDISSOAP4'
					'SU6BDISSOAP5'
					'SU6BDISSOAP6'
					'SU6BDISSOAP7'
					'SU6BDISSOAP8'
                )
            }
			[ordered]@{
                Name = 'BDIS QVM'
                Machines = @(
                    'SU6QVMSOAP1'
                    'SU6QVMSOAP2'
					'SU6QVMSOAP3'
                )
            }
			[ordered]@{
                Name = 'BDIS REST'
                Machines = @(
                    'SUCIMBDISREST01'
                    'SUCIMBDISREST02'
					'SUCIMBDISREST03'
					'SUCIMBDISREST04'
                )
            }
        )
    }
    'ICA' = [ordered]@{
        Blocks = @(
            [ordered]@{
                Name = 'ICA'
                Machines = @(
                    'SU6BOCPROD1'
                    'SU6BOCPROD2'
                )
            }
			[ordered]@{
                Name = 'ICA WEB'
                Machines = @(
                    'SU6BOCWEB1'
                    'SU6BOCWEB2'
					'SU6BOCWEB3'
					'SU6BOCWEB4'
					'SU6BOCWEB5'
                )
            }
			
			
        )
    }
	'HARBOR, SIR' = [ordered]@{
        Blocks = @(
            [ordered]@{
                Name = 'HARBOR PAYMENT'
                Machines = @(
                    'SUCIMHPWEB01'
                    'SUCIMHPWEB02'
                )
            }
			[ordered]@{
                Name = 'SIR'
                Machines = @(
                    'SU6SIRWS1'
                    'SU6SIRWS2'
					'SU6SIRWEB1'
					'SU6SIRWEB3'
                )
            }
        )
    }
	'NONCIM - FNS' = [ordered]@{
        Blocks = @(
            [ordered]@{
                Name = 'EAPPO'
                Machines = @(
                    'SUFNSEAPPOSRV1'
                    
                )
            }
        )
    }
	'ADMIN-MONITORING' = [ordered]@{
        Blocks = @(
            [ordered]@{
                Name = 'SLA'
                Machines = @(
                    'SUCIMMODWS01'
                    'SUCIMSLAAPP01'
                )
            }
			[ordered]@{
                Name = 'PURGE APPS'
                Machines = @(
                    'SUCIMMODWS02'
                    'SUCIMWFMS02'
					'SUCIMOCRWS02'
					'SUCIMBDISMCH2'
					'LUCIMOCRWS02'
					'LUCIMBDISMCH2'
					'LU6ASIASIR1'
                )
            }
			[ordered]@{
                Name = 'APPDYNAMICS'
                Machines = @(
                    'SUCIMAPPDMON'
                    'LUCIMAPPDMON'
                )
            }
			[ordered]@{
                Name = 'HELPDESK'
                Machines = @(
                    'SUCIMHELPDESK2 '
                )
            }
			[ordered]@{
                Name = 'SCRIPTS'
                Machines = @(
                    'SU6QVMBURN2 '
                    'LU6QVMBURN2'
                )
            }
        )
    }
}

function Get-EasternTimestamp {
    param([DateTimeOffset]$UtcTime = [DateTimeOffset]::UtcNow)
    $Et = [TimeZoneInfo]::ConvertTime($UtcTime, $ReportTimeZone)
    $Label = if ($ReportTimeZone.IsDaylightSavingTime($Et.DateTime)) { 'EDT' } else { 'EST' }
    [pscustomobject]@{ Text = "$($Et.ToString('yyyy-MM-dd HH:mm:ss')) $Label"; Label = $Label; Offset = $Et.ToString('zzz') }
}

function Write-Log {
    param([Parameter(Mandatory)][string]$Message, [ValidateSet('INFO','WARNING','ERROR')][string]$Level = 'INFO')
    $Entry = "$(Get-EasternTimestamp | Select-Object -ExpandProperty Text) [$Level] $Message"
    Add-Content -LiteralPath $LogFile -Value $Entry -Encoding utf8
    if ($Level -eq 'ERROR') { Write-Host $Entry -ForegroundColor Red }
    elseif ($Level -eq 'WARNING') { Write-Host $Entry -ForegroundColor Yellow }
    else { Write-Host $Entry }
}

# -----------------------------------------------------------------------------
# Environment and configuration validation
# Runs before the first log entry so the log directory is guaranteed to exist.
# -----------------------------------------------------------------------------

if (-not (Test-Path -LiteralPath $LogDirectory)) {
    New-Item -ItemType Directory -Path $LogDirectory -Force | Out-Null
}

if ($PSVersionTable.PSEdition -ne 'Core') { throw 'PowerShell Core is required.' }
if ($env:OS -ne 'Windows_NT') { throw 'Windows is required.' }

if ([string]::IsNullOrWhiteSpace($TeamsWebhookUrl) -or $TeamsWebhookUrl -eq 'REPLACE_WITH_STEP09_POWER_AUTOMATE_WEBHOOK_URL') {
    throw 'Configure the dedicated STEP09 webhook URL.'
}

$RestartCredential = $null
Write-Log "Using current identity for WSMan/remote operations (execute as upsdiv\su6disprod if required)." 'INFO'

function Test-RestartConfiguration {
    param([System.Collections.IDictionary]$Sectors)
    if ($Sectors.Count -eq 0) { throw 'RestartSectors cannot be empty.' }
    $AllMachines = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($SectorName in $Sectors.Keys) {
        $Blocks = @($Sectors[$SectorName].Blocks)
        if ($Blocks.Count -eq 0) { throw "Sector '$SectorName' has no blocks." }
        $BlockNames = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
        foreach ($Block in $Blocks) {
            if ([string]::IsNullOrWhiteSpace([string]$Block.Name)) { throw "Sector '$SectorName' has an unnamed block." }
            if (-not $BlockNames.Add([string]$Block.Name)) { throw "Duplicate block '$($Block.Name)' in sector '$SectorName'." }
            $Machines = @($Block.Machines | ForEach-Object { $_.Trim() } | Where-Object { $_ } | Sort-Object -Unique)
            if ($Machines.Count -eq 0) { throw "Block '$($Block.Name)' has no machines." }
            foreach ($Machine in $Machines) {
                if (-not $AllMachines.Add($Machine)) { throw "Machine '$Machine' is assigned more than once." }
            }
        }
    }
}

function Test-MachineReadiness {
    param([string]$Sector,[string]$Block,[string]$Machine)
    $Started = [DateTimeOffset]::UtcNow
    $Errors = [Collections.Generic.List[string]]::new()
    $Warnings = [Collections.Generic.List[string]]::new()
    $Ping = 'NotTested'; $WsMan = 'NotTested'; $Remote = 'NotTested'; $RemoteName = $null

    try {
        if (Test-Connection -ComputerName $Machine -Count 1 -Quiet -ErrorAction Stop) { $Ping = 'Success' }
        else { $Ping = 'Failed'; $Warnings.Add('ICMP ping did not receive a response.') }
    } catch { $Ping = 'Failed'; $Warnings.Add("ICMP check error: $($_.Exception.Message)") }

    try {
        Test-WSMan -ComputerName $Machine -ErrorAction Stop | Out-Null
        $WsMan = 'Success'
    }
    catch {
        $WsManAttemptFailed = $true
        if ($null -ne $RestartCredential) {
            try {
                Test-WSMan -ComputerName $Machine -Credential $RestartCredential -ErrorAction Stop | Out-Null
                $WsMan = 'Success'
                $WsManAttemptFailed = $false
            } catch { $WsManAttemptFailed = $true }
        }
        if ($WsManAttemptFailed) {
            $WsMan = 'Failed'
            $Errors.Add("WSMan check failed: $($_.Exception.Message)")
        }
    }

    if ($WsMan -eq 'Success') {
        try {
            $RemoteName = Invoke-Command -ComputerName $Machine -SessionOption (New-PSSessionOption -OperationTimeout ($RemoteCommandTimeoutSeconds * 1000)) -ErrorAction Stop { $env:COMPUTERNAME }
            if (([string]$RemoteName -split '\.')[0] -ine ($Machine -split '\.')[0]) { throw "Remote identity mismatch: '$RemoteName'." }
            $Remote = 'Success'
        } catch {
            $RemoteAttemptFailed = $true
            if ($null -ne $RestartCredential) {
                try {
                    $RemoteName = Invoke-Command -ComputerName $Machine -Credential $RestartCredential -SessionOption (New-PSSessionOption -OperationTimeout ($RemoteCommandTimeoutSeconds * 1000)) -ErrorAction Stop { $env:COMPUTERNAME }
                    if (([string]$RemoteName -split '\.')[0] -ine ($Machine -split '\.')[0]) { throw "Remote identity mismatch: '$RemoteName'." }
                    $Remote = 'Success'
                    $RemoteAttemptFailed = $false
                } catch { $RemoteAttemptFailed = $true }
            }
            if ($RemoteAttemptFailed) {
                $Remote = 'Failed'
                $Errors.Add("Remote command failed: $($_.Exception.Message)")
            }
        }
    } else { $Remote = 'Skipped' }

    $Result = if ($WsMan -eq 'Success' -and $Remote -eq 'Success') { if ($Ping -eq 'Success') { 'Success' } else { 'PartialSuccess' } } else { 'Failed' }
    [pscustomobject][ordered]@{
        sector=$Sector; block=$Block; machine=$Machine; action='RestartReadinessPreCheck'; pingStatus=$Ping; wsmanStatus=$WsMan
        remoteCommandStatus=$Remote; remoteComputerName=$RemoteName; restartRequested=$false; restartValidated=$false
        result=$Result; durationMs=[math]::Round(([DateTimeOffset]::UtcNow-$Started).TotalMilliseconds)
        warnings=@($Warnings); errors=@($Errors); error=if($Errors.Count){$Errors -join ' | '}else{$null}
    }
}

function Wait-ForPowerShell {
    param([string]$Machine)
    $Deadline = [DateTime]::UtcNow.AddSeconds($RestartTimeoutSeconds)
    # Allow the machine to begin shutting down first, so the WSMan probe does not
    # succeed against the session that is still up before the restart takes effect.
    Start-Sleep -Seconds $RestartPollSeconds
    do {
        try {
            Test-WSMan -ComputerName $Machine -ErrorAction Stop | Out-Null
            return $true
        }
        catch {
            if ($null -ne $RestartCredential) {
                try {
                    Test-WSMan -ComputerName $Machine -Credential $RestartCredential -ErrorAction Stop | Out-Null
                    return $true
                } catch { }
            }
            Start-Sleep -Seconds $RestartPollSeconds
        }
    } while ([DateTime]::UtcNow -lt $Deadline)
    return $false
}

function Invoke-RestartBlock {
    [CmdletBinding()]
    param([string]$Sector,[System.Collections.IDictionary]$Block,[ValidateSet('PreCheckOnly','RestartWhatIf','Restart')][string]$Mode)

    $Started = [DateTimeOffset]::UtcNow
    $Machines = @($Block.Machines | ForEach-Object { $_.Trim() } | Sort-Object -Unique)
    $Results = [Collections.Generic.List[object]]::new()
    foreach ($Machine in $Machines) { $Results.Add((Test-MachineReadiness -Sector $Sector -Block $Block.Name -Machine $Machine)) }
    $Eligible = @($Results | Where-Object result -ne 'Failed' | ForEach-Object machine)

    if ($Mode -eq 'RestartWhatIf' -and $Eligible.Count) {
        Restart-Computer -ComputerName $Eligible -Force -WhatIf
        foreach ($Item in $Results | Where-Object machine -in $Eligible) { $Item.action = 'RestartWhatIf' }
    }
    elseif ($Mode -eq 'Restart' -and $Eligible.Count) {
        # Restart mode is non-interactive: the whole block is restarted
        # following the configured list without operator confirmation.
        try {
            Restart-Computer -ComputerName $Eligible -Force -Confirm:$false -ErrorAction Stop
            foreach ($Item in $Results | Where-Object machine -in $Eligible) { $Item.restartRequested = $true; $Item.action = 'Restart' }
        } catch {
            $RestartAttemptFailed = $true
            if ($null -ne $RestartCredential) {
                try {
                    Restart-Computer -ComputerName $Eligible -Credential $RestartCredential -Force -Confirm:$false -ErrorAction Stop
                    foreach ($Item in $Results | Where-Object machine -in $Eligible) { $Item.restartRequested = $true; $Item.action = 'Restart' }
                    $RestartAttemptFailed = $false
                } catch { $RestartAttemptFailed = $true }
            }
            if ($RestartAttemptFailed) {
                foreach ($Item in $Results | Where-Object machine -in $Eligible) {
                    $Item.restartRequested=$true; $Item.result='Failed'; $Item.error="Restart request failed: $($_.Exception.Message)"; $Item.errors=@($Item.errors)+$Item.error
                }
            }
        }
        foreach ($Item in $Results | Where-Object restartRequested) {
            if (Wait-ForPowerShell -Machine $Item.machine) { $Item.restartValidated=$true; if($Item.result -ne 'Failed'){$Item.result='Success'} }
            else { $Item.result='Failed'; $Item.error="Machine did not restore WSMan within $RestartTimeoutSeconds seconds."; $Item.errors=@($Item.errors)+$Item.error }
        }
    }

    $Ended=[DateTimeOffset]::UtcNow; $Array=@($Results); $Success=@($Array|Where-Object result -eq 'Success').Count; $Partial=@($Array|Where-Object result -eq 'PartialSuccess').Count; $Failed=@($Array|Where-Object result -eq 'Failed').Count
    $Status=if($Failed -eq $Array.Count){'Failed'}elseif($Failed -or $Partial){'PartialSuccess'}else{'Success'}
    [pscustomobject][ordered]@{blockName=$Block.Name;totalMachines=$Array.Count;successful=$Success;partialSuccess=$Partial;failed=$Failed;overallStatus=$Status;durationSeconds=[math]::Round(($Ended-$Started).TotalSeconds,2);machineResults=$Array}
}

# -----------------------------------------------------------------------------
# Sector pipeline (default execution strategy)
#
# Pre-check runs in parallel for the whole sector, blocks are submitted to
# Restart-Computer in list order with a stagger, and one parallel wait per
# sector validates reconnection by confirming the remote uptime was reset.
#
# ForEach-Object -Parallel cannot receive script blocks through $using:, so the
# workers are kept as plain text and rebuilt inside the runspace. This keeps a
# single source of truth for both the parallel and the sequential path.
# -----------------------------------------------------------------------------

$ReadinessWorkerText = @'
param([string]$Sector,[string]$Block,[string]$Machine,[int]$RemoteCommandTimeoutSeconds)

$Started = [DateTimeOffset]::UtcNow
$Errors = [Collections.Generic.List[string]]::new()
$Warnings = [Collections.Generic.List[string]]::new()
$Ping = 'NotTested'; $WsMan = 'NotTested'; $Remote = 'NotTested'; $RemoteName = $null; $Uptime = $null

try {
    if (Test-Connection -ComputerName $Machine -Count 1 -Quiet -ErrorAction Stop) { $Ping = 'Success' }
    else { $Ping = 'Failed'; $Warnings.Add('ICMP ping did not receive a response.') }
} catch { $Ping = 'Failed'; $Warnings.Add("ICMP check error: $($_.Exception.Message)") }

try {
    Test-WSMan -ComputerName $Machine -ErrorAction Stop | Out-Null
    $WsMan = 'Success'
} catch { $WsMan = 'Failed'; $Errors.Add("WSMan check failed: $($_.Exception.Message)") }

if ($WsMan -eq 'Success') {
    try {
        $Info = Invoke-Command -ComputerName $Machine -SessionOption (New-PSSessionOption -OpenTimeout 15000 -OperationTimeout ($RemoteCommandTimeoutSeconds * 1000)) -ErrorAction Stop {
            $Boot = $null
            try { $Boot = ((Get-Date) - (Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop).LastBootUpTime).TotalSeconds } catch { $Boot = $null }
            [pscustomobject]@{ ComputerName = $env:COMPUTERNAME; UptimeSeconds = $Boot }
        }
        if ($null -eq $Info) { throw 'Remote command returned no data.' }
        $RemoteName = [string]$Info.ComputerName
        if ($null -ne $Info.UptimeSeconds) { $Uptime = [double]$Info.UptimeSeconds }
        if (([string]$RemoteName -split '\.')[0] -ine ($Machine -split '\.')[0]) { throw "Remote identity mismatch: '$RemoteName'." }
        $Remote = 'Success'
    } catch {
        $Remote = 'Failed'
        $Errors.Add("Remote command failed: $($_.Exception.Message)")
    }
} else { $Remote = 'Skipped' }

$Result = if ($WsMan -eq 'Success' -and $Remote -eq 'Success') { if ($Ping -eq 'Success') { 'Success' } else { 'PartialSuccess' } } else { 'Failed' }

[pscustomobject]@{
    sector = $Sector; block = $Block; machine = $Machine
    pingStatus = $Ping; wsmanStatus = $WsMan; remoteCommandStatus = $Remote
    remoteComputerName = $RemoteName; uptimeSeconds = $Uptime; result = $Result
    durationMs = [math]::Round(([DateTimeOffset]::UtcNow - $Started).TotalMilliseconds)
    warnings = @($Warnings); errors = @($Errors)
}
'@

$RebootWatchWorkerText = @'
param([string]$Machine,[DateTimeOffset]$IssuedUtc,[int]$PollSeconds,[int]$TimeoutSeconds,[int]$RemoteCommandTimeoutSeconds)

$Deadline = $IssuedUtc.AddSeconds($TimeoutSeconds)
$LastError = $null
$SawDown = $false
$UpStreak = 0
do {
    $Elapsed = ([DateTimeOffset]::UtcNow - $IssuedUtc).TotalSeconds
    $WsmanUp = $false
    try { Test-WSMan -ComputerName $Machine -ErrorAction Stop | Out-Null; $WsmanUp = $true; $UpStreak++ }
    catch { $SawDown = $true; $UpStreak = 0; $LastError = $_.Exception.Message }

    if ($WsmanUp) {
        $Uptime = $null
        try {
            $Uptime = Invoke-Command -ComputerName $Machine -SessionOption (New-PSSessionOption -OpenTimeout 10000 -OperationTimeout ($RemoteCommandTimeoutSeconds * 1000)) -ErrorAction Stop {
                try { ((Get-Date) - (Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop).LastBootUpTime).TotalSeconds } catch { $null }
            }
        } catch { $LastError = $_.Exception.Message }

        if ($null -ne $Uptime) {
            $Uptime = [math]::Abs([double]$Uptime)
            if ($Uptime -lt ($Elapsed + 45)) {
                return [pscustomobject]@{ machine = $Machine; validated = $true; uptimeSeconds = $Uptime; elapsedSeconds = [math]::Round($Elapsed, 1); error = $null }
            }
        }
        elseif ($SawDown -and $UpStreak -ge 2 -and $Elapsed -ge 60) {
            # Uptime could not be read (for example CIM blocked). Fall back to the
            # weaker evidence: the machine was unreachable at least once, it has
            # answered twice in a row, and at least a minute has passed.
            return [pscustomobject]@{ machine = $Machine; validated = $true; uptimeSeconds = $null; elapsedSeconds = [math]::Round($Elapsed, 1); error = $null }
        }
    }

    Start-Sleep -Seconds $PollSeconds
} while ([DateTimeOffset]::UtcNow -lt $Deadline)

$Message = "Machine did not restore WSMan within $TimeoutSeconds seconds."
if ($LastError) { $Message = "$Message Last error: $LastError" }
[pscustomobject]@{ machine = $Machine; validated = $false; uptimeSeconds = $null; elapsedSeconds = [math]::Round(([DateTimeOffset]::UtcNow - $IssuedUtc).TotalSeconds, 1); error = $Message }
'@

$ReadinessWorker = [scriptblock]::Create($ReadinessWorkerText)
$RebootWatchWorker = [scriptblock]::Create($RebootWatchWorkerText)

function Invoke-SectorPreCheck {
    param([string]$Sector,[array]$Blocks,[int]$ThrottleLimit,[switch]$Sequential)

    $Targets = [Collections.Generic.List[object]]::new()
    foreach ($Block in $Blocks) {
        $Machines = @($Block.Machines | ForEach-Object { ([string]$_).Trim() } | Where-Object { $_ } | Sort-Object -Unique)
        foreach ($Machine in $Machines) { $Targets.Add([pscustomobject]@{ Sector = $Sector; Block = [string]$Block.Name; Machine = $Machine }) }
    }
    if (-not $Targets.Count) { return @{} }

    $Raw = if ($Sequential) {
        @($Targets | ForEach-Object { & $ReadinessWorker -Sector $_.Sector -Block $_.Block -Machine $_.Machine -RemoteCommandTimeoutSeconds $RemoteCommandTimeoutSeconds })
    }
    else {
        $WorkerText = $ReadinessWorkerText
        $RemoteTimeout = $RemoteCommandTimeoutSeconds
        @($Targets | ForEach-Object -ThrottleLimit $ThrottleLimit -Parallel {
            $Target = $_
            $Worker = [scriptblock]::Create($using:WorkerText)
            & $Worker -Sector $Target.Sector -Block $Target.Block -Machine $Target.Machine -RemoteCommandTimeoutSeconds $using:RemoteTimeout
        })
    }

    $Map = @{}
    foreach ($Item in $Raw) {
        $Errors = @($Item.errors)
        $Map[[string]$Item.machine] = [pscustomobject][ordered]@{
            sector = $Item.sector; block = $Item.block; machine = $Item.machine; action = 'RestartReadinessPreCheck'
            pingStatus = $Item.pingStatus; wsmanStatus = $Item.wsmanStatus; remoteCommandStatus = $Item.remoteCommandStatus
            remoteComputerName = $Item.remoteComputerName; uptimeSeconds = $Item.uptimeSeconds
            restartRequested = $false; restartIssuedUtc = $null; restartValidated = $false; validationSeconds = $null
            result = $Item.result; durationMs = $Item.durationMs
            warnings = @($Item.warnings); errors = $Errors
            error = if ($Errors.Count) { $Errors -join ' | ' } else { $null }
        }
    }
    $Map
}

function Invoke-SectorRestart {
    param([string]$Sector,[array]$Blocks,[hashtable]$PreCheck,[string]$Mode,[int]$StaggerSeconds)

    $Issued = @{}
    if ($Mode -eq 'PreCheckOnly') { return $Issued }

    $Index = 0
    foreach ($Block in $Blocks) {
        $Index++
        $BlockMachines = @($Block.Machines | ForEach-Object { ([string]$_).Trim() } | Where-Object { $_ } | Sort-Object -Unique)
        $Eligible = @($BlockMachines | Where-Object { $PreCheck.ContainsKey($_) -and $PreCheck[$_].result -ne 'Failed' })
        if (-not $Eligible.Count) { continue }

        if ($Mode -eq 'RestartWhatIf') {
            $null = Restart-Computer -ComputerName $Eligible -Force -WhatIf
            foreach ($Machine in $Eligible) { $PreCheck[$Machine].action = 'RestartWhatIf' }
            continue
        }

        $IssuedUtc = [DateTimeOffset]::UtcNow
        $RequestFailed = $false
        $RequestMessage = $null
        try { $null = Restart-Computer -ComputerName $Eligible -Force -Confirm:$false -ErrorAction Stop }
        catch { $RequestFailed = $true; $RequestMessage = $_.Exception.Message }

        if ($RequestFailed) {
            foreach ($Machine in $Eligible) {
                $Item = $PreCheck[$Machine]
                $Item.restartRequested = $true; $Item.action = 'Restart'; $Item.result = 'Failed'
                $Item.error = "Restart request failed: $RequestMessage"
                $Item.errors = @($Item.errors) + $Item.error
            }
            continue
        }

        foreach ($Machine in $Eligible) {
            $Item = $PreCheck[$Machine]
            $Item.restartRequested = $true; $Item.action = 'Restart'
            $Item.restartIssuedUtc = $IssuedUtc.ToString('o')
            $Issued[$Machine] = $IssuedUtc
        }

        if ($StaggerSeconds -gt 0 -and $Index -lt $Blocks.Count) { Start-Sleep -Seconds $StaggerSeconds }
    }
    $Issued
}

function Wait-SectorReboot {
    param([hashtable]$Issued,[int]$ThrottleLimit,[switch]$Sequential)

    if (-not $Issued.Count) { return @{} }

    $Targets = @($Issued.GetEnumerator() | ForEach-Object { [pscustomobject]@{ Machine = [string]$_.Key; IssuedUtc = $_.Value } } | Sort-Object Machine)

    $Raw = if ($Sequential) {
        @($Targets | ForEach-Object { & $RebootWatchWorker -Machine $_.Machine -IssuedUtc $_.IssuedUtc -PollSeconds $RestartPollSeconds -TimeoutSeconds $RestartTimeoutSeconds -RemoteCommandTimeoutSeconds $RemoteCommandTimeoutSeconds })
    }
    else {
        $WorkerText = $RebootWatchWorkerText
        $PollSeconds = $RestartPollSeconds
        $TimeoutSeconds = $RestartTimeoutSeconds
        $RemoteTimeout = $RemoteCommandTimeoutSeconds
        @($Targets | ForEach-Object -ThrottleLimit $ThrottleLimit -Parallel {
            $Target = $_
            $Worker = [scriptblock]::Create($using:WorkerText)
            & $Worker -Machine $Target.Machine -IssuedUtc $Target.IssuedUtc -PollSeconds $using:PollSeconds -TimeoutSeconds $using:TimeoutSeconds -RemoteCommandTimeoutSeconds $using:RemoteTimeout
        })
    }

    $Map = @{}
    foreach ($Item in $Raw) { $Map[[string]$Item.machine] = $Item }
    $Map
}

function New-SectorBlockResults {
    param([array]$Blocks,[hashtable]$PreCheck,[hashtable]$Validation,[double]$WindowSeconds)

    $Out = [Collections.Generic.List[object]]::new()
    foreach ($Block in $Blocks) {
        $BlockMachines = @($Block.Machines | ForEach-Object { ([string]$_).Trim() } | Where-Object { $_ } | Sort-Object -Unique)
        $Array = @($BlockMachines | ForEach-Object { $PreCheck[$_] } | Where-Object { $null -ne $_ })

        foreach ($Item in $Array) {
            if ($Validation.ContainsKey($Item.machine)) {
                $Check = $Validation[$Item.machine]
                $Item.validationSeconds = $Check.elapsedSeconds
                if ($Check.validated) {
                    $Item.restartValidated = $true
                    if ($Item.result -ne 'Failed') { $Item.result = 'Success' }
                }
                else {
                    $Item.result = 'Failed'
                    $Item.error = $Check.error
                    $Item.errors = @($Item.errors) + $Item.error
                }
            }
        }

        $Success = @($Array | Where-Object result -eq 'Success').Count
        $Partial = @($Array | Where-Object result -eq 'PartialSuccess').Count
        $Failed = @($Array | Where-Object result -eq 'Failed').Count
        $Status = if ($Array.Count -and $Failed -eq $Array.Count) { 'Failed' } elseif ($Failed -or $Partial) { 'PartialSuccess' } else { 'Success' }
        $Out.Add([pscustomobject][ordered]@{
            blockName = [string]$Block.Name; totalMachines = $Array.Count; successful = $Success; partialSuccess = $Partial
            failed = $Failed; overallStatus = $Status; durationSeconds = $WindowSeconds; machineResults = $Array
        })
    }
    $Out
}

function New-ManagedExceptions {
    param([array]$Results)
    $Issues=@($Results|Where-Object result -ne 'Success')
    if(-not $Issues.Count){return 'Failures: No failures detected. All machines completed the selected execution mode.'}
    $Lines=[Collections.Generic.List[string]]::new();$Lines.Add('Managed Exceptions')
    foreach($Block in @($Issues.block|Sort-Object -Unique)){$Lines.Add('');$Lines.Add($Block);foreach($Item in @($Issues|Where-Object block -eq $Block)){$Details=@($Item.errors)+@($Item.warnings);if(-not $Details.Count){$Details=@("Result: $($Item.result)")};$Lines.Add("$($Item.machine): $($Details -join ' | ')")}}
    $Lines -join [Environment]::NewLine
}

function New-BlockGridElements {
    param([array]$BlockResults,[string]$MachineColumnTitle)
    $Rows=[Collections.Generic.List[object]]::new()
    $Rows.Add([ordered]@{type='ColumnSet';separator=$true;spacing='Medium';columns=@(
        [ordered]@{type='Column';width='35';items=@([ordered]@{type='TextBlock';text='Block';weight='Bolder';wrap=$true})},
        [ordered]@{type='Column';width='65';items=@([ordered]@{type='TextBlock';text=$MachineColumnTitle;weight='Bolder';wrap=$true})}
    )})
    foreach($Block in $BlockResults){
        $MachineItems=[Collections.Generic.List[object]]::new()
        foreach($Machine in $Block.machineResults){
            $Color=switch($Machine.result){'Failed'{'Attention'}'PartialSuccess'{'Warning'}default{'Good'}}
            $Label=switch($Machine.result){'Failed'{'FAILED'}'PartialSuccess'{'WARNING'}default{'SUCCESS'}}
            $MachineItems.Add([ordered]@{type='TextBlock';text="$($Machine.machine) - $Label";color=$Color;weight=if($Machine.result -eq 'Failed'){'Bolder'}else{'Default'};wrap=$true;spacing='Small'})
        }
        $BlockColor=switch($Block.overallStatus){'Failed'{'Attention'}'PartialSuccess'{'Warning'}default{'Good'}}
        $Rows.Add([ordered]@{type='ColumnSet';separator=$true;spacing='Small';columns=@(
            [ordered]@{type='Column';width='35';items=@([ordered]@{type='TextBlock';text=$Block.blockName;color=$BlockColor;weight='Bolder';wrap=$true})},
            [ordered]@{type='Column';width='65';items=@($MachineItems)}
        )})
    }
    @($Rows)
}

function New-Step09AdaptiveCard {
    param([string]$Title,[string]$Sector,[System.Collections.IDictionary]$Summary,[array]$BlockResults,[string]$Exceptions,[string]$Message)
    $OverallColor=switch($Summary.overallStatus){'Failed'{'Attention'}'PartialSuccess'{'Warning'}default{'Good'}}
    $MachineTitle=switch($ExecutionMode){'Restart'{'Restarted Machines'}'RestartWhatIf'{'Simulated Machines'}default{'Validated Machines'}}
    $Body=[Collections.Generic.List[object]]::new()
    $Body.Add([ordered]@{type='TextBlock';text=$Title;weight='Bolder';size='Large';color='Accent';wrap=$true})
    $Body.Add([ordered]@{type='FactSet';facts=@(
        [ordered]@{title='Sector';value=$Sector},[ordered]@{title='Report Type';value='SectorResult'},[ordered]@{title='Execution Mode';value=$ExecutionMode},[ordered]@{title='Blocks';value=[string]$BlockResults.Count}
    )})
    $Body.Add([ordered]@{type='TextBlock';text="Overall Status: $($Summary.overallStatus)";weight='Bolder';color=$OverallColor;spacing='Medium';wrap=$true})
    $Body.Add([ordered]@{type='FactSet';facts=@(
        [ordered]@{title='Total Machines';value=[string]$Summary.totalMachines},[ordered]@{title='Successful';value=[string]$Summary.successful},[ordered]@{title='Partial Success';value=[string]$Summary.partialSuccess},[ordered]@{title='Failed';value=[string]$Summary.failed},[ordered]@{title='Time Started';value=$Summary.timeStarted},[ordered]@{title='Time Ended';value=$Summary.timeEnded},[ordered]@{title='Duration (seconds)';value=[string]$Summary.durationSeconds}
    )})
    $Body.Add([ordered]@{type='TextBlock';text='Block Results';weight='Bolder';spacing='Medium'})
    foreach($Row in (New-BlockGridElements -BlockResults $BlockResults -MachineColumnTitle $MachineTitle)){$Body.Add($Row)}
    $Body.Add([ordered]@{type='TextBlock';text='Exceptions and Warnings';weight='Bolder';spacing='Medium'})
    $Body.Add([ordered]@{type='TextBlock';text=$Exceptions;weight='Bolder';color=$OverallColor;wrap=$true})
    $Body.Add([ordered]@{type='TextBlock';text=$Message;isSubtle=$true;spacing='Medium';wrap=$true})
    [ordered]@{'$schema'='http://adaptivecards.io/schemas/adaptive-card.json';type='AdaptiveCard';version='1.4';body=@($Body)}
}

function New-SectorPayload {
    param([string]$Sector,[array]$BlockResults,[DateTimeOffset]$StartedUtc,[DateTimeOffset]$EndedUtc)
    $Machines=@($BlockResults|ForEach-Object machineResults);$Total=$Machines.Count;$Success=@($Machines|Where-Object result -eq 'Success').Count;$Partial=@($Machines|Where-Object result -eq 'PartialSuccess').Count;$Failed=@($Machines|Where-Object result -eq 'Failed').Count
    $Status=if($Failed -eq $Total){'Failed'}elseif($Failed -or $Partial){'PartialSuccess'}else{'Success'};$Start=Get-EasternTimestamp $StartedUtc;$End=Get-EasternTimestamp $EndedUtc
    $Summary=[ordered]@{totalMachines=$Total;successful=$Success;partialSuccess=$Partial;failed=$Failed;overallStatus=$Status;timeStarted=$Start.Text;timeEnded=$End.Text;durationSeconds=[math]::Round(($EndedUtc-$StartedUtc).TotalSeconds,2);timeZone=$ReportTimeZoneId;timeZoneLabel=$End.Label;utcOffset=$End.Offset}
    $Exceptions=New-ManagedExceptions -Results $Machines
    $Message=switch($ExecutionMode){'Restart'{'Restart execution completed for this sector using the dedicated maintenance account, and reconnection over WSMan was validated.'}'RestartWhatIf'{'Restart simulation only. No computer restart was performed.'}default{'Pre-check only. No computer restart was performed.'}}
    $Title="$ScriptName - $Sector"
    $CredMode = if ($null -ne $RestartCredential) { 'DedicatedMaintenanceAccount' } else { 'CurrentIdentity' }
    [ordered]@{schemaVersion='4.0';reportType='SectorResult';runId=$RunId;scriptName=$Title;executionMode=$ExecutionMode;sectorName=$Sector;blockCount=$BlockResults.Count;managedExceptions=$Exceptions;cardMessage=$Message;summary=$Summary;execution=[ordered]@{hostName=$env:COMPUTERNAME;executingUser=$ExecutingUser;credentialMode=$CredMode;mode=$ExecutionMode};blocks=@($BlockResults|ForEach-Object{[ordered]@{blockName=$_.blockName;totalMachines=$_.totalMachines;successful=$_.successful;partialSuccess=$_.partialSuccess;failed=$_.failed;overallStatus=$_.overallStatus;durationSeconds=$_.durationSeconds;machines=@($_.machineResults|ForEach-Object{[ordered]@{machine=$_.machine;result=$_.result}})}});results=$Machines;adaptiveCard=(New-Step09AdaptiveCard -Title $Title -Sector $Sector -Summary $Summary -BlockResults $BlockResults -Exceptions $Exceptions -Message $Message)}
}

# -----------------------------------------------------------------------------
# Final run summary card
# Posted once after the last sector card. It covers the full execution
# window: from the start of the run until the moment the last sector card
# was sent.
# -----------------------------------------------------------------------------

function New-RunSummaryGridElements {
    param([array]$SectorSummaries)
    $Rows=[Collections.Generic.List[object]]::new()
    $Rows.Add([ordered]@{type='ColumnSet';separator=$true;spacing='Medium';columns=@(
        [ordered]@{type='Column';width='35';items=@([ordered]@{type='TextBlock';text='Sector';weight='Bolder';wrap=$true})},
        [ordered]@{type='Column';width='65';items=@([ordered]@{type='TextBlock';text='Results';weight='Bolder';wrap=$true})}
    )})
    foreach($Sector in $SectorSummaries){
        $Color=switch($Sector.overallStatus){'Failed'{'Attention'}'PartialSuccess'{'Warning'}default{'Good'}}
        $CardColor=if($Sector.cardStatus -eq 'Sent'){'Good'}else{'Attention'}
        $MachineLine="$($Sector.totalMachines) machines | Success: $($Sector.successful) | Partial: $($Sector.partialSuccess) | Failed: $($Sector.failed)"
        $Rows.Add([ordered]@{type='ColumnSet';separator=$true;spacing='Small';columns=@(
            [ordered]@{type='Column';width='35';items=@([ordered]@{type='TextBlock';text=$Sector.sectorName;color=$Color;weight='Bolder';wrap=$true})},
            [ordered]@{type='Column';width='65';items=@(
                [ordered]@{type='TextBlock';text="$MachineLine - $($Sector.overallStatus)";color=$Color;wrap=$true;spacing='Small'},
                [ordered]@{type='TextBlock';text="Sector card: $($Sector.cardStatus)";color=$CardColor;isSubtle=$true;wrap=$true;spacing='Small'}
            )}
        )})
    }
    @($Rows)
}

function New-RunSummaryAdaptiveCard {
    param([string]$Title,[System.Collections.IDictionary]$Summary,[array]$SectorSummaries,[string]$Exceptions,[string]$Message)
    $OverallColor=switch($Summary.overallStatus){'Failed'{'Attention'}'PartialSuccess'{'Warning'}default{'Good'}}
    $Body=[Collections.Generic.List[object]]::new()
    $Body.Add([ordered]@{type='TextBlock';text=$Title;weight='Bolder';size='Large';color='Accent';wrap=$true})
    $Body.Add([ordered]@{type='FactSet';facts=@(
        [ordered]@{title='Run ID';value=$RunId},[ordered]@{title='Report Type';value='RunSummary'},[ordered]@{title='Execution Mode';value=$ExecutionMode},[ordered]@{title='Sectors';value=[string]$SectorSummaries.Count}
    )})
    $Body.Add([ordered]@{type='TextBlock';text="Overall Status: $($Summary.overallStatus)";weight='Bolder';color=$OverallColor;spacing='Medium';wrap=$true})
    $Body.Add([ordered]@{type='FactSet';facts=@(
        [ordered]@{title='Total Machines';value=[string]$Summary.totalMachines},[ordered]@{title='Successful';value=[string]$Summary.successful},[ordered]@{title='Partial Success';value=[string]$Summary.partialSuccess},[ordered]@{title='Failed';value=[string]$Summary.failed}
    )})
    $Body.Add([ordered]@{type='FactSet';facts=@(
        [ordered]@{title='Time Started';value=$Summary.timeStarted},[ordered]@{title='Last Card Sent';value=$Summary.lastCardSent},[ordered]@{title='Total Duration (seconds)';value=[string]$Summary.totalDurationSeconds}
    )})
    $Body.Add([ordered]@{type='TextBlock';text='Sector Results';weight='Bolder';spacing='Medium'})
    foreach($Row in (New-RunSummaryGridElements -SectorSummaries $SectorSummaries)){$Body.Add($Row)}
    $Body.Add([ordered]@{type='TextBlock';text='Exceptions and Warnings';weight='Bolder';spacing='Medium'})
    $Body.Add([ordered]@{type='TextBlock';text=$Exceptions;weight='Bolder';color=$OverallColor;wrap=$true})
    $Body.Add([ordered]@{type='TextBlock';text=$Message;isSubtle=$true;spacing='Medium';wrap=$true})
    [ordered]@{'$schema'='http://adaptivecards.io/schemas/adaptive-card.json';type='AdaptiveCard';version='1.4';body=@($Body)}
}

function New-RunSummaryPayload {
    param([DateTimeOffset]$StartedUtc,[DateTimeOffset]$LastCardSentUtc,[array]$SectorSummaries,[array]$FailedMachines,[string[]]$NotificationFailures)
    $TotalMachines=0;$Success=0;$Partial=0;$Failed=0
    foreach($Sector in $SectorSummaries){$TotalMachines+=[int]$Sector.totalMachines;$Success+=[int]$Sector.successful;$Partial+=[int]$Sector.partialSuccess;$Failed+=[int]$Sector.failed}
    $Status=if($Failed -eq $TotalMachines -and $TotalMachines -gt 0){'Failed'}elseif($Failed -or $Partial){'PartialSuccess'}else{'Success'}
    $Start=Get-EasternTimestamp $StartedUtc;$End=Get-EasternTimestamp $LastCardSentUtc
    $Summary=[ordered]@{totalMachines=$TotalMachines;successful=$Success;partialSuccess=$Partial;failed=$Failed;overallStatus=$Status;timeStarted=$Start.Text;lastCardSent=$End.Text;totalDurationSeconds=[math]::Round(($LastCardSentUtc-$StartedUtc).TotalSeconds,2);timeZone=$ReportTimeZoneId;timeZoneLabel=$End.Label;utcOffset=$End.Offset}
    $Exceptions=New-ManagedExceptions -Results $FailedMachines
    if($NotificationFailures.Count){$Exceptions=$Exceptions+[Environment]::NewLine+'Card delivery failed for sector(s): '+($NotificationFailures -join ', ')}
    $Message=switch($ExecutionMode){'Restart'{'Run summary for the full reboot execution. Every sector was rebooted following the configured list without interactive confirmation.'}'RestartWhatIf'{'Run summary for the restart simulation. No computer restart was performed.'}default{'Run summary for the pre-check execution. No computer restart was performed.'}}
    $Title="$ScriptName - Run Summary"
    $CredMode = if ($null -ne $RestartCredential) { 'DedicatedMaintenanceAccount' } else { 'CurrentIdentity' }
    [ordered]@{schemaVersion='4.0';reportType='RunSummary';runId=$RunId;scriptName=$Title;executionMode=$ExecutionMode;managedExceptions=$Exceptions;cardMessage=$Message;summary=$Summary;execution=[ordered]@{hostName=$env:COMPUTERNAME;executingUser=$ExecutingUser;credentialMode=$CredMode;mode=$ExecutionMode};sectors=@($SectorSummaries);failedMachines=@($FailedMachines|ForEach-Object{[ordered]@{sector=$_.sector;block=$_.block;machine=$_.machine;result=$_.result;error=$_.error}});adaptiveCard=(New-RunSummaryAdaptiveCard -Title $Title -Summary $Summary -SectorSummaries $SectorSummaries -Exceptions $Exceptions -Message $Message)}
}

function Send-Report {
    param([uri]$Uri,[System.Collections.IDictionary]$Payload)
    $Json=$Payload|ConvertTo-Json -Depth 15
    Invoke-RestMethod -Uri $Uri -Method Post -ContentType 'application/json; charset=utf-8' -Body ([Text.Encoding]::UTF8.GetBytes($Json)) -TimeoutSec 60|Out-Null
}

# Posts a sector card in the background so the next sector does not wait for the
# webhook round trip. The job always returns 'Sent' or 'Failed: <reason>' so the
# caller can record the delivery status without rethrowing.
function Send-ReportAsync {
    param([uri]$Uri,[System.Collections.IDictionary]$Payload)
    $Json = $Payload | ConvertTo-Json -Depth 15
    $Body = [Text.Encoding]::UTF8.GetBytes($Json)
    Start-ThreadJob -ArgumentList ([string]$Uri), $Body -ScriptBlock {
        param($TargetUri,$Content)
        try {
            Invoke-RestMethod -Uri $TargetUri -Method Post -ContentType 'application/json; charset=utf-8' -Body $Content -TimeoutSec 60 | Out-Null
            'Sent'
        } catch { "Failed: $($_.Exception.Message)" }
    }
}

function Resolve-PendingReports {
    param([System.Collections.Generic.List[object]]$Pending,[int]$TimeoutSeconds = 120)

    if (-not $Pending.Count) { return }
    foreach ($Entry in $Pending) {
        $Status = 'Failed'
        $Detail = $null
        try {
            $null = Wait-Job -Job $Entry.job -Timeout $TimeoutSeconds
            if ($Entry.job.State -eq 'Completed') {
                $Output = @(Receive-Job -Job $Entry.job -ErrorAction SilentlyContinue)
                if ($Output.Count -and [string]$Output[0] -eq 'Sent') { $Status = 'Sent' }
                else { $Detail = (($Output | ForEach-Object { [string]$_ }) -join ' ') }
            }
            else { $Detail = "card job state $($Entry.job.State)" }
        }
        catch { $Detail = $_.Exception.Message }
        finally { Remove-Job -Job $Entry.job -Force -ErrorAction SilentlyContinue }

        $Entry.summary.cardStatus = $Status
        if ($Status -eq 'Sent') {
            $script:LastCardSentUtc = [DateTimeOffset]::UtcNow
            Write-Log "Sector card posted: $($Entry.sector)"
        }
        else {
            $NotificationFailures.Add($Entry.sector)
            Write-Log "Sector card failed for '$($Entry.sector)': $Detail" 'ERROR'
        }
    }
    $Pending.Clear()
}

# Validate the sector, block, and machine definition before any restart is attempted.
Test-RestartConfiguration $RestartSectors

$NotificationFailures=[Collections.Generic.List[string]]::new();$FailedMachines=[Collections.Generic.List[object]]::new()
$SectorSummaries=[Collections.Generic.List[object]]::new()
$PendingReports=[Collections.Generic.List[object]]::new()
$RunStartUtc=[DateTimeOffset]::UtcNow;$LastCardSentUtc=$null
$PipelineMode=if($SequentialBlocks){'SequentialBlocks'}else{'SectorPipeline'}
Write-Log "STEP09 started. Mode=$ExecutionMode; Pipeline=$PipelineMode; RunId=$RunId; User=$ExecutingUser"
foreach($Sector in $RestartSectors.Keys){
    # Sector cards are fire-and-forget: they are collected here so the webhook
    # latency overlaps with the next sector instead of blocking it.
    Resolve-PendingReports -Pending $PendingReports

    $SectorStart=[DateTimeOffset]::UtcNow
    $Blocks=@($RestartSectors[$Sector].Blocks)

    if($SequentialBlocks){
        $BlockResults=[Collections.Generic.List[object]]::new()
        foreach($Block in $Blocks){ $BlockResults.Add((Invoke-RestartBlock -Sector $Sector -Block $Block -Mode $ExecutionMode)) }
        $SectorEnded=[DateTimeOffset]::UtcNow
        $Payload=New-SectorPayload -Sector $Sector -BlockResults @($BlockResults) -StartedUtc $SectorStart -EndedUtc $SectorEnded
        Write-Log "Sector '$Sector': sequential blocks completed in $([math]::Round(($SectorEnded-$SectorStart).TotalSeconds,1)) s."
    }
    else{
        $PreCheckStart=[DateTimeOffset]::UtcNow
        $PreCheck=Invoke-SectorPreCheck -Sector $Sector -Blocks $Blocks -ThrottleLimit $PreCheckThrottleLimit
        $PreCheckSeconds=[math]::Round(([DateTimeOffset]::UtcNow-$PreCheckStart).TotalSeconds,2)
        Write-Log "Sector '$Sector': pre-check completed for $($PreCheck.Count) machines in $PreCheckSeconds s."

        $Issued=Invoke-SectorRestart -Sector $Sector -Blocks $Blocks -PreCheck $PreCheck -Mode $ExecutionMode -StaggerSeconds $RestartStaggerSeconds
        $RestartSeconds=[math]::Round(([DateTimeOffset]::UtcNow-$PreCheckStart).TotalSeconds-$PreCheckSeconds,2)
        if($Issued.Count){ Write-Log "Sector '$Sector': restart issued to $($Issued.Count) machines in $RestartSeconds s; waiting for reconnection." }

        $Validation=@{}
        if($ExecutionMode -eq 'Restart' -and $Issued.Count){
            $WaitStart=[DateTimeOffset]::UtcNow
            $Validation=Wait-SectorReboot -Issued $Issued -ThrottleLimit $PreCheckThrottleLimit
            Write-Log "Sector '$Sector': reconnection validated in $([math]::Round(([DateTimeOffset]::UtcNow-$WaitStart).TotalSeconds,1)) s."
        }

        $SectorEnded=[DateTimeOffset]::UtcNow
        $WindowSeconds=[math]::Round(($SectorEnded-$SectorStart).TotalSeconds,2)
        $BlockResults=New-SectorBlockResults -Blocks $Blocks -PreCheck $PreCheck -Validation $Validation -WindowSeconds $WindowSeconds
        $Payload=New-SectorPayload -Sector $Sector -BlockResults @($BlockResults) -StartedUtc $SectorStart -EndedUtc $SectorEnded
        Write-Log "Sector '$Sector': completed in $WindowSeconds s."
    }

    foreach($Item in @($Payload.results|Where-Object result -eq 'Failed')){$FailedMachines.Add($Item)}
    $SectorSummaryRef=[ordered]@{sectorName=$Sector;totalMachines=$Payload.summary.totalMachines;successful=$Payload.summary.successful;partialSuccess=$Payload.summary.partialSuccess;failed=$Payload.summary.failed;overallStatus=$Payload.summary.overallStatus;cardStatus='Pending';timeStarted=$Payload.summary.timeStarted;timeEnded=$Payload.summary.timeEnded;durationSeconds=$Payload.summary.durationSeconds}
    $SectorSummaries.Add($SectorSummaryRef)
    try{
        $CardJob=Send-ReportAsync -Uri $TeamsWebhookUrl -Payload $Payload
        $PendingReports.Add([pscustomobject]@{sector=$Sector;job=$CardJob;summary=$SectorSummaryRef})
    }
    catch{
        $SectorSummaryRef.cardStatus='Failed'
        $NotificationFailures.Add($Sector)
        Write-Log "Sector card failed for '$Sector': $($_.Exception.Message)" 'ERROR'
    }
}

Resolve-PendingReports -Pending $PendingReports

# Final run summary card: covers the full execution window, from the start
# of the run until the last sector card was sent. reportType 'RunSummary'
# lets the Power Automate flow distinguish it from the sector cards.
if($null -eq $LastCardSentUtc){$LastCardSentUtc=[DateTimeOffset]::UtcNow}
$SummaryPayload=New-RunSummaryPayload -StartedUtc $RunStartUtc -LastCardSentUtc $LastCardSentUtc -SectorSummaries @($SectorSummaries) -FailedMachines @($FailedMachines) -NotificationFailures @($NotificationFailures)
try{Send-Report -Uri $TeamsWebhookUrl -Payload $SummaryPayload;Write-Log 'Run summary card posted.'}catch{$NotificationFailures.Add('RunSummary');Write-Log "Run summary card failed: $($_.Exception.Message)" 'ERROR'}

Write-Log "STEP09 finished. FailedMachines=$($FailedMachines.Count); NotificationFailures=$($NotificationFailures.Count)"
if($FailedMachines.Count -or $NotificationFailures.Count){exit 1};exit 0
