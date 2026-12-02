#Requires -Version 7.4

<#
.SYNOPSIS
    Stops IIS-related Windows services on grouped remote Windows servers.

.DESCRIPTION
    Runs in PRODUCTION mode. IIS is stopped on every remote machine with
    IISRESET.EXE /stop executed through Invoke-Command using the dedicated
    maintenance credentials, and then both the WAS and W3SVC services are
    validated until they reach the STOPPED state. iisreset stops both services
    together, so W3SVC is not restarted by its parent service.

    IISRESET.EXE runs on the REMOTE server (not on the computer that launches
    the script) because iisreset.exe may not be installed locally. SC.EXE is
    only used to re-query the remote WAS and W3SVC services and to confirm
    their STOPPED state.

    Machines inside every group are processed IN PARALLEL. The number of
    concurrent machines is controlled by the ThrottleLimit parameter
    (default 8). Groups are still processed sequentially in the configured
    order, and the final report is re-ordered to keep the original group and
    machine sequence, so the existing Power Automate flow does not require
    any change. Log writes from the parallel workers are serialized with a
    mutex so log lines are never interleaved.

    Each machine gets a maximum of two attempts. If a machine fails in the
    first pass, a retry pass runs after the whole group has finished and
    retries only the failed machines of that group. This keeps one slow or
    unreachable machine from delaying the rest of the group. The 60 second
    validation window is the same in both attempts.

    The script records the result for each machine, builds grouped managed
    exceptions, writes an Eastern Time log, and sends a JSON payload to the
    existing Power Automate HTTP trigger.

.POWERSHELL_VERSION
    Minimum required version: PowerShell 7.4 Core.
    Validated target version: PowerShell 7.6.3 Core.

.TIME_ZONE
    Report timestamps use Windows time zone ID "Eastern Standard Time".
    Windows automatically displays EST or EDT according to the execution date.
    UTC is retained internally only for accurate duration calculations.

.NOTES
    Update $MachineGroups with the final IIS server groups.
    Execution mode: PRODUCTION.
    IIS is stopped remotely with iisreset /stop and the STOPPED state of the
    WAS and W3SVC services is validated with SC.EXE.
    Tune parallelism with -ThrottleLimit (1-32). Higher values are faster
    but open more concurrent WSMan sessions from the executing computer.
#>

