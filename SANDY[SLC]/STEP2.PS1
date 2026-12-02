#Requires -Version 7.4

<#
.SYNOPSIS
    Terminates configured application processes on remote Windows servers.

.DESCRIPTION
    Runs in PRODUCTION mode. The script terminates the configured processes on
    each machine using TASKKILL.EXE, then re-queries the process with
    TASKLIST.EXE to validate that no instances remain.

    Machine and process configuration is embedded in the script. TASKLIST and
    TASKKILL output is validated and parsed. Results are grouped, logged using
    Eastern Time, and sent to Power Automate using the common Adaptive Card
    payload used by the maintenance scripts.

.POWERSHELL_VERSION
    Minimum required version: PowerShell 7.4 Core.
    Validated target version: PowerShell 7.6.3 Core.

.NOTES
    Execution mode: PRODUCTION.
    The configured processes are terminated and their stopped state is
    validated.
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$TeamsWebhookUrl = 'https://1d4fad50e8f7e1b0b1bebdb55a10c1.11.environment.api.powerplatform.com:443/powerautomate/automations/direct/cu/00/workflows/dd66eb6714e1404db01e1ed226fa67ab/triggers/manual/paths/invoke?api-version=1&sp=%2Ftriggers%2Fmanual%2Frun&sv=1.0&sig=PArpVoyO9cg8HWD7MNIUOGgLxzVnsHfMtxevrOkftBQ',

    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$LogDirectory = 'C:\Maintenance\Logs'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ScriptName = 'MW Step 2 - CloseCDFApps'
$ExecutionMode = 'Production'
$ReportTimeZoneId = 'Eastern Standard Time'
$ReportTimeZone = [System.TimeZoneInfo]::FindSystemTimeZoneById($ReportTimeZoneId)
$GenericProcessNames = @('SFTPPuller.exe','CDFToIDISSender.exe')
$ProcessGroups=[ordered]@{
    'CDF Puller' = [ordered]@{
        Machines = @(
            'SUCIMCKEWEB01'
			'SUCIMCKEWEB02'
        )
        Processes = @(
            'SFTPPuller.exe'
        )
    }

    'CDF to IDIS' = [ordered]@{
        Machines = @(
            'SU6CDFWS1'
            'SU6CDFWS2'
        )
        Processes = @(
            'CDFToIDISSender.exe'
        )
    }
}

$RunStamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$LogFile = Join-Path -Path $LogDirectory -ChildPath "STEP2_$RunStamp.log"

function Write-Log {
    param (
        [Parameter(Mandatory)] [string]$Message,
        [ValidateSet('INFO', 'WARNING', 'ERROR')] [string]$Level = 'INFO'
    )

    $Now = [System.TimeZoneInfo]::ConvertTime(
        [System.DateTimeOffset]::UtcNow,
        $ReportTimeZone
    )
    $Label = if ($ReportTimeZone.IsDaylightSavingTime($Now.DateTime)) { 'EDT' } else { 'EST' }
    $Entry = "$($Now.ToString('yyyy-MM-dd HH:mm:ss')) $Label [$Level] $Message"
    Add-Content -LiteralPath $LogFile -Value $Entry -Encoding utf8

    if ($Level -eq 'ERROR') { Write-Host $Entry -ForegroundColor Red }
    elseif ($Level -eq 'WARNING') { Write-Host $Entry -ForegroundColor Yellow }
    else { Write-Host $Entry }
}

function Get-TasklistExecutablePath {
    $Candidates = @(
        (Join-Path $env:WINDIR 'System32\tasklist.exe')
        (Join-Path $env:WINDIR 'Sysnative\tasklist.exe')
    )

    foreach ($Candidate in $Candidates) {
        if (Test-Path -LiteralPath $Candidate -PathType Leaf) { return $Candidate }
    }

    $Command = Get-Command 'tasklist.exe' -CommandType Application -ErrorAction SilentlyContinue
    if ($null -ne $Command) { return $Command.Source }
    throw 'TASKLIST.EXE could not be found on the local Windows computer.'
}

function Get-TaskkillExecutablePath {
    $Candidates = @(
        (Join-Path $env:WINDIR 'System32\taskkill.exe')
        (Join-Path $env:WINDIR 'Sysnative\taskkill.exe')
    )

    foreach ($Candidate in $Candidates) {
        if (Test-Path -LiteralPath $Candidate -PathType Leaf) { return $Candidate }
    }

    $Command = Get-Command 'taskkill.exe' -CommandType Application -ErrorAction SilentlyContinue
    if ($null -ne $Command) { return $Command.Source }
    throw 'TASKKILL.EXE could not be found on the local Windows computer.'
}

