#Requires -Version 7.4

<#
.SYNOPSIS
    Stops the BvSshServer service on grouped remote Windows servers.

.DESCRIPTION
    Runs in PRODUCTION mode. The script stops the BvSshServer service on each
    configured machine, then re-queries the service to validate that it reached
    the STOPPED state. The result is logged, grouped managed exceptions are
    built, and a JSON report is sent to the existing Power Automate HTTP
    trigger.

.POWERSHELL_VERSION
    Minimum required version: PowerShell 7.4 Core.
    Validated target version: PowerShell 7.6.3 Core.

.TIME_ZONE
    Report timestamps use Windows time zone ID "Eastern Standard Time".
    Windows automatically displays EST or EDT according to the execution date.
    UTC is retained internally only to calculate elapsed duration accurately.

.NOTES
    Execution mode: PRODUCTION.
    The BvSshServer service is stopped and its STOPPED state is validated.
#>

[CmdletBinding()]
param (
    # Default Power Automate HTTP trigger URL. It can be overridden at runtime.
    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$TeamsWebhookUrl = 'https://1d4fad50e8f7e1b0b1bebdb55a10c1.11.environment.api.powerplatform.com:443/powerautomate/automations/direct/cu/00/workflows/dd66eb6714e1404db01e1ed226fa67ab/triggers/manual/paths/invoke?api-version=1&sp=%2Ftriggers%2Fmanual%2Frun&sv=1.0&sig=PArpVoyO9cg8HWD7MNIUOGgLxzVnsHfMtxevrOkftBQ',

    # Local directory used to store timestamped execution logs.
    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$LogDirectory = 'C:\Maintenance\Logs'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# -----------------------------------------------------------------------------
# Script configuration
# -----------------------------------------------------------------------------

$ScriptName = 'MW Step 1 - Bitvise_Stop'
$ExecutionMode = 'Production'
$ServiceName = 'BvSshServer'

# Windows dynamically applies EST (UTC-05:00) or EDT (UTC-04:00).
$ReportTimeZoneId = 'Eastern Standard Time'
$ReportTimeZone = [System.TimeZoneInfo]::FindSystemTimeZoneById($ReportTimeZoneId)

# Logical machine groups. The ordered dictionary preserves report order.
$MachineGroups = [ordered]@{
    'CDF' = @(
        'SU6CDFFTP1'
        'SU6CDFFTP2'
        'SU6CDFFTP3'
    )
    'PAPERLESS' = @(
        'LUCIMPAPFTP1'
        'LUCIMPAPFTP2'
        'LUCIMPAPFTP3'
        'LUCIMPAPFTP4'
    )
    'CIM SERVERS' = @(
        'SUCIMFTP1'
        'SUCIMFTP2'
        'SUCIMFTP3'
    ) 
}

$RunStamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$LogFile = Join-Path -Path $LogDirectory -ChildPath "STEP1_$RunStamp.log"

# -----------------------------------------------------------------------------
# Logging
# -----------------------------------------------------------------------------

function Write-Log {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [string]$Message,

        [Parameter(Mandatory = $false)]
        [ValidateSet('INFO', 'WARNING', 'ERROR')]
        [string]$Level = 'INFO'
    )

    $NowEastern = [System.TimeZoneInfo]::ConvertTime(
        [System.DateTimeOffset]::UtcNow,
        $ReportTimeZone
    )

    $LogTimeZoneLabel = if ($ReportTimeZone.IsDaylightSavingTime($NowEastern.DateTime)) {
        'EDT'
    }
    else {
        'EST'
    }

    $Timestamp = "$($NowEastern.ToString('yyyy-MM-dd HH:mm:ss')) $LogTimeZoneLabel"
    $Entry = "$Timestamp [$Level] $Message"

    Add-Content -LiteralPath $LogFile -Value $Entry -Encoding utf8

    switch ($Level) {
        'ERROR'   { Write-Host $Entry -ForegroundColor Red }
        'WARNING' { Write-Host $Entry -ForegroundColor Yellow }
        default   { Write-Host $Entry }
    }
}