[CmdletBinding()]
param (
    # Default Power Automate HTTP trigger URL for Step 4 IIS.
    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$TeamsWebhookUrl = 'https://1d4fad50e8f7e1b0b1bebdb55a10c1.11.environment.api.powerplatform.com:443/powerautomate/automations/direct/cu/00/workflows/dd66eb6714e1404db01e1ed226fa67ab/triggers/manual/paths/invoke?api-version=1&sp=%2Ftriggers%2Fmanual%2Frun&sv=1.0&sig=PArpVoyO9cg8HWD7MNIUOGgLxzVnsHfMtxevrOkftBQ',

    # Local directory used to store timestamped execution logs.
    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$LogDirectory = 'C:\Maintenance\Logs',

    # Maximum number of machines processed concurrently inside each group.
    [Parameter(Mandatory = $false)]
    [ValidateRange(1, 32)]
    [int]$ThrottleLimit = 8
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# -----------------------------------------------------------------------------
# Script configuration
# -----------------------------------------------------------------------------

$ScriptName = 'MW Step 4 - IIS_Stop'
$ExecutionMode = 'Production'
$StopAction = 'Stop WAS and W3SVC services'

# IIS service dependencies stopped on each remote machine.
# W3SVC is stopped before WAS so the parent service does not restart it.
$RequiredIisServices = @(
    'W3SVC'
    'WAS'
)

# Windows dynamically applies EST (UTC-05:00) or EDT (UTC-04:00).
$ReportTimeZoneId = 'Eastern Standard Time'
$ReportTimeZone = [System.TimeZoneInfo]::FindSystemTimeZoneById($ReportTimeZoneId)

# Replace the examples below with the final IIS server groups.
# The ordered dictionary preserves the group order in reports and exceptions.
$MachineGroups = [ordered]@{
    'IDIS WEB' = @(
        'SU6IDISWEB2'
        'SU6IDISWEB3'
		'SU6IDISWEB4'
		'SU6IDISWEB5'
		'SU6IDISWEB6'
		'SU6IDISWEB7'
		'SU6IDISWEB8'
		'SU6IDISWEB9'
    )
    'IDIS API [Short Term]' = @(
        'SUCIMIDISAPI01'
        'SUCIMIDISAPI02'
    )
	'IDIS API [Long Term]' = @(
        'SUCIMIDISWAPI1'
        'SUCIMIDISWAPI2'
		'SUCIMIDISWAPI3'
		'SUCIMIDISWAPI4'
    )
    'MOBILE' = @(
        'SUCIMMOBWEB01'
        'SUCIMMOBWEB02'
		'SUCIMMOBWEB03'
		'SUCIMMOBWEB04'
    )
	'CIM SERVERS' = @(
        'SUCIMFTPS1'
        'SUCIMFTPS2'
		'SUCIMFTPS3'
		'SUCIMFTPS4'
    )
    'BDIS WEB' = @(
        'SU6BDISWEB2'
        'SU6BDISWEB3'
		'SU6BDISWEB4'
		'SU6BDISWEB5'
    )
	'BDIS SOAP' = @(
        'SU6BDISSOAP1'
        'SU6BDISSOAP2'
		'SU6BDISSOAP3'
		'SU6BDISSOAP4'
		'SU6BDISSOAP5'
		'SU6BDISSOAP6'
		'SU6BDISSOAP7'
		'SU6BDISSOAP8'
    )
    'BDIS QVM' = @(
        'SU6QVMSOAP1'
        'SU6QVMSOAP2'
		'SU6QVMSOAP3'
    )
	'BDIS REST' = @(
        'SUCIMBDISREST01'
        'SUCIMBDISREST02'
		'SUCIMBDISREST03'
		'SUCIMBDISREST04'
    )
    'ICA WEB' = @(
        'SU6BOCWEB1'
        'SU6BOCWEB2'
		'SU6BOCWEB3'
		'SU6BOCWEB4'
		'SU6BOCWEB5'
    )
	'HARBOR PAYMENT' = @(
        'SUCIMHPWEB01'
        'SUCIMHPWEB02'

    )
	'SIR WEB' = @(
        'SU6SIRWEB1'
        'SU6SIRWEB3'

    )
}

$RunStamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$LogFile = Join-Path -Path $LogDirectory -ChildPath "STEP4-IIS_$RunStamp.log"

# Dedicated maintenance credential used for every remote iisreset call.
# Created once at script scope and reused by all parallel workers.
$MaintenanceSecureString = ConvertTo-SecureString 'D1sprod345' -AsPlainText -Force
$MaintenanceCredential = [System.Management.Automation.PSCredential]::new('upsdiv\su6disprod', $MaintenanceSecureString)

# Unnamed mutex shared by every parallel worker to serialize log file
# writes, so concurrent machines never interleave lines or cause file
# sharing violations.
$LogMutex = [System.Threading.Mutex]::new($false)

# Shared logging action used by both the main thread (through Write-Log)
# and the parallel workers. All inputs are explicit because scriptblocks
# executed inside ForEach-Object -Parallel do not inherit variables or
# functions from the calling scope.
$WriteLogAction = {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [string]$Message,

        [Parameter(Mandatory = $false)]
        [ValidateSet('INFO', 'WARNING', 'ERROR')]
        [string]$Level = 'INFO',

        [Parameter(Mandatory)]
        [string]$LogFile,

        [Parameter(Mandatory)]
        [System.TimeZoneInfo]$TimeZone,

        [Parameter(Mandatory)]
        [System.Threading.Mutex]$Mutex
    )

    $NowEastern = [System.TimeZoneInfo]::ConvertTime(
        [System.DateTimeOffset]::UtcNow,
        $TimeZone
    )

    $ZoneLabel = if ($TimeZone.IsDaylightSavingTime($NowEastern.DateTime)) {
        'EDT'
    }
    else {
        'EST'
    }

    $Entry = "$($NowEastern.ToString('yyyy-MM-dd HH:mm:ss')) $ZoneLabel [$Level] $Message"

    $null = $Mutex.WaitOne()
    try {
        Add-Content -LiteralPath $LogFile -Value $Entry -Encoding utf8
    }
    finally {
        $Mutex.ReleaseMutex()
    }

    switch ($Level) {
        'ERROR'   { Write-Host $Entry -ForegroundColor Red }
        'WARNING' { Write-Host $Entry -ForegroundColor Yellow }
        default   { Write-Host $Entry }
    }
}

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

    # Delegates to the shared logging action so the main thread and the
    # parallel workers always write through the same mutex-protected path.
    & $WriteLogAction -Message $Message -Level $Level -LogFile $LogFile -TimeZone $ReportTimeZone -Mutex $LogMutex
}