function Test-ProcessGroupsConfiguration {
    param ([System.Collections.IDictionary]$Groups)

    if ($Groups.Count -eq 0) { throw 'ProcessGroups cannot be empty.' }

    foreach ($GroupName in $Groups.Keys) {
        $Configuration = $Groups[$GroupName]

        if ($null -eq $Configuration.Machines -or @($Configuration.Machines).Count -eq 0) {
            throw "Group '$GroupName' must contain at least one machine."
        }
        if ($null -eq $Configuration.Processes -or @($Configuration.Processes).Count -eq 0) {
            throw "Group '$GroupName' must contain at least one process."
        }
    }
}

function Stop-RemoteProcessResult {
    param (
        [string]$TasklistExecutable,
        [string]$TaskkillExecutable,
        [string]$GroupName,
        [string]$MachineName,
        [string]$ProcessName
    )

    $StartUtc = [System.DateTimeOffset]::UtcNow
    $ExitCode = $null
    $ProcessState = 'Unknown'
    $ProcessIds = @()

    try {
        Write-Log "Stopping '$ProcessName' on '$MachineName' in '$GroupName'."

        # First read the running instances so the termination is auditable.
        $Output = @(
            & $TasklistExecutable /S $MachineName /FI "IMAGENAME eq $ProcessName" /FO CSV /NH 2>&1 |
                ForEach-Object { $_.ToString().Trim() }
        )

        $ExitCode = $LASTEXITCODE
        $OutputText = ($Output | Where-Object { $_ }) -join ' '

        if ($ExitCode -ne 0) {
            if ([string]::IsNullOrWhiteSpace($OutputText)) {
                $OutputText = 'TASKLIST returned no diagnostic output.'
            }
            throw "TASKLIST returned exit code $ExitCode. $OutputText"
        }

        $Instances = [System.Collections.Generic.List[object]]::new()
        foreach ($Row in @($Output | Where-Object { $_ -match '^"' })) {
            try {
                $Parsed = $Row | ConvertFrom-Csv -Header @(
                    'ImageName', 'PID', 'SessionName', 'SessionNumber', 'MemoryUsage'
                )
                if ($Parsed.ImageName -ieq $ProcessName) { $Instances.Add($Parsed) }
            }
            catch {
                Write-Log "Could not parse TASKLIST row: $Row" 'WARNING'
            }
        }

        $ProcessIds = @($Instances | ForEach-Object { $_.PID })
        $InitialCount = $Instances.Count

        if ($InitialCount -eq 0) {
            # No running instance. The target state is already satisfied.
            $ProcessState = 'NotRunning'
            Write-Log "No running instance of '$ProcessName' was found on '$MachineName'. Nothing to terminate."
        }
        else {
            # Terminate every running instance of the process on the remote host.
            $KillOutput = @(
                & $TaskkillExecutable /S $MachineName /IM $ProcessName /F 2>&1 |
                    ForEach-Object { $_.ToString().Trim() }
            )

            $KillExitCode = $LASTEXITCODE
            $KillText = ($KillOutput | Where-Object { $_ }) -join ' '

            if ($KillExitCode -ne 0) {
                if ([string]::IsNullOrWhiteSpace($KillText)) {
                    $KillText = 'TASKKILL returned no diagnostic output.'
                }
                throw "TASKKILL returned exit code $KillExitCode. $KillText"
            }

            Write-Log "TASKKILL requested termination of '$ProcessName' on '$MachineName'. Instances=$InitialCount; Output='$KillText'."

            # Validate that no instance of the process remains.
            $VerifyOutput = @(
                & $TasklistExecutable /S $MachineName /FI "IMAGENAME eq $ProcessName" /FO CSV /NH 2>&1 |
                    ForEach-Object { $_.ToString().Trim() }
            )

            $ExitCode = $LASTEXITCODE
            $VerifyText = ($VerifyOutput | Where-Object { $_ }) -join ' '

            if ($ExitCode -ne 0) {
                if ([string]::IsNullOrWhiteSpace($VerifyText)) {
                    $VerifyText = 'TASKLIST returned no diagnostic output.'
                }
                throw "TASKLIST returned exit code $ExitCode while validating the process state. $VerifyText"
            }

            $Remaining = [System.Collections.Generic.List[object]]::new()
            foreach ($Row in @($VerifyOutput | Where-Object { $_ -match '^"' })) {
                try {
                    $Parsed = $Row | ConvertFrom-Csv -Header @(
                        'ImageName', 'PID', 'SessionName', 'SessionNumber', 'MemoryUsage'
                    )
                    if ($Parsed.ImageName -ieq $ProcessName) { $Remaining.Add($Parsed) }
                }
                catch {
                    Write-Log "Could not parse TASKLIST row: $Row" 'WARNING'
                }
            }

            if ($Remaining.Count -gt 0) {
                $ProcessState = 'Running'
                throw "Process '$ProcessName' still has $($Remaining.Count) running instance(s) after TASKKILL."
            }

            $ProcessState = 'NotRunning'
        }

        $DurationMs = [math]::Round(
            ([System.DateTimeOffset]::UtcNow - $StartUtc).TotalMilliseconds
        )

        return [pscustomobject][ordered]@{
            group         = $GroupName
            machine       = $MachineName
            process       = $ProcessName
            action        = 'TaskKill'
            processState  = $ProcessState
            instanceCount = 0
            processIds    = $ProcessIds
            genericProcess = ($GenericProcessNames -icontains $ProcessName)
            result         = 'Success'
            exitCode       = $ExitCode
            durationMs     = $DurationMs
            error          = $null
        }
    }
    catch {
        $DurationMs = [math]::Round(
            ([System.DateTimeOffset]::UtcNow - $StartUtc).TotalMilliseconds
        )
        $ErrorMessage = $_.Exception.Message
        Write-Log "Stop failed for '$ProcessName' on '$MachineName': $ErrorMessage" 'ERROR'

        return [pscustomobject][ordered]@{
            group          = $GroupName
            machine        = $MachineName
            process        = $ProcessName
            action         = 'TaskKill'
            processState   = $ProcessState
            instanceCount  = 0
            processIds     = $ProcessIds
            genericProcess = ($GenericProcessNames -icontains $ProcessName)
            result          = 'Failed'
            exitCode        = $ExitCode
            durationMs      = $DurationMs
            error           = $ErrorMessage
        }
    }
}