# -----------------------------------------------------------------------------
# Remote service stop and validation
# -----------------------------------------------------------------------------

function Stop-RemoteServiceResult {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [string]$GroupName,
        [Parameter(Mandatory)] [string]$MachineName,
        [Parameter(Mandatory)] [string]$TargetServiceName
    )

    $MachineStart = [System.DateTimeOffset]::UtcNow
    $ExitCode = $null

    try {
        Write-Log "Stopping service '$TargetServiceName' on '$MachineName' in group '$GroupName'."

        # SC.EXE stop requests the service to stop. The state is validated next.
        $CommandOutput = @(
            & sc.exe "\\$MachineName" stop $TargetServiceName 2>&1 |
                ForEach-Object { $_.ToString().Trim() }
        )

        $ExitCode = $LASTEXITCODE
        if ($ExitCode -ne 0) {
            $NativeMessage = ($CommandOutput | Where-Object { $_ }) -join ' '
            if ([string]::IsNullOrWhiteSpace($NativeMessage)) {
                $NativeMessage = 'SC.EXE returned no diagnostic output.'
            }
            throw "SC.EXE returned exit code $ExitCode while stopping the service. $NativeMessage"
        }

        # Validate that the service actually reached the STOPPED state (wait if STOP_PENDING).
        $WaitDeadline = [System.DateTime]::UtcNow.AddSeconds(60)
        do {
            Start-Sleep -Seconds 2

            $PollOutput = @(
                & sc.exe "\\$MachineName" query $TargetServiceName 2>&1 |
                    ForEach-Object { $_.ToString().Trim() }
            )

            $PollExitCode = $LASTEXITCODE
            if ($PollExitCode -ne 0) {
                $PollText = ($PollOutput | Where-Object { $_ }) -join ' '
                if ([string]::IsNullOrWhiteSpace($PollText)) {
                    $PollText = 'SC.EXE returned no diagnostic output.'
                }
                throw "SC.EXE returned exit code $PollExitCode while validating the service state. $PollText"
            }

            $ServiceState = 'UNKNOWN'
            foreach ($Line in $PollOutput) {
                if ($Line -match 'STATE\s*:\s*\d+\s+(?<State>[A-Z_]+)') {
                    $ServiceState = $Matches.State
                    break
                }
            }

            if ($ServiceState -eq 'STOPPED') {
                $ExitCode = $PollExitCode
                break
            }
        } while ([System.DateTime]::UtcNow -lt $WaitDeadline)

        if ($ServiceState -ne 'STOPPED') {
            throw "Service '$TargetServiceName' did not reach the STOPPED state. Current state: $ServiceState."
        }

        $DurationMs = [math]::Round(
            ([System.DateTimeOffset]::UtcNow - $MachineStart).TotalMilliseconds
        )

        Write-Log "Stop succeeded on '$MachineName'. State='$ServiceState'; ExitCode=$ExitCode; DurationMs=$DurationMs."

        return [pscustomobject][ordered]@{
            group        = $GroupName
            machine      = $MachineName
            service      = $TargetServiceName
            action       = 'Stop'
            serviceState = $ServiceState
            result       = 'Success'
            exitCode     = $ExitCode
            durationMs   = $DurationMs
            error        = $null
        }
    }
    catch {
        $DurationMs = [math]::Round(
            ([System.DateTimeOffset]::UtcNow - $MachineStart).TotalMilliseconds
        )
        $ErrorMessage = $_.Exception.Message

        Write-Log "Stop failed on '$MachineName' in group '$GroupName'. DurationMs=$DurationMs; Error='$ErrorMessage'." 'ERROR'

        $ReportedState = 'UNKNOWN'
        $StateVariable = Get-Variable -Name 'ServiceState' -Scope Local -ErrorAction SilentlyContinue
        if ($null -ne $StateVariable -and -not [string]::IsNullOrWhiteSpace([string]$StateVariable.Value)) {
            $ReportedState = $StateVariable.Value
        }

        return [pscustomobject][ordered]@{
            group        = $GroupName
            machine      = $MachineName
            service      = $TargetServiceName
            action       = 'Stop'
            serviceState = $ReportedState
            result       = 'Failed'
            exitCode     = $ExitCode
            durationMs   = $DurationMs
            error        = $ErrorMessage
        }
    }
}

