#Requires -Version 7.4

<#
.SYNOPSIS
    Terminates configured application processes on grouped remote Windows servers.

.DESCRIPTION
    Runs in PRODUCTION mode. The script terminates the configured processes on
    each machine using TASKKILL.EXE, then re-queries the process with
    TASKLIST.EXE to validate that no instances remain. TASKKILL returns as soon
    as the termination is requested, so the process state is re-checked every
    2 seconds for up to 30 seconds before a termination is reported as failed.

    Each logical group contains reusable machine and process lists. The script
    runs TASKLIST.EXE to identify the running instances, runs TASKKILL.EXE for
    every configured machine/process combination, validates that the process is
    stopped, creates grouped report details, writes an Eastern Time log, and
    sends a JSON payload compatible with the existing Power Automate card.

.POWERSHELL_VERSION
    Minimum required version: PowerShell 7.4 Core.
    Validated target version: PowerShell 7.6.3 Core.

.TIME_ZONE
    Report timestamps use Windows time zone ID "Eastern Standard Time".
    Windows automatically displays EST or EDT according to the execution date.
    UTC is retained internally only for accurate duration calculations.

.RESULT_POLICY
    Success means the process was terminated (or was already stopped) and the
    stopped state was validated.
    Failed means the remote termination or validation could not be completed.

.NOTES
    Execution mode: PRODUCTION.
    The configured processes are terminated and their stopped state is
    validated.
#>