function New-CardDetails {
    param (
        [array]$Results,
        [System.Collections.IDictionary]$Groups
    )

    $Failed = @($Results | Where-Object result -eq 'Failed')

    if ($Failed.Count -eq 0) {
        return 'Failures: No failures detected. All configured processes were terminated successfully.'
    }

    $Lines = [System.Collections.Generic.List[string]]::new()

    if ($Failed.Count -gt 0) {
        $Lines.Add('Managed Exceptions')
        $Lines.Add('The following process terminations failed:')
        foreach ($GroupName in $Groups.Keys) {
            $Items = @($Failed | Where-Object group -eq $GroupName)
            if ($Items.Count -gt 0) {
                $Lines.Add('')
                $Lines.Add([string]$GroupName)
                foreach ($Item in $Items) {
                    $Lines.Add("$($Item.machine) / $($Item.process): $($Item.error)")
                }
            }
        }
    }

    return $Lines -join [Environment]::NewLine
}

function Send-PowerAutomateReport {
    param (
        [uri]$Uri,
        [System.Collections.IDictionary]$Payload
    )

    $Json = $Payload | ConvertTo-Json -Depth 10
    Invoke-RestMethod `
        -Uri $Uri `
        -Method Post `
        -ContentType 'application/json; charset=utf-8' `
        -Body ([System.Text.Encoding]::UTF8.GetBytes($Json)) `
        -TimeoutSec 60 | Out-Null
}

if (-not (Test-Path -LiteralPath $LogDirectory)) {
    New-Item -ItemType Directory -Path $LogDirectory -Force | Out-Null
}
if ($PSVersionTable.PSEdition -ne 'Core') { throw 'PowerShell Core is required.' }
if ($env:OS -ne 'Windows_NT') { throw 'Windows is required.' }

Test-ProcessGroupsConfiguration -Groups $ProcessGroups
$TasklistExecutable = Get-TasklistExecutablePath
$TaskkillExecutable = Get-TaskkillExecutablePath
$StartUtc = [System.DateTimeOffset]::UtcNow
$StartEastern = [System.TimeZoneInfo]::ConvertTime($StartUtc, $ReportTimeZone)
$Results = [System.Collections.Generic.List[object]]::new()

Write-Log '===== STEP 2 started in PRODUCTION mode ====='
Write-Log 'The configured processes will be terminated on every machine as part of the maintenance window, and the stopped state will be validated.'

foreach ($GroupName in $ProcessGroups.Keys) {
    $Configuration = $ProcessGroups[$GroupName]

    foreach ($Machine in $Configuration.Machines) {

        # Start with the processes shared by every machine in the group.
        $ProcessesForMachine = @($Configuration.Processes)

        # Add processes assigned only to the current machine.
        if (
            $Configuration.Contains('MachineSpecificProcesses') -and
            $Configuration.MachineSpecificProcesses.Contains($Machine)
        ) {
            $ProcessesForMachine += @(
                $Configuration.MachineSpecificProcesses[$Machine]
            )
        }

        # Remove duplicate process names before running the queries.
        $ProcessesForMachine = @(
            $ProcessesForMachine |
                Sort-Object -Unique
        )

        foreach ($Process in $ProcessesForMachine) {
            $Result = Stop-RemoteProcessResult `
                -TasklistExecutable $TasklistExecutable `
                -TaskkillExecutable $TaskkillExecutable `
                -GroupName $GroupName `
                -MachineName $Machine `
                -ProcessName $Process

            $Results.Add($Result)
        }
    }
}

