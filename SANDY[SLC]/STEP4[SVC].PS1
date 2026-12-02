#Requires -Version 7.4

<#
.SYNOPSIS
    Stops configured Windows services on grouped remote servers.

.DESCRIPTION
    Runs in PRODUCTION mode. The script stops each configured Windows service and
    validates that it reaches the STOPPED state.

    Each logical group contains a reusable list of machines and services. The
    script stops and validates every configured machine/service combination,
    checks the SC.EXE exit code, captures the resulting service state, creates
    grouped managed exceptions, writes an Eastern Time log, and sends a JSON
    payload compatible with the Power Automate Adaptive Card used by the other
    maintenance scripts.

.POWERSHELL_VERSION
    Minimum required version: PowerShell 7.4 Core.
    Validated target version: PowerShell 7.6.3 Core.

.TIME_ZONE
    Report timestamps use Windows time zone ID "Eastern Standard Time".
    Windows automatically displays EST or EDT according to the execution date.
    UTC is retained internally only for accurate duration calculations.

.NOTES
    Execution mode: PRODUCTION.
    A machine is successful only when every configured service stops and reports
    the STOPPED state.
#>

[CmdletBinding()]
param (
    # Default Power Automate HTTP trigger URL for Step 5 services.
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

$ScriptName = 'MW Step 4 - Services_Stop'
$ExecutionMode = 'Production'
$StopAction = 'Stop configured Windows services'

# Windows dynamically applies EST (UTC-05:00) or EDT (UTC-04:00).
$ReportTimeZoneId = 'Eastern Standard Time'
$ReportTimeZone = [System.TimeZoneInfo]::FindSystemTimeZoneById($ReportTimeZoneId)

# Compact configuration: every service in a group is stopped on every machine
# in that same group. Separate groups are used when service assignments differ.
$ServiceGroups = [ordered]@{
    'IDIS DATA FEED' = [ordered]@{
        Machines = @(
            'SU6IDISPROD1'
        )
        Services = @(
            'IDIS_DataFeed'
        )
    }

    'CDF PROCESSOR' = [ordered]@{
        Machines = @(
            'SUCIMCKEWEB01'
            'SUCIMCKEWEB02'
            'SUCIMCKEWEB03'
            'SUCIMCKEWEB04'
            'SUCIMCKEWEB05'
        )
        Services = @(
            'CDFProcessor'
        )
    }

    'BDIS MATCHING' = [ordered]@{
        Machines = @(
            'SUCIMBDISMCH1'
        )
        Services = @(
            'BDIS_MatchAttach'
            'BDIS_MatchAttachNotify'
            'Compensation Statements Import'
        )
    }


    'ICA FEED-ROCKAUTO' = [ordered]@{
        Machines = @(
            'SU6BOCPROD1'
        )
        Services = @(
            'BOCFTZDatafeed'
            'ICADataFeedService'
        )
    }

    'ICA FEED' = [ordered]@{
        Machines = @(
            'SU6BOCPROD2'
        )
        Services = @(
            
            'ScsSortPushSrvc'
        )
    }
}

$RunStamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$LogFile = Join-Path -Path $LogDirectory -ChildPath "STEP5-SVC_$RunStamp.log"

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

    $ZoneLabel = if ($ReportTimeZone.IsDaylightSavingTime($NowEastern.DateTime)) {
        'EDT'
    }
    else {
        'EST'
    }

    $Entry = "$($NowEastern.ToString('yyyy-MM-dd HH:mm:ss')) $ZoneLabel [$Level] $Message"
    Add-Content -LiteralPath $LogFile -Value $Entry -Encoding utf8

    switch ($Level) {
        'ERROR'   { Write-Host $Entry -ForegroundColor Red }
        'WARNING' { Write-Host $Entry -ForegroundColor Yellow }
        default   { Write-Host $Entry }
    }
}

# -----------------------------------------------------------------------------
# Native Windows command discovery
# -----------------------------------------------------------------------------