[CmdletBinding()]
param (
    # Default Power Automate HTTP trigger URL for Step 6.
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

$ScriptName = 'MW Step 5 - STOP RECEIVERS'
$ExecutionMode = 'Production'
$StopAction = 'Terminate configured remote processes'

# Windows dynamically applies EST (UTC-05:00) or EDT (UTC-04:00).
$ReportTimeZoneId = 'Eastern Standard Time'
$ReportTimeZone = [System.TimeZoneInfo]::FindSystemTimeZoneById($ReportTimeZoneId)

# Compact configuration: every process in a group is terminated on every machine
# in that same group. The duplicate IDISsslConfirm.exe entry was removed.
$ProcessGroups = [ordered]@{
        'IDIS RECEIVE NonSSL [EAST-C1]' = [ordered]@{
        Machines = @(
            'LUCIMIDISRCV01'
            'LUCIMIDISRCV02'
        )
        Processes = @(
			'RestartOnCrash.exe'
            'IDIS2Receive.exe'
            'RemoteConfirm.exe'
        )
    }

    'IDIS RECEIVE NonSSL[WEST-SLC]' = [ordered]@{
        Machines = @(
            'SUCIMIDISRCV01'
            'SUCIMIDISRCV02'
        )
        Processes = @(
            'IDIS2Receive.exe'
            'IDIS2Confirm.exe'
        )
    }

    'IDIS RECEIVE SSL' = [ordered]@{
        Machines = @(
            'SUCIMIDISWS01'
            'SUCIMIDISWS02'
        )
        Processes = @(
            'IDISsslReceive.exe'
            'IDIS2Confirm.exe'
        )
    }

    'PAPERLESS' = [ordered]@{
        Machines = @(
            'SU6PAPWS4'
        )
        Processes = @(
            'SignatureSrvr.exe'
        )
    }

    'EIS RECEIVER' = [ordered]@{
        Machines = @(
            'SU6EISRCV1'
        )
        Processes = @(
            'IDISsslRecv.exe'
            'IDISsslConfirm.exe'
        )
    }

    'BDIS APPS' = [ordered]@{
		Machines = @(
			'SUCIMBDISRCV1'
			'SUCIMBDISRCV2'
		)

    # These processes are expected on every machine in this group.
		Processes = @(
			'BDISsslRcvr.exe'
		)

    # These processes are expected only on the specified machines.
		MachineSpecificProcesses = [ordered]@{
			'SUCIMBDISRCV1' = @(
				'BDISRcvr.exe'
				
			)
		}
	}
}

$RunStamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$LogFile = Join-Path -Path $LogDirectory -ChildPath "STEP5_$RunStamp.log"

# -----------------------------------------------------------------------------
# Logging
# -----------------------------------------------------------------------------

function Write-Log {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [string]$Message,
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

function Get-TasklistExecutablePath {
    [CmdletBinding()]
    param ()

    $Candidates = @(
        (Join-Path $env:WINDIR 'System32\tasklist.exe')
        (Join-Path $env:WINDIR 'Sysnative\tasklist.exe')
    )

    foreach ($Candidate in $Candidates) {
        if (Test-Path -LiteralPath $Candidate -PathType Leaf) {
            return $Candidate
        }
    }

    $Command = Get-Command 'tasklist.exe' -CommandType Application -ErrorAction SilentlyContinue
    if ($null -ne $Command) {
        return $Command.Source
    }

    throw 'TASKLIST.EXE could not be found on the local Windows computer.'
}

function Get-TaskkillExecutablePath {
    [CmdletBinding()]
    param ()

    $Candidates = @(
        (Join-Path $env:WINDIR 'System32\taskkill.exe')
        (Join-Path $env:WINDIR 'Sysnative\taskkill.exe')
    )

    foreach ($Candidate in $Candidates) {
        if (Test-Path -LiteralPath $Candidate -PathType Leaf) {
            return $Candidate
        }
    }

    $Command = Get-Command 'taskkill.exe' -CommandType Application -ErrorAction SilentlyContinue
    if ($null -ne $Command) {
        return $Command.Source
    }

    throw 'TASKKILL.EXE could not be found on the local Windows computer.'
}

# -----------------------------------------------------------------------------
# Remote process termination
# -----------------------------------------------------------------------------

function Stop-RemoteProcessResult {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [string]$TasklistExecutable,
        [Parameter(Mandatory)] [string]$TaskkillExecutable,
        [Parameter(Mandatory)] [string]$GroupName,
        [Parameter(Mandatory)] [string]$MachineName,
        [Parameter(Mandatory)] [string]$ProcessName
    )

    $StopStartUtc = [System.DateTimeOffset]::UtcNow
    $ExitCode = $null
    $ProcessState = 'Unknown'
    $ProcessIds = @()

    try {
        Write-Log "Stopping process '$ProcessName' on '$MachineName' in group '$GroupName'."

        # CSV output provides a stable quoted format for matched process rows.
        $CommandOutput = @(
            & $TasklistExecutable `
                /S $MachineName `
                /FI "IMAGENAME eq $ProcessName" `
                /FO CSV `
                /NH 2>&1 |
                ForEach-Object { $_.ToString().Trim() }
        )

        $ExitCode = $LASTEXITCODE
        $OutputText = ($CommandOutput | Where-Object { $_ }) -join ' '

        if ($ExitCode -ne 0) {
            if ([string]::IsNullOrWhiteSpace($OutputText)) {
                $OutputText = 'TASKLIST.EXE returned no diagnostic output.'
            }

            throw "TASKLIST.EXE returned exit code $ExitCode. $OutputText"
        }

        # Valid matches in CSV mode begin with a quoted image name. Informational
        # lines returned when no task matches are intentionally excluded.
        $CsvRows = @($CommandOutput | Where-Object { $_ -match '^"' })
        $ProcessInstances = [System.Collections.Generic.List[object]]::new()

        foreach ($CsvRow in $CsvRows) {
            try {
                $ParsedRow = $CsvRow | ConvertFrom-Csv -Header @(
                    'ImageName',
                    'PID',
                    'SessionName',
                    'SessionNumber',
                    'MemoryUsage'
                )

                if ($ParsedRow.ImageName -ieq $ProcessName) {
                    $ProcessInstances.Add($ParsedRow)
                }
            }
            catch {
                Write-Log "Unable to parse one TASKLIST row for '$ProcessName' on '$MachineName': $CsvRow" 'WARNING'
            }
        }

        $ProcessIds = @($ProcessInstances | ForEach-Object { $_.PID })
        $InitialCount = $ProcessInstances.Count

        if ($InitialCount -eq 0) {
            # No running instance. The target state is already satisfied.
            $ProcessState = 'NotRunning'
            Write-Log "No running instance of '$ProcessName' was found on '$MachineName'. Nothing to terminate."
        }
        else {
            # Terminate every running instance of the process on the remote host.
            $KillOutput = @(
                & $TaskkillExecutable `
                    /S $MachineName `
                    /IM $ProcessName `
                    /F 2>&1 |
                    ForEach-Object { $_.ToString().Trim() }
            )

            $KillExitCode = $LASTEXITCODE
            $KillText = ($KillOutput | Where-Object { $_ }) -join ' '

            if ($KillExitCode -ne 0) {
                if ([string]::IsNullOrWhiteSpace($KillText)) {
                    $KillText = 'TASKKILL.EXE returned no diagnostic output.'
                }

                throw "TASKKILL.EXE returned exit code $KillExitCode. $KillText"
            }

            Write-Log "TASKKILL.EXE requested termination of '$ProcessName' on '$MachineName'. Instances=$InitialCount; Output='$KillText'."

            # Validate that no instance of the process remains. TASKKILL
            # returns as soon as the termination is requested, but the process
            # may need a few seconds to actually disappear, so the state is
            # re-checked every 2 seconds for up to 30 seconds before it is
            # reported as a failed termination.
            $VerifyDeadlineUtc = [System.DateTimeOffset]::UtcNow.AddSeconds(30)
            $Remaining = [System.Collections.Generic.List[object]]::new()
            $WaitingLogged = $false

            while ($true) {
                $VerifyOutput = @(
                    & $TasklistExecutable `
                        /S $MachineName `
                        /FI "IMAGENAME eq $ProcessName" `
                        /FO CSV `
                        /NH 2>&1 |
                        ForEach-Object { $_.ToString().Trim() }
                )

                $ExitCode = $LASTEXITCODE
                $VerifyText = ($VerifyOutput | Where-Object { $_ }) -join ' '

                if ($ExitCode -ne 0) {
                    if ([string]::IsNullOrWhiteSpace($VerifyText)) {
                        $VerifyText = 'TASKLIST.EXE returned no diagnostic output.'
                    }

                    throw "TASKLIST.EXE returned exit code $ExitCode while validating the process state. $VerifyText"
                }

                $Remaining = [System.Collections.Generic.List[object]]::new()
                foreach ($CsvRow in @($VerifyOutput | Where-Object { $_ -match '^"' })) {
                    try {
                        $ParsedRow = $CsvRow | ConvertFrom-Csv -Header @(
                            'ImageName',
                            'PID',
                            'SessionName',
                            'SessionNumber',
                            'MemoryUsage'
                        )

                        if ($ParsedRow.ImageName -ieq $ProcessName) {
                            $Remaining.Add($ParsedRow)
                        }
                    }
                    catch {
                        Write-Log "Unable to parse one TASKLIST row for '$ProcessName' on '$MachineName': $CsvRow" 'WARNING'
                    }
                }

                # The target state is reached as soon as no instance remains.
                if ($Remaining.Count -eq 0) { break }

                if (-not $WaitingLogged) {
                    Write-Log "Waiting up to 30 seconds for '$ProcessName' to exit on '$MachineName'. $($Remaining.Count) instance(s) still reported by TASKLIST."
                    $WaitingLogged = $true
                }

                if ([System.DateTimeOffset]::UtcNow -ge $VerifyDeadlineUtc) { break }

                Start-Sleep -Seconds 2
            }

            if ($Remaining.Count -gt 0) {
                $ProcessState = 'Running'
                throw "Process '$ProcessName' still has $($Remaining.Count) running instance(s) after TASKKILL.EXE."
            }

            $ProcessState = 'NotRunning'
        }

        $DurationMs = [math]::Round(
            ([System.DateTimeOffset]::UtcNow - $StopStartUtc).TotalMilliseconds
        )

        Write-Log "Process termination completed for '$ProcessName' on '$MachineName'. State=$ProcessState; ExitCode=$ExitCode; DurationMs=$DurationMs."

        return [pscustomobject][ordered]@{
            group         = $GroupName
            machine       = $MachineName
            process       = $ProcessName
            action        = 'TaskKill'
            processState  = $ProcessState
            instanceCount = 0
            processIds    = $ProcessIds
            result         = 'Success'
            exitCode       = $ExitCode
            durationMs     = $DurationMs
            error          = $null
        }
    }
    catch {
        $DurationMs = [math]::Round(
            ([System.DateTimeOffset]::UtcNow - $StopStartUtc).TotalMilliseconds
        )
        $ErrorMessage = $_.Exception.Message

        Write-Log "Process termination failed for '$ProcessName' on '$MachineName' in group '$GroupName'. Error='$ErrorMessage'." 'ERROR'

        return [pscustomobject][ordered]@{
            group         = $GroupName
            machine       = $MachineName
            process       = $ProcessName
            action        = 'TaskKill'
            processState  = $ProcessState
            instanceCount = 0
            processIds    = $ProcessIds
            result         = 'Failed'
            exitCode       = $ExitCode
            durationMs     = $DurationMs
            error          = $ErrorMessage
        }
    }
}

# -----------------------------------------------------------------------------
# Card details text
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
        return 'Failures: No failures detected. All configured processes were terminated successfully.'
    }

    $Lines = [System.Collections.Generic.List[string]]::new()

    if ($FailedResults.Count -gt 0) {
        $Lines.Add('Managed Exceptions')
        $Lines.Add('')
        $Lines.Add('The following process terminations failed:')

        foreach ($GroupName in $Groups.Keys) {
            $GroupFailures = @($FailedResults | Where-Object { $_.group -eq $GroupName })
            if ($GroupFailures.Count -gt 0) {
                $Lines.Add('')
                $Lines.Add([string]$GroupName)
                foreach ($Failure in $GroupFailures) {
                    $Lines.Add("$($Failure.machine) / $($Failure.process): $($Failure.error)")
                }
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
    throw 'This script requires Windows because it uses TASKLIST.EXE.'
}

$TasklistExecutable = Get-TasklistExecutablePath
$TaskkillExecutable = Get-TaskkillExecutablePath
$TimeStartedUtc = [System.DateTimeOffset]::UtcNow
$TimeStartedEastern = [System.TimeZoneInfo]::ConvertTime(
    $TimeStartedUtc,
    $ReportTimeZone
)

$AllResults = [System.Collections.Generic.List[object]]::new()

Write-Log '===== STEP 5 receivers started in PRODUCTION mode ====='
Write-Log "ScriptName: $ScriptName"
Write-Log "ExecutionMode: $ExecutionMode"
Write-Log "Action: $StopAction"
Write-Log "TASKLIST executable: $TasklistExecutable"
Write-Log "TASKKILL executable: $TaskkillExecutable"
Write-Log "PowerShell: $($PSVersionTable.PSVersion) $($PSVersionTable.PSEdition)"
Write-Log "Report time zone: $ReportTimeZoneId"
Write-Log 'The configured processes will be terminated on every machine as part of the maintenance window, and the stopped state will be validated.'

foreach ($GroupName in $ProcessGroups.Keys) {

    $GroupConfiguration = $ProcessGroups[$GroupName]

    Write-Log "Processing group '$GroupName'."

    foreach ($Machine in $GroupConfiguration.Machines) {

        # Standard processes
        foreach ($Process in $GroupConfiguration.Processes) {

            $Result = Stop-RemoteProcessResult `
                -TasklistExecutable $TasklistExecutable `
                -TaskkillExecutable $TaskkillExecutable `
                -GroupName $GroupName `
                -MachineName $Machine `
                -ProcessName $Process

            $AllResults.Add($Result)
        }

        # Machine-specific processes
        if ($GroupConfiguration.Contains('MachineSpecificProcesses')) {

            $MachineSpecific = $GroupConfiguration['MachineSpecificProcesses']

            if ($null -ne $MachineSpecific[$Machine]) {

                foreach ($Process in $MachineSpecific[$Machine]) {

                    $Result = Stop-RemoteProcessResult `
                        -TasklistExecutable $TasklistExecutable `
                        -TaskkillExecutable $TaskkillExecutable `
                        -GroupName $GroupName `
                        -MachineName $Machine `
                        -ProcessName $Process

                    $AllResults.Add($Result)
                }
            }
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
    $ProcessGroups.Values.Machines |
        ForEach-Object { $_ } |
        Sort-Object -Unique
)

$MachineSummary = foreach ($Machine in $MachineNames) {
    $MachineResults = @($ResultArray | Where-Object { $_.machine -eq $Machine })
    $QueryFailures = @($MachineResults | Where-Object { $_.result -eq 'Failed' })

    [pscustomobject][ordered]@{
        machine    = $Machine
        successful = ($QueryFailures.Count -eq 0)
    }
}

$TotalMachines = $MachineSummary.Count
$FailedMachineCount = @($MachineSummary | Where-Object { -not $_.successful }).Count
$SuccessfulMachineCount = $TotalMachines - $FailedMachineCount

$TotalProcessQueries = $ResultArray.Count
$RunningProcessCount = @($ResultArray | Where-Object { $_.processState -eq 'Running' }).Count
$NotRunningProcessCount = @($ResultArray | Where-Object { $_.processState -eq 'NotRunning' }).Count
$FailedQueryCount = @($ResultArray | Where-Object { $_.result -eq 'Failed' }).Count

$OverallStatus = if ($FailedMachineCount -eq 0) {
    'Success'
}
elseif ($SuccessfulMachineCount -eq 0) {
    'Failed'
}
else {
    'PartialSuccess'
}

$GroupSummary = foreach ($GroupName in $ProcessGroups.Keys) {
    $GroupResults = @($ResultArray | Where-Object { $_.group -eq $GroupName })
    $GroupMachines = @($ProcessGroups[$GroupName].Machines | Sort-Object -Unique)
    $GroupFailedMachines = @(
        $GroupMachines | Where-Object {
            $CurrentMachine = $_
            @(
                $GroupResults | Where-Object {
                    $_.machine -eq $CurrentMachine -and $_.result -eq 'Failed'
                }
            ).Count -gt 0
        }
    )

    [pscustomobject][ordered]@{
        groupName           = $GroupName
        totalMachines       = $GroupMachines.Count
        successfulMachines  = $GroupMachines.Count - $GroupFailedMachines.Count
        failedMachines      = $GroupFailedMachines.Count
        totalProcessQueries = $GroupResults.Count
        runningProcesses    = @($GroupResults | Where-Object processState -eq 'Running').Count
        notRunningProcesses = @($GroupResults | Where-Object processState -eq 'NotRunning').Count
        failedQueries       = @($GroupResults | Where-Object result -eq 'Failed').Count
    }
}

$ManagedExceptions = New-ManagedExceptionText -Results $ResultArray -Groups $ProcessGroups
$DurationSeconds = [math]::Round(($TimeEndedUtc - $TimeStartedUtc).TotalSeconds, 2)

$TimeZoneAbbreviation = if (
    $ReportTimeZone.IsDaylightSavingTime($TimeEndedEastern.DateTime)
) {
    'EDT'
}
else {
    'EST'
}

# Existing machine-level fields are retained for Adaptive Card compatibility.
$Payload = [ordered]@{
    schemaVersion     = '2.0'
    scriptName        = $ScriptName
    executionMode     = $ExecutionMode
    managedExceptions = $ManagedExceptions

    summary = [ordered]@{
        totalMachines       = $TotalMachines
        successful          = $SuccessfulMachineCount
        failed              = $FailedMachineCount
        totalProcesses      = $TotalProcessQueries
        runningProcesses    = $RunningProcessCount
        notRunningProcesses = $NotRunningProcessCount
        failedQueries       = $FailedQueryCount
        overallStatus       = $OverallStatus
        timestamp           = "$($TimeEndedEastern.ToString('yyyy-MM-dd HH:mm:ss')) $TimeZoneAbbreviation"
        timeStarted         = "$($TimeStartedEastern.ToString('yyyy-MM-dd HH:mm:ss')) $TimeZoneAbbreviation"
        timeEnded           = "$($TimeEndedEastern.ToString('yyyy-MM-dd HH:mm:ss')) $TimeZoneAbbreviation"
        timeZone            = $ReportTimeZoneId
        timeZoneLabel       = $TimeZoneAbbreviation
        utcOffset           = $TimeEndedEastern.ToString('zzz')
        durationSeconds     = $DurationSeconds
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
Write-Log "Process summary: Total=$TotalProcessQueries; StillRunning=$RunningProcessCount; Stopped=$NotRunningProcessCount; FailedTerminations=$FailedQueryCount."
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
    Write-Log '===== STEP 5 receivers finished in PRODUCTION mode ====='
}

if ($FailedMachineCount -gt 0) {
    exit 1
}

exit 0