$EndUtc = [System.DateTimeOffset]::UtcNow
$EndEastern = [System.TimeZoneInfo]::ConvertTime($EndUtc, $ReportTimeZone)
$ResultArray = @($Results | ForEach-Object { $_ })
$Machines = @($ProcessGroups.Values.Machines | ForEach-Object { $_ } | Sort-Object -Unique)
$FailedMachines = @($Machines | Where-Object {
    $CurrentMachine = $_
    @($ResultArray | Where-Object {
        $_.machine -eq $CurrentMachine -and $_.result -eq 'Failed'
    }).Count -gt 0
})

$TotalMachines = $Machines.Count
$FailedCount = $FailedMachines.Count
$SuccessCount = $TotalMachines - $FailedCount
$TotalProcesses = $ResultArray.Count
$RunningCount = @($ResultArray | Where-Object processState -eq 'Running').Count
$NotRunningCount = @($ResultArray | Where-Object processState -eq 'NotRunning').Count
$FailedQueryCount = @($ResultArray | Where-Object result -eq 'Failed').Count
$OverallStatus = if ($FailedCount -eq 0) { 'Success' }
elseif ($SuccessCount -eq 0) { 'Failed' }
else { 'PartialSuccess' }

$GroupSummary = foreach ($GroupName in $ProcessGroups.Keys) {
    $GroupResults = @($ResultArray | Where-Object group -eq $GroupName)
    [pscustomobject][ordered]@{
        groupName           = $GroupName
        totalMachines       = @($ProcessGroups[$GroupName].Machines | Sort-Object -Unique).Count
        totalProcessQueries = $GroupResults.Count
        runningProcesses    = @($GroupResults | Where-Object processState -eq 'Running').Count
        notRunningProcesses = @($GroupResults | Where-Object processState -eq 'NotRunning').Count
        failedQueries       = @($GroupResults | Where-Object result -eq 'Failed').Count
    }
}

$TimeZoneLabel = if ($ReportTimeZone.IsDaylightSavingTime($EndEastern.DateTime)) {
    'EDT'
}
else {
    'EST'
}
$DurationSeconds = [math]::Round(($EndUtc - $StartUtc).TotalSeconds, 2)

$Payload = [ordered]@{
    schemaVersion     = '2.0'
    scriptName        = $ScriptName
    executionMode     = $ExecutionMode
    managedExceptions = New-CardDetails -Results $ResultArray -Groups $ProcessGroups
    summary = [ordered]@{
        totalMachines       = $TotalMachines
        successful          = $SuccessCount
        failed              = $FailedCount
        totalProcesses      = $TotalProcesses
        runningProcesses    = $RunningCount
        notRunningProcesses = $NotRunningCount
        failedQueries       = $FailedQueryCount
        overallStatus       = $OverallStatus
        timestamp           = "$($EndEastern.ToString('yyyy-MM-dd HH:mm:ss')) $TimeZoneLabel"
        timeStarted         = "$($StartEastern.ToString('yyyy-MM-dd HH:mm:ss')) $TimeZoneLabel"
        timeEnded           = "$($EndEastern.ToString('yyyy-MM-dd HH:mm:ss')) $TimeZoneLabel"
        timeZone            = $ReportTimeZoneId
        timeZoneLabel       = $TimeZoneLabel
        utcOffset           = $EndEastern.ToString('zzz')
        durationSeconds     = $DurationSeconds
    }
    execution = [ordered]@{
        hostName          = $env:COMPUTERNAME
        powerShellVersion = $PSVersionTable.PSVersion.ToString()
        powerShellEdition = $PSVersionTable.PSEdition
        mode              = $ExecutionMode
        action            = 'Terminate configured remote processes'
        reportTimeZone    = $ReportTimeZoneId
        timeZoneLabel     = $TimeZoneLabel
    }
    groups  = @($GroupSummary)
    results = $ResultArray
}

Write-Log "Summary: Machines=$TotalMachines; Successful=$SuccessCount; Failed=$FailedCount; StillRunning=$RunningCount; Stopped=$NotRunningCount; FailedTerminations=$FailedQueryCount."

try {
    Send-PowerAutomateReport -Uri $TeamsWebhookUrl -Payload $Payload
    Write-Log 'Power Automate accepted the report.'
}
catch {
    Write-Log "Power Automate notification failed: $($_.Exception.Message)" 'ERROR'
    throw
}
finally {
    Write-Log '===== STEP 2 finished in PRODUCTION mode ====='
}

if ($FailedCount -gt 0) { exit 1 }
exit 0