function Get-ScExecutablePath {
    [CmdletBinding()]
    param ()

    $Candidates = @(
        (Join-Path $env:WINDIR 'System32\sc.exe')
        (Join-Path $env:WINDIR 'Sysnative\sc.exe')
    )

    foreach ($Candidate in $Candidates) {
        if (Test-Path -LiteralPath $Candidate -PathType Leaf) {
            return $Candidate
        }
    }

    $Command = Get-Command 'sc.exe' -CommandType Application -ErrorAction SilentlyContinue
    if ($null -ne $Command) {
        return $Command.Source
    }

    throw 'SC.EXE could not be found on the local Windows computer.'
}

# -----------------------------------------------------------------------------
# Remote service stop and validation
# -----------------------------------------------------------------------------

function Stop-RemoteServiceResult {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [string]$ScExecutable,
        [Parameter(Mandatory)] [string]$GroupName,
        [Parameter(Mandatory)] [string]$MachineName,
        [Parameter(Mandatory)] [string]$ServiceName
    )

    $StopStartUtc = [System.DateTimeOffset]::UtcNow
    $ExitCode = $null

    try {
        Write-Log "Stopping service '$ServiceName' on '$MachineName' in group '$GroupName'."

        # Call SC.EXE directly so service names containing spaces remain one argument.
        $StopOutput = @(
            & $ScExecutable "\\$MachineName" stop $ServiceName 2>&1 |
                ForEach-Object { $_.ToString().Trim() }
        )

        $ExitCode = $LASTEXITCODE
        $StopText = ($StopOutput | Where-Object { $_ }) -join ' '

        if ($ExitCode -ne 0) {
            if ([string]::IsNullOrWhiteSpace($StopText)) {
                $StopText = 'SC.EXE returned no diagnostic output.'
            }

            throw "SC.EXE returned exit code $ExitCode while stopping the service. $StopText"
        }

        # Re-query the service to validate the resulting state (wait if STOP_PENDING).
        $WaitDeadline = [System.DateTime]::UtcNow.AddSeconds(45)
        do {
            Start-Sleep -Seconds 2
            $CommandOutput = @(
                & $ScExecutable "\\$MachineName" query $ServiceName 2>&1 |
                    ForEach-Object { $_.ToString().Trim() }
            )

            $ExitCode = $LASTEXITCODE
            if ($ExitCode -ne 0) {
                $OutputTextPoll = ($CommandOutput | Where-Object { $_ }) -join ' '
                if ([string]::IsNullOrWhiteSpace($OutputTextPoll)) {
                    $OutputTextPoll = 'SC.EXE returned no diagnostic output.'
                }
                throw "SC.EXE returned exit code $ExitCode while validating the service state. $OutputTextPoll"
            }

            $ServiceState = 'UNKNOWN'
            foreach ($Line in $CommandOutput) {
                if ($Line -match 'STATE\s*:\s*\d+\s+(?<State>[A-Z_]+)') {
                    $ServiceState = $Matches.State
                    break
                }
            }

            if ($ServiceState -eq 'STOPPED') {
                break
            }
        } while ([System.DateTime]::UtcNow -lt $WaitDeadline)

        if ($ServiceState -eq 'UNKNOWN') {
            $OutputTextPoll = ($CommandOutput | Where-Object { $_ }) -join ' '
            throw "The service query completed, but the state could not be parsed. $OutputTextPoll"
        }

        if ($ServiceState -ne 'STOPPED') {
            throw "Service '$ServiceName' did not reach the STOPPED state. Current state: $ServiceState."
        }

        $DurationMs = [math]::Round(
            ([System.DateTimeOffset]::UtcNow - $StopStartUtc).TotalMilliseconds
        )

        Write-Log "Service '$ServiceName' on '$MachineName' is STOPPED. ExitCode=$ExitCode; DurationMs=$DurationMs."

        return [pscustomobject][ordered]@{
            group        = $GroupName
            machine      = $MachineName
            service      = $ServiceName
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
            ([System.DateTimeOffset]::UtcNow - $StopStartUtc).TotalMilliseconds
        )
        $ErrorMessage = $_.Exception.Message

        Write-Log "Service stop failed for '$ServiceName' on '$MachineName' in group '$GroupName'. Error='$ErrorMessage'." 'ERROR'

        return [pscustomobject][ordered]@{
            group        = $GroupName
            machine      = $MachineName
            service      = $ServiceName
            action       = 'Stop'
            serviceState = if ($null -ne (Get-Variable ServiceState -ErrorAction SilentlyContinue)) {
                $ServiceState
            }
            else {
                'UNKNOWN'
            }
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
        [Parameter(Mandatory)]
        [System.Collections.Specialized.OrderedDictionary]$Groups
    )

    $FailedResults = @($Results | Where-Object { $_.result -eq 'Failed' })
    if ($FailedResults.Count -eq 0) {
        return 'Failures: No failures detected. If failures occur, details will be provided below.'
    }

    $Lines = [System.Collections.Generic.List[string]]::new()
    $Lines.Add('Managed Exceptions')
    $Lines.Add('')
    $Lines.Add('The following service stop operations failed:')

    foreach ($GroupName in $Groups.Keys) {
        $GroupFailures = @($FailedResults | Where-Object { $_.group -eq $GroupName })
        if ($GroupFailures.Count -gt 0) {
            $Lines.Add('')
            $Lines.Add([string]$GroupName)

            foreach ($Failure in $GroupFailures) {
                $Lines.Add("$($Failure.machine) / $($Failure.service): $($Failure.error)")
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

if ($env:OS -ne 'Windows_NT') {
    throw 'This script requires Windows because it uses SC.EXE.'
}

$ScExecutable = Get-ScExecutablePath
$TimeStartedUtc = [System.DateTimeOffset]::UtcNow
$TimeStartedEastern = [System.TimeZoneInfo]::ConvertTime(
    $TimeStartedUtc,
    $ReportTimeZone
)

$AllResults = [System.Collections.Generic.List[object]]::new()

Write-Log '===== STEP 4 services started in PRODUCTION mode ====='
Write-Log "ScriptName: $ScriptName"
Write-Log "ExecutionMode: $ExecutionMode"
Write-Log "Action: $StopAction"
Write-Log "SC executable: $ScExecutable"
Write-Log "PowerShell: $($PSVersionTable.PSVersion) $($PSVersionTable.PSEdition)"
Write-Log "Report time zone: $ReportTimeZoneId"
Write-Log 'The configured services will be stopped on every machine as part of the maintenance window, and the STOPPED state will be validated.'

foreach ($GroupName in $ServiceGroups.Keys) {
    $GroupConfiguration = $ServiceGroups[$GroupName]
    Write-Log "Processing group '$GroupName'."

    foreach ($Machine in $GroupConfiguration.Machines) {
        foreach ($Service in $GroupConfiguration.Services) {
            $Result = Stop-RemoteServiceResult `
                -ScExecutable $ScExecutable `
                -GroupName $GroupName `
                -MachineName $Machine `
                -ServiceName $Service

            $AllResults.Add($Result)
        }
    }
}

$TimeEndedUtc = [System.DateTimeOffset]::UtcNow
$TimeEndedEastern = [System.TimeZoneInfo]::ConvertTime(
    $TimeEndedUtc,
    $ReportTimeZone
)

$ResultArray = @($AllResults | ForEach-Object { $_ })
$MachineNames = @(
    $ServiceGroups.Values.Machines |
        ForEach-Object { $_ } |
        Sort-Object -Unique
)

$MachineSummary = foreach ($Machine in $MachineNames) {
    $MachineResults = @($ResultArray | Where-Object { $_.machine -eq $Machine })
    $MachineFailures = @($MachineResults | Where-Object { $_.result -eq 'Failed' })

    [pscustomobject][ordered]@{
        machine   = $Machine
        successful = ($MachineFailures.Count -eq 0)
    }
}

$TotalMachines = $MachineSummary.Count
$FailedMachineCount = @($MachineSummary | Where-Object { -not $_.successful }).Count
$SuccessfulMachineCount = $TotalMachines - $FailedMachineCount

$TotalServiceCount = $ResultArray.Count
$FailedServiceCount = @($ResultArray | Where-Object { $_.result -eq 'Failed' }).Count
$SuccessfulServiceCount = $TotalServiceCount - $FailedServiceCount

$OverallStatus = if ($FailedMachineCount -eq 0) {
    'Success'
}
elseif ($SuccessfulMachineCount -eq 0) {
    'Failed'
}
else {
    'PartialSuccess'
}

$GroupSummary = foreach ($GroupName in $ServiceGroups.Keys) {
    $GroupResults = @($ResultArray | Where-Object { $_.group -eq $GroupName })
    $GroupMachines = @($ServiceGroups[$GroupName].Machines | Sort-Object -Unique)
    $GroupFailedMachines = @(
        $GroupMachines | Where-Object {
            $CurrentMachine = $_
            @(
                $GroupResults |
                    Where-Object {
                        $_.machine -eq $CurrentMachine -and
                        $_.result -eq 'Failed'
                    }
            ).Count -gt 0
        }
    )

    [pscustomobject][ordered]@{
        groupName         = $GroupName
        totalMachines     = $GroupMachines.Count
        successfulMachines = $GroupMachines.Count - $GroupFailedMachines.Count
        failedMachines    = $GroupFailedMachines.Count
        totalServices     = $GroupResults.Count
        successfulServices = @($GroupResults | Where-Object result -eq 'Success').Count
        failedServices    = @($GroupResults | Where-Object result -eq 'Failed').Count
    }
}

$ManagedExceptions = New-ManagedExceptionText -Results $ResultArray -Groups $ServiceGroups
$DurationSeconds = [math]::Round(($TimeEndedUtc - $TimeStartedUtc).TotalSeconds, 2)

$TimeZoneAbbreviation = if (
    $ReportTimeZone.IsDaylightSavingTime($TimeEndedEastern.DateTime)
) {
    'EDT'
}
else {
    'EST'
}

# The original machine-level fields remain available for the existing card.
# Service-level fields are added for expanded reporting when desired.
$Payload = [ordered]@{
    schemaVersion     = '2.0'
    scriptName        = $ScriptName
    executionMode     = $ExecutionMode
    managedExceptions = $ManagedExceptions

    summary = [ordered]@{
        totalMachines      = $TotalMachines
        successful         = $SuccessfulMachineCount
        failed             = $FailedMachineCount
        totalServices      = $TotalServiceCount
        successfulServices = $SuccessfulServiceCount
        failedServices     = $FailedServiceCount
        overallStatus      = $OverallStatus
        timestamp          = "$($TimeEndedEastern.ToString('yyyy-MM-dd HH:mm:ss')) $TimeZoneAbbreviation"
        timeStarted        = "$($TimeStartedEastern.ToString('yyyy-MM-dd HH:mm:ss')) $TimeZoneAbbreviation"
        timeEnded          = "$($TimeEndedEastern.ToString('yyyy-MM-dd HH:mm:ss')) $TimeZoneAbbreviation"
        timeZone           = $ReportTimeZoneId
        timeZoneLabel      = $TimeZoneAbbreviation
        utcOffset          = $TimeEndedEastern.ToString('zzz')
        durationSeconds    = $DurationSeconds
    }

    execution = [ordered]@{
        hostName          = $env:COMPUTERNAME
        powerShellVersion = $PSVersionTable.PSVersion.ToString()
        powerShellEdition = $PSVersionTable.PSEdition
        mode              = $ExecutionMode
        action            = $StopAction
        reportTimeZone    = $ReportTimeZoneId
        timeZoneLabel     = $TimeZoneAbbreviation
    }

    groups  = @($GroupSummary)
    results = $ResultArray
}

Write-Log "Machine summary: Total=$TotalMachines; Successful=$SuccessfulMachineCount; Failed=$FailedMachineCount."
Write-Log "Service summary: Total=$TotalServiceCount; Successful=$SuccessfulServiceCount; Failed=$FailedServiceCount."
Write-Log "OverallStatus=$OverallStatus."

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
    Write-Log '===== STEP 4 services finished in PRODUCTION mode ====='
}

if ($FailedMachineCount -gt 0) {
    exit 1
}

exit 0