# -----------------------------------------------------------------------------
# Native Windows command discovery
# -----------------------------------------------------------------------------

function Get-ScExecutablePath {
    [CmdletBinding()]
    param ()

    # SC.EXE is a standard Windows utility. Resolve its full path before any
    # remote query so a missing executable produces one clear local error.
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
# IIS stop worker (executed inside parallel runspaces)
# -----------------------------------------------------------------------------

# The per-machine logic is defined as a scriptblock instead of a function
# because ForEach-Object -Parallel runs every iteration in an independent
# runspace that does not inherit functions or variables from the calling
# scope. All required values are therefore received through explicit
# parameters. The behavior is identical to the previous sequential version:
# iisreset /stop on the remote server, then SC.EXE validation until both
# WAS and W3SVC report STOPPED (max 60 seconds).
$StopIisWorkerAction = {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [string]$ScExecutable,
        [Parameter(Mandatory)] [string]$GroupName,
        [Parameter(Mandatory)] [string]$MachineName,
        [Parameter(Mandatory)] [array]$ServiceNames,
        [Parameter(Mandatory)] [System.Management.Automation.PSCredential]$Credential,
        [Parameter(Mandatory)] [string]$LogFile,
        [Parameter(Mandatory)] [System.TimeZoneInfo]$TimeZone,
        [Parameter(Mandatory)] [System.Threading.Mutex]$LogMutex,
        [Parameter(Mandatory)] [scriptblock]$LogAction
    )

    # Thread-safe logging helper: delegates to the shared logging action,
    # which serializes file access with the shared mutex.
    function Write-WorkerLog {
        [CmdletBinding()]
        param (
            [Parameter(Mandatory)] [string]$Message,

            [Parameter(Mandatory = $false)]
            [ValidateSet('INFO', 'WARNING', 'ERROR')]
            [string]$Level = 'INFO'
        )

        & $LogAction -Message $Message -Level $Level -LogFile $LogFile -TimeZone $TimeZone -Mutex $LogMutex
    }

    $MachineStartUtc = [System.DateTimeOffset]::UtcNow
    $ServiceResults = [System.Collections.Generic.List[object]]::new()

    try {
        Write-WorkerLog "Stopping IIS on '$MachineName' via iisreset /stop using Invoke-Command."
        try {
            Invoke-Command -ComputerName $MachineName -Credential $Credential -ScriptBlock { iisreset /stop } -ErrorAction Stop 2>&1 | ForEach-Object { Write-WorkerLog "iisreset remote: $_" 'INFO' }
        } catch {
            Write-WorkerLog "Invoke-Command for iisreset failed on '$MachineName': $($_.Exception.Message)" 'ERROR'
        }

        # Poll until both WAS and W3SVC reach STOPPED (max 60s)
        $WaitDeadline = [System.DateTime]::UtcNow.AddSeconds(60)
        do {
            Start-Sleep -Seconds 2
            $AllStopped = $true
            foreach ($ServiceName in $ServiceNames) {
                $QueryOut = @(& $ScExecutable "\\$MachineName" query $ServiceName 2>&1 | ForEach-Object { $_.ToString().Trim() })
                $qExit = $LASTEXITCODE
                if ($qExit -ne 0) {
                    throw "Service '$ServiceName' query returned exit code $qExit. $(($QueryOut | Where-Object { $_ }) -join ' ')"
                }
                $state = 'UNKNOWN'
                foreach ($Line in $QueryOut) {
                    if ($Line -match 'STATE\s*:\s*\d+\s+(?<State>[A-Z_]+)') { $state = $Matches.State; break }
                }
                # record result for this service
                $svcObj = [pscustomobject][ordered]@{
                    service  = $ServiceName
                    state    = $state
                    exitCode = 0
                    output   = 'Validated after iisreset /stop'
                }
                # add/update to list
                $existing = $ServiceResults | Where-Object { $_.service -eq $ServiceName } | Select-Object -First 1
                if ($null -eq $existing) {
                    $ServiceResults.Add($svcObj) | Out-Null
                } else {
                    # replace
                    $idx = $ServiceResults.IndexOf($existing)
                    if ($idx -ge 0) { $ServiceResults[$idx] = $svcObj }
                }
                if ($state -ne 'STOPPED') { $AllStopped = $false }
            }
            if ($AllStopped) { break }
        } while ([System.DateTime]::UtcNow -lt $WaitDeadline)

        $NotStopped = @($ServiceResults | Where-Object { $_.state -ne 'STOPPED' })
        if ($NotStopped.Count -gt 0) {
            $StateDetails = @($NotStopped | ForEach-Object { "$($_.service)=$($_.state)" }) -join ', '
            throw "One or more required IIS services did not stop after iisreset /stop. $StateDetails"
        }

        $DurationMs = [math]::Round(([System.DateTimeOffset]::UtcNow - $MachineStartUtc).TotalMilliseconds)
        $StatusText = @($ServiceResults | ForEach-Object { "$($_.service)=$($_.state)" }) -join '; '
        Write-WorkerLog "IIS stop succeeded on '$MachineName'. $StatusText; DurationMs=$DurationMs."

        return [pscustomobject][ordered]@{
            group           = $GroupName
            machine         = $MachineName
            component       = 'IIS'
            action          = 'StopServices'
            command         = 'iisreset /stop and query W3SVC/WAS'
            iisStatus       = 'Stopped'
            wasState        = ($ServiceResults | Where-Object { $_.service -eq 'WAS' }).state
            w3svcState      = ($ServiceResults | Where-Object { $_.service -eq 'W3SVC' }).state
            serviceStatuses = @($ServiceResults)
            result          = 'Success'
            exitCode        = 0
            durationMs      = $DurationMs
            error           = $null
        }
    }
    catch {
        $DurationMs = [math]::Round(([System.DateTimeOffset]::UtcNow - $MachineStartUtc).TotalMilliseconds)
        $ErrorMessage = $_.Exception.Message
        $WasState = @($ServiceResults | Where-Object { $_.service -eq 'WAS' } | Select-Object -ExpandProperty state -First 1)
        $W3svcState = @($ServiceResults | Where-Object { $_.service -eq 'W3SVC' } | Select-Object -ExpandProperty state -First 1)
        Write-WorkerLog "IIS stop failed on '$MachineName' in group '$GroupName'. Error='$ErrorMessage'." 'ERROR'
        return [pscustomobject][ordered]@{
            group           = $GroupName
            machine         = $MachineName
            component       = 'IIS'
            action          = 'StopServices'
            command         = 'iisreset /stop and query W3SVC/WAS'
            iisStatus       = 'StopFailed'
            wasState        = if ($WasState.Count -gt 0) { $WasState[0] } else { 'UNKNOWN' }
            w3svcState      = if ($W3svcState.Count -gt 0) { $W3svcState[0] } else { 'UNKNOWN' }
            serviceStatuses = @($ServiceResults)
            result          = 'Failed'
            exitCode        = 1
            durationMs      = $DurationMs
            error           = $ErrorMessage
        }
    }
}