# -----------------------------------------------------------------------------
# Managed exception text
# -----------------------------------------------------------------------------

function New-ManagedExceptionText {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [array]$Results,
        [Parameter(Mandatory)] [System.Collections.Specialized.OrderedDictionary]$Groups
    )

    $FailedResults = @($Results | Where-Object { $_.result -eq 'Failed' })
    if ($FailedResults.Count -eq 0) {
        return 'Failures: No failures detected. If failures occur, details will be provided below.'
    }

    $Lines = [System.Collections.Generic.List[string]]::new()
    $Lines.Add('Managed Exceptions')
    $Lines.Add('')
    $Lines.Add('The following machines failed:')

    foreach ($GroupName in $Groups.Keys) {
        $GroupFailures = @($FailedResults | Where-Object { $_.group -eq $GroupName })
        if ($GroupFailures.Count -gt 0) {
            $Lines.Add('')
            $Lines.Add([string]$GroupName)
            foreach ($Failure in $GroupFailures) {
                $Lines.Add("$($Failure.machine): $($Failure.error)")
            }
        }
    }

    return ($Lines -join [Environment]::NewLine)
}

# -----------------------------------------------------------------------------
# Power Automate notification
# -----------------------------------------------------------------------------

function Send-PowerAutomateReport {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [uri]$Uri,
        [Parameter(Mandatory)] [System.Collections.IDictionary]$Payload
    )

    $JsonBody = $Payload | ConvertTo-Json -Depth 10
    Write-Log 'Sending the final JSON report to Power Automate.'

    Invoke-RestMethod `
        -Uri $Uri `
        -Method Post `
        -ContentType 'application/json; charset=utf-8' `
        -Body ([System.Text.Encoding]::UTF8.GetBytes($JsonBody)) `
        -TimeoutSec 60 | Out-Null

    Write-Log 'Power Automate accepted the final report.'
}

# -----------------------------------------------------------------------------
# Script execution
# -----------------------------------------------------------------------------

if (-not (Test-Path -LiteralPath $LogDirectory)) {
    New-Item -ItemType Directory -Path $LogDirectory -Force | Out-Null
}

if ($PSVersionTable.PSEdition -ne 'Core') {
    throw 'PowerShell Core is required.'
}

$TimeStartedUtc = [System.DateTimeOffset]::UtcNow
$TimeStartedEastern = [System.TimeZoneInfo]::ConvertTime(
    $TimeStartedUtc,
    $ReportTimeZone
)

$AllResults = [System.Collections.Generic.List[object]]::new()

Write-Log '===== STEP 1 started in PRODUCTION mode ====='
Write-Log "ScriptName: $ScriptName"
Write-Log "ExecutionMode: $ExecutionMode"
Write-Log "Service: $ServiceName"
Write-Log "PowerShell: $($PSVersionTable.PSVersion) $($PSVersionTable.PSEdition)"
Write-Log "Report time zone: $ReportTimeZoneId"
Write-Log 'The BvSshServer service will be stopped on every configured machine as part of the maintenance window, and the STOPPED state will be validated.'

foreach ($GroupName in $MachineGroups.Keys) {
    Write-Log "Processing group '$GroupName'."

    foreach ($Machine in $MachineGroups[$GroupName]) {
        $Result = Stop-RemoteServiceResult `
            -GroupName $GroupName `
            -MachineName $Machine `
            -TargetServiceName $ServiceName

        $AllResults.Add($Result)
    }
}

