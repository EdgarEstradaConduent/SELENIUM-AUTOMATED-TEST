#Requires -Version 7.4

<#
.SYNOPSIS
    Terminates configured application processes on remote Windows servers.

.DESCRIPTION
    Runs in PRODUCTION mode. The script terminates the configured processes on
    each machine using TASKKILL.EXE, then re-queries the process with
    TASKLIST.EXE to validate that no instances remain.

    TASKLIST and TASKKILL output is validated and parsed. TASKKILL returns as
    soon as the termination is requested, so the process state is re-checked
    every 2 seconds for up to 30 seconds before a termination is reported as
    failed. Results are grouped, logged using Eastern Time, and sent to Power
    Automate using the common Adaptive Card payload used by the maintenance
    scripts.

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

$ScriptName = 'MW Step 6 - CloseApps'
$ExecutionMode = 'Production'
$ReportTimeZoneId = 'Eastern Standard Time'
$ReportTimeZone = [System.TimeZoneInfo]::FindSystemTimeZoneById($ReportTimeZoneId)
$GenericProcessNames = @('LINQPad.exe','powershell.exe')
$ProcessGroups=[ordered]@{
    'ADMIN - LINQPAD' = [ordered]@{
        Machines = @(
            'SU6QVMBURN2'
			'LU6QVMBURN2'
			'SU6IDISWEB2'
        )
        Processes = @(
            'LINQPad.exe'
        )
    }

    'IDIS - DATAFEED' = [ordered]@{
        Machines = @(
            'SU6IDISPROD1'
        )
        Processes = @(
            'SFTPWatchPush.exe'
        )
    }

    'IDIS - SIRSTORE ' = [ordered]@{
        Machines = @(
            'SU6IDISWS3'
            'LU6IDISWS3'
        )
        Processes = @(
            'PopulateExportPushQueue.exe'
            'UpsSirStore.exe'
        )
    }

    'IDIS - DOCINSERT' = [ordered]@{
        Machines = @(
            'SU6IDISWS4'
        )
        Processes = @(
            'IDISInsDoc.exe'
        )
    }

    'IDIS - MATCH' = [ordered]@{
        Machines = @(
            'SU6IDISWS5'
            'LU6IDISWS5'
        )
        Processes = @(
            'IdxKeyMatching.exe'
        )
    }

    'IDIS - OPSYSSYNC' = [ordered]@{
        Machines = @(
            'SU6IDISWS6'
            'LU6IDISWS6'
        )
        Processes = @(
            'OpSysSync.exe'
            'OpSysTableLoad.exe'
        )
    }

    'IDIS - WINCCDETECT' = [ordered]@{
        Machines = @(
            'SU6IDISWS7'
        )
        Processes = @(
            'WinCCDetect.exe'
            'WinCCMask.exe'
        )
    }

    'IDIS - GETBLANKBLDGS' = [ordered]@{
        Machines = @(
            'SU6IDISWS8'
        )
        Processes = @(
            'GetBlankBldgs.exe'
        )
    }

    'IDIS - SFTPPUSH' = [ordered]@{
        Machines = @(
            'SU6IDISWS9'
            'SU6IDISWS11'
            'SU6IDISWS12'
            'SU6IDISWS14'
            'SU6IDISWS15'
            'SU6IDISWS16'
        )
        Processes = @(
            'SFTPPush.exe'
        )
    }

    'IDIS - SFTPPUSH 2' = [ordered]@{
        Machines = @(
            'SU6IDISWS10'
            'SU6IDISWS13'
            'SU6IDISWS17'
        )
        Processes = @(
            'SFTPPush.exe'
            'PriorityUpdt.exe'
        )
    }

    'PAPERLESS' = [ordered]@{
        Machines = @(
            'SU6PAPWS1'
			'LU6PAPWS1'
        )
	# These processes are expected on every machine in this group.
        Processes = @(
            'UDCFix.exe'
            'VirtualDocsDatafeed.exe'
            'PPLSDataFeed.exe'
            'FileFeedPreprocessor.exe'

        )
    # These processes are expected only on the specified machines.

		MachineSpecificProcesses = [ordered]@{
			'SU6PAPWS1' = @(
				'PaperlessDataFeedCopy.exe'
				'IDISZipSender.exe'
			)
		}
	}
	
    'PAPERLESS - PPLSANNOTATE' = [ordered]@{
        Machines = @(
            'SU6PAPWS2'
            'SU6PAPWS3'
        )
        Processes = @(
            'PPLSAnnotate.exe'
            'IDISZipSender.exe'
        )
    }

    'PAPERLESS - SIGHEAD_EXTRACT [WEST-SLC]' = [ordered]@{
        Machines = @(
            'SU6PAPWS4'
        )
        Processes = @(
            'SigHead_Extract.exe'
            'IDISZipSender.exe'
        )
    }

    'PAPERLESS - SIGNATURESRVR [EAST-C1]' = [ordered]@{
        Machines = @(
            'LU6PAPWS4'
        )
        Processes = @(
            'SignatureSrvr.exe'
        )
    }	

    'IDIS - UMF' = [ordered]@{
        Machines = @(
            'SU6PAPWS5'
			'SUCIMUFAPP01'
			'SUCIMUFAPP02'
        )
        Processes = @(
            'IDISZipSender.exe'
            'PDF2TIFF.exe'
        )
    }

    'BCC - GENERALWATCHER' = [ordered]@{
        Machines = @(
            'SUCIMBCCDF1'
        )
        Processes = @(
            'GeneralWatcher.exe'
            'BCCXMLgenerator.exe'
        )
    }

    'BDIS APPS' = [ordered]@{
		Machines = @(
			'SUCIMBDISRCV1'
			'SUCIMBDISRCV2'
		)

    # These processes are expected on every machine in this group.
		Processes = @(
			'DISValidateLogin.exe'
			'Confirm.exe'
			'RecvImgFileProj.exe'
			'BDISsslValidateLogin.exe'
			'BDISsslConfirm.exe'
		)

    # These processes are expected only on the specified machines.
		MachineSpecificProcesses = [ordered]@{
			'SUCIMBDISRCV1' = @(
				'DIS2Sync.exe'
				'DIS2SyncReverse.exe'
			)
		}
	}

    'BDIS - IDISGENERICFTP' = [ordered]@{
        Machines = @(
            'SUCIMBDISMCH1'
        )
        Processes = @(
            'IDISGenericFtp.exe'
            'powershell.exe'
        )
    }

    'ICA - BOC_DATAFEED' = [ordered]@{
        Machines = @(
            'SU6BOCPROD1'
        )
        Processes = @(
            'BOC_DataFeed.exe'
            'BOC_DataFeed_For_CIS.exe'
            'ICADataFeed.exe'
            'ICADataFeedWS.exe'
            'DataFeedFormatter.exe'
            'SFTPWatchPush.exe'
        )
    }

    'ICA - ICADATAFEEDWATCHER' = [ordered]@{
        Machines = @(
            'SU6BOCPROD2'
        )
        Processes = @(
            'ICADataFeedWatcher.exe'
            'SFTPWatchPush.exe'
            'CISDataFeedWatcher.exe'
        )
    }

    'SIR - ASIAPULL' = [ordered]@{
        Machines = @(
            'SU6SIRWS1'
        )
        Processes = @(
            'AsiaPull.exe'
            'ISIR_AsiaSIR_Copy.exe'
            'ISIRPull.exe'
            'SirSync.exe'
        )
    }

    'SIR - EUROSIRCOPY' = [ordered]@{
        Machines = @(
            'SU6SIRWS2'
        )
        Processes = @(
            'EuroSIRCopy.exe'
            'SIRCopy.exe'
        )
    }

    'MOB - IDISZIPSENDER' = [ordered]@{
        Machines = @(
            'SUCIMMOBWS1'
        )
        Processes = @(
            'IDISZipSender.exe'
        )
    }

    'OCR - OCRPROCESSOR' = [ordered]@{
        Machines = @(
            'SUCIMAZRCON01'
        )
        Processes = @(
            'OCRProcessor.exe'
            'powershell.exe'
			'LINQPad.exe'
        )
    }

    'OCR - OCRPROCESSOR 2' = [ordered]@{
        Machines = @(
            'SUCIMAZRCON02'
        )
        Processes = @(
            'OCRProcessor.exe'
            'ReclassifyProcessorOP.exe'
            'powershell.exe'
        )
    }

    'OCR - FILEBROADCASTER' = [ordered]@{
        Machines = @(
            'SUCIMAZRCON03'
        )
        Processes = @(
            'FileBroadcaster.exe'
            'powershell.exe'
			'LINQPad.exe'
        )
    }

    'SLA - SLASENDERPROCESSOR' = [ordered]@{
        Machines = @(
            'SUCIMMODWS01'
        )
        Processes = @(
            'SLASenderProcessor.exe'
        )
    }

    'SLA - SLAOCREVENTLOGSYNC' = [ordered]@{
        Machines = @(
            'SUCIMSLAAPP01'
        )
        Processes = @(
            'SLAOcrEventLogSync.exe'
        )
    }

    'SLA - PURGE APP' = [ordered]@{
        Machines = @(
            'SUCIMMODWS02'
            'SUCIMWFMS02'
            'SUCIMOCRWS02'
            'SUCIMBDISMCH2'
			'LUCIMOCRWS02'
			'LUCIMBDISMCH2'
			'LU6ASIASIR1'
        )
        Processes = @(
            'Purge App.exe'
        )
    }

    'HELPDESK - GENERALWATCHER' = [ordered]@{
        Machines = @(
            'SUCIMHELPDESK2'
        )
        Processes = @(
            'GeneralWatcher.exe'
        )
    }
    'HELPDESK - ALERTS' = [ordered]@{
        Machines = @(
            'SUCIMSCAN1'
        )
        Processes = @(
            'powershell.exe'
        )
    }
}

$RunStamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$LogFile = Join-Path -Path $LogDirectory -ChildPath "STEP6_$RunStamp.log"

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

            # Validate that no instance of the process remains. TASKKILL returns
            # as soon as the termination is requested, but the process may need
            # a few seconds to actually disappear, so the state is re-checked
            # every 2 seconds for up to 30 seconds before it is reported as a
            # failed termination.
            $VerifyDeadlineUtc = [System.DateTimeOffset]::UtcNow.AddSeconds(30)
            $Remaining = [System.Collections.Generic.List[object]]::new()
            $WaitingLogged = $false

            while ($true) {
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

Write-Log '===== STEP 6 started in PRODUCTION mode ====='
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
    Write-Log '===== STEP 6 finished in PRODUCTION mode ====='
}

if ($FailedCount -gt 0) { exit 1 }
exit 0