# ForEach-Object -Parallel does not accept scriptblock values through
# $using: (PowerShell 7.4+ raises an error), so the worker and the shared
# logging action are passed to the parallel runspaces as source text and
# re-created there with [scriptblock]::Create().
$WriteLogActionText = $WriteLogAction.ToString()
$StopIisWorkerActionText = $StopIisWorkerAction.ToString()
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
    $Lines.Add('The following machines failed to stop IIS:')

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

Write-Log '===== STEP 4 IIS started in PRODUCTION mode ====='
Write-Log "ScriptName: $ScriptName"
Write-Log "ExecutionMode: $ExecutionMode"
Write-Log "Action: $StopAction"
Write-Log "SC executable: $ScExecutable"
Write-Log "PowerShell: $($PSVersionTable.PSVersion) $($PSVersionTable.PSEdition)"
Write-Log "Report time zone: $ReportTimeZoneId"
Write-Log "Parallelism: up to $ThrottleLimit machines are processed concurrently inside each group."
Write-Log 'The WAS and W3SVC services will be stopped on every configured machine as part of the maintenance window, and the STOPPED state will be validated.'

foreach ($GroupName in $MachineGroups.Keys) {
    $ConfiguredMachines = @($MachineGroups[$GroupName])
    Write-Log "Processing group '$GroupName' ($($ConfiguredMachines.Count) machines, up to $ThrottleLimit concurrent)."

    # Machines inside the group run in parallel; groups themselves are still
    # processed sequentially in the configured order. ForEach-Object -Parallel
    # emits each result as soon as its worker finishes, so the output order is
    # not guaranteed; the lookup below restores the configured machine order
    # so the final report keeps the original sequence.
    $GroupResults = $ConfiguredMachines | ForEach-Object -Parallel {
        # Scriptblock values cannot be passed with $using:, so the worker and
        # the shared logging action are re-created from their source text
        # inside each parallel runspace.
        $WorkerAction = [scriptblock]::Create($using:StopIisWorkerActionText)
        $LogAction = [scriptblock]::Create($using:WriteLogActionText)

        & $WorkerAction `
            -MachineName $PSItem `
            -GroupName $using:GroupName `
            -ScExecutable $using:ScExecutable `
            -ServiceNames $using:RequiredIisServices `
            -Credential $using:MaintenanceCredential `
            -LogFile $using:LogFile `
            -TimeZone $using:ReportTimeZone `
            -LogMutex $using:LogMutex `
            -LogAction $LogAction
    } -ThrottleLimit $ThrottleLimit

    $ResultLookup = @{}
    foreach ($Result in @($GroupResults)) {
        $ResultLookup[$Result.machine] = $Result
    }

    # Second (and last) attempt for the machines that failed in the first
    # pass. The retry only covers the failed machines of the current group and
    # runs after the whole group has finished, so one slow or unreachable
    # machine does not hold up the rest of the group. The 60 second validation
    # window inside the worker is not changed.
    $RetryMachines = @(
        $ConfiguredMachines | Where-Object {
            $CurrentMachine = $_
            $null -eq $ResultLookup[$CurrentMachine] -or
            $ResultLookup[$CurrentMachine].result -eq 'Failed'
        }
    )

    if ($RetryMachines.Count -gt 0) {
        Write-Log "Retry pass for group '$GroupName': $($RetryMachines.Count) machine(s) failed in the first attempt (attempt 2 of 2). Machines: $($RetryMachines -join ', ')." 'WARNING'

        $RetryResults = $RetryMachines | ForEach-Object -Parallel {
            # The worker and the shared logging action are re-created from
            # their source text inside each parallel runspace, exactly as in
            # the first pass.
            $WorkerAction = [scriptblock]::Create($using:StopIisWorkerActionText)
            $LogAction = [scriptblock]::Create($using:WriteLogActionText)

            & $WorkerAction `
                -MachineName $PSItem `
                -GroupName $using:GroupName `
                -ScExecutable $using:ScExecutable `
                -ServiceNames $using:RequiredIisServices `
                -Credential $using:MaintenanceCredential `
                -LogFile $using:LogFile `
                -TimeZone $using:ReportTimeZone `
                -LogMutex $using:LogMutex `
                -LogAction $LogAction
        } -ThrottleLimit $ThrottleLimit

        foreach ($Result in @($RetryResults)) {
            if ($null -ne $Result) {
                $ResultLookup[$Result.machine] = $Result
            }
        }
    }

    foreach ($MachineName in $ConfiguredMachines) {
        $Result = $ResultLookup[$MachineName]

        # Defensive fallback: if a worker ended without returning a result
        # object, record the machine as failed so reporting stays complete.
        if ($null -eq $Result) {
            Write-Log "No result was returned for '$MachineName' in group '$GroupName'. Recording the machine as failed." 'ERROR'
            $Result = [pscustomobject][ordered]@{
                group           = $GroupName
                machine         = $MachineName
                component       = 'IIS'
                action          = 'StopServices'
                command         = 'iisreset /stop and query W3SVC/WAS'
                iisStatus       = 'StopFailed'
                wasState        = 'UNKNOWN'
                w3svcState      = 'UNKNOWN'
                serviceStatuses = @()
                result          = 'Failed'
                exitCode        = 1
                durationMs      = 0
                error           = 'The parallel worker ended without returning a result object.'
            }
        }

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
        action            = $StopAction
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
    Write-Log '===== STEP 4 IIS finished in PRODUCTION mode ====='
}

if ($FailedCount -gt 0) {
    exit 1
}

exit 0