$TimeEndedUtc = [System.DateTimeOffset]::UtcNow
$TimeEndedEastern = [System.TimeZoneInfo]::ConvertTime(
    $TimeEndedUtc,
    $ReportTimeZone
)

$TotalMachines = $AllResults.Count
$SuccessCount = @($AllResults | Where-Object { $_.result -eq 'Success' }).Count
$FailedCount = @($AllResults | Where-Object { $_.result -eq 'Failed' }).Count

$OverallStatus = if ($FailedCount -eq 0) {
    'Success'
}
elseif ($SuccessCount -eq 0) {
    'Failed'
}
else {
    'PartialSuccess'
}

$GroupSummary = foreach ($GroupName in $MachineGroups.Keys) {
    $CurrentGroupResults = @($AllResults | Where-Object { $_.group -eq $GroupName })
    $CurrentGroupFailed = @($CurrentGroupResults | Where-Object { $_.result -eq 'Failed' }).Count

    [pscustomobject][ordered]@{
        groupName     = $GroupName
        totalMachines = $CurrentGroupResults.Count
        successful    = $CurrentGroupResults.Count - $CurrentGroupFailed
        failed        = $CurrentGroupFailed
    }
}

$ResultArray = @($AllResults | ForEach-Object { $_ })
$ManagedExceptions = New-ManagedExceptionText -Results $ResultArray -Groups $MachineGroups
$DurationSeconds = [math]::Round(($TimeEndedUtc - $TimeStartedUtc).TotalSeconds, 2)

$TimeZoneAbbreviation = if (
    $ReportTimeZone.IsDaylightSavingTime($TimeEndedEastern.DateTime)
) {
    'EDT'
}
else {
    'EST'
}

$Payload = [ordered]@{
    schemaVersion     = '2.0'
    scriptName        = $ScriptName
    executionMode     = $ExecutionMode
    managedExceptions = $ManagedExceptions

    summary = [ordered]@{
        totalMachines   = $TotalMachines
        successful      = $SuccessCount
        failed          = $FailedCount
        overallStatus   = $OverallStatus
        timestamp       = "$($TimeEndedEastern.ToString('yyyy-MM-dd HH:mm:ss')) $TimeZoneAbbreviation"
        timeStarted     = "$($TimeStartedEastern.ToString('yyyy-MM-dd HH:mm:ss')) $TimeZoneAbbreviation"
        timeEnded       = "$($TimeEndedEastern.ToString('yyyy-MM-dd HH:mm:ss')) $TimeZoneAbbreviation"
        timeZone        = $ReportTimeZoneId
        timeZoneLabel   = $TimeZoneAbbreviation
        utcOffset       = $TimeEndedEastern.ToString('zzz')
        durationSeconds = $DurationSeconds
    }

    execution = [ordered]@{
        hostName          = $env:COMPUTERNAME
        powerShellVersion = $PSVersionTable.PSVersion.ToString()
        powerShellEdition = $PSVersionTable.PSEdition
        mode              = $ExecutionMode
        reportTimeZone    = $ReportTimeZoneId
        timeZoneLabel     = $TimeZoneAbbreviation
    }

    groups  = @($GroupSummary)
    results = $ResultArray
}

Write-Log "Summary: Total=$TotalMachines; Successful=$SuccessCount; Failed=$FailedCount; OverallStatus=$OverallStatus."

if ([string]::IsNullOrWhiteSpace($TeamsWebhookUrl)) {
    Write-Log 'Power Automate URL was not provided.' 'ERROR'
    throw 'A Power Automate HTTP trigger URL is required.'
}

try {
    Send-PowerAutomateReport -Uri $TeamsWebhookUrl -Payload $Payload
}
catch {
    Write-Log "Power Automate notification failed: $($_.Exception.Message)" 'ERROR'
    throw
}
finally {
    Write-Log '===== STEP 1 finished in PRODUCTION mode ====='
}

if ($FailedCount -gt 0) {
    exit 1
}

exit 0
