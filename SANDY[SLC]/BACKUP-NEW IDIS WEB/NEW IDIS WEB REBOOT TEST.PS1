#Requires -Version 5.1

# ============================================================================
# NEW IDIS WEB REBOOT - TEST
# ----------------------------------------------------------------------------
# Same flow as NEW IDIS WEB REBOOT, but with a simulation switch that runs
# Restart-Computer with -WhatIf so no server is actually restarted.
#
# Requirements:
#   - Windows PowerShell 5.1 in an interactive session (e.g. PowerShell ISE)
#   - PowerShell Remoting (WSMan) enabled on the target servers
#   - An account allowed to restart the target servers (real mode only)
# ============================================================================

# ----------------------------------------------------------------------------
# Configuration
# ----------------------------------------------------------------------------

# Simulation mode:
# $true  = No servers will be restarted (Restart-Computer -WhatIf)
# $false = Real server restart
$simulationMode = $true

# Servers that must be processed first
$servers = @(
    'UPSPCIMWEB02'
    'UPSPCIMWEB03'
)

# Server that must be restarted last
$finalServer = 'UPSPCIMWEB01'

# Seconds the confirmation dialog waits before continuing automatically.
# Use 0 to wait indefinitely.
$confirmTimeoutSeconds = 5

# ----------------------------------------------------------------------------
# Environment validation
# ----------------------------------------------------------------------------

$currentComputer = $env:COMPUTERNAME

if (-not [Environment]::UserInteractive) {
    throw 'This script requires an interactive session. Do not run it as a service or scheduled task.'
}

# Only block the first restart group in real mode: in simulation mode there is
# no risk of restarting this machine, so running from these servers is fine.
if (-not $simulationMode -and ($servers -contains $currentComputer)) {
    throw "Do not run this script on $currentComputer in real mode. It belongs to the first restart group, so the session would be terminated before the confirmation step."
}

# ----------------------------------------------------------------------------
# Logging
# ----------------------------------------------------------------------------

$scriptDirectory = $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($scriptDirectory)) { $scriptDirectory = $env:TEMP }

$logFile = Join-Path $scriptDirectory ('NEW-IDIS-WEB-REBOOT-TEST_{0}.log' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))

function Write-Log {
    param(
        [Parameter(Mandatory = $true)][string]$Message,
        [ValidateSet('INFO', 'WARNING', 'ERROR')][string]$Level = 'INFO'
    )

    $entry = '{0} [{1}] {2}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Level, $Message

    switch ($Level) {
        'ERROR'   { Write-Host $entry -ForegroundColor Red }
        'WARNING' { Write-Host $entry -ForegroundColor Yellow }
        default   { Write-Host $entry }
    }

    try {
        Add-Content -LiteralPath $logFile -Value $entry -Encoding UTF8 -ErrorAction Stop
    }
    catch {
        Write-Warning "Could not write to the log file '$logFile': $($_.Exception.Message)"
    }
}

# ----------------------------------------------------------------------------
# Confirmation dialog
# ----------------------------------------------------------------------------
# Uses a dedicated, always-on-top WinForms window instead of MessageBox.
# A plain MessageBox can be rendered behind the PowerShell ISE window, which
# makes it look like the confirmation never appeared while the script keeps
# waiting for an answer that the operator cannot give.
# ----------------------------------------------------------------------------

function Show-RebootConfirmation {
    param(
        [Parameter(Mandatory = $true)][string]$Message,
        [string]$Title = 'Confirm Final Server Restart',
        [int]$TimeoutSeconds = 5,
        [string]$TimeoutActionText = 'the server will be rebooted automatically'
    )

    Write-Host ''
    Write-Host '*** WAITING FOR CONFIRMATION: a confirmation window has been opened. ***' -ForegroundColor Magenta
    Write-Host '*** If you do not see it, press ALT+TAB or check the taskbar.           ***' -ForegroundColor Magenta
    Write-Host ''

    Write-Log "Confirmation dialog displayed. Timeout: $TimeoutSeconds second(s)."

    # ------------------------------------------------------------------------
    # Preferred option: dedicated WinForms window, always on top.
    # ------------------------------------------------------------------------
    try {
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
        Add-Type -AssemblyName System.Drawing -ErrorAction Stop

        $form = New-Object System.Windows.Forms.Form
        $form.Text = $Title
        $form.TopMost = $true
        $form.ShowInTaskbar = $true
        $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
        $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
        $form.MaximizeBox = $false
        $form.MinimizeBox = $false
        # No close button: the only valid answers are YES or NO.
        $form.ControlBox = $false
        $form.ClientSize = New-Object System.Drawing.Size(580, 320)
        $form.Font = New-Object System.Drawing.Font('Segoe UI', 10)

        $messageLabel = New-Object System.Windows.Forms.Label
        $messageLabel.AutoSize = $false
        $messageLabel.Location = New-Object System.Drawing.Point(20, 20)
        $messageLabel.Size = New-Object System.Drawing.Size(540, 195)
        $messageLabel.Text = $Message

        $countdownLabel = New-Object System.Windows.Forms.Label
        $countdownLabel.AutoSize = $false
        $countdownLabel.Location = New-Object System.Drawing.Point(20, 222)
        $countdownLabel.Size = New-Object System.Drawing.Size(540, 25)
        $countdownLabel.ForeColor = [System.Drawing.Color]::DarkRed
        $countdownLabel.Font = New-Object System.Drawing.Font('Segoe UI', 10, [System.Drawing.FontStyle]::Bold)
        if ($TimeoutSeconds -gt 0) {
            $countdownLabel.Text = "No answer in $TimeoutSeconds second(s): $TimeoutActionText."
        }

        $yesButton = New-Object System.Windows.Forms.Button
        $yesButton.Text = 'YES - Continue'
        $yesButton.Location = New-Object System.Drawing.Point(20, 260)
        $yesButton.Size = New-Object System.Drawing.Size(260, 40)
        $yesButton.DialogResult = [System.Windows.Forms.DialogResult]::Yes

        $noButton = New-Object System.Windows.Forms.Button
        $noButton.Text = 'NO - Cancel'
        $noButton.Location = New-Object System.Drawing.Point(300, 260)
        $noButton.Size = New-Object System.Drawing.Size(260, 40)
        $noButton.DialogResult = [System.Windows.Forms.DialogResult]::No

        $form.Controls.Add($messageLabel)
        $form.Controls.Add($countdownLabel)
        $form.Controls.Add($yesButton)
        $form.Controls.Add($noButton)

        # Safe defaults: ENTER and ESC both cancel.
        $form.AcceptButton = $noButton
        $form.CancelButton = $noButton

        $form.Show()
        $form.Activate()
        $form.BringToFront()

        $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
        $lastRemaining = -1

        while ($form.Visible -and $form.DialogResult -eq [System.Windows.Forms.DialogResult]::None) {
            [System.Windows.Forms.Application]::DoEvents()

            if ($TimeoutSeconds -gt 0) {
                $remaining = $TimeoutSeconds - [int][math]::Floor($stopwatch.Elapsed.TotalSeconds)
                if ($remaining -le 0) { break }

                if ($remaining -ne $lastRemaining) {
                    $countdownLabel.Text = "No answer in $remaining second(s): $TimeoutActionText."
                    $lastRemaining = $remaining
                }
            }

            Start-Sleep -Milliseconds 100
        }

        $answer = $form.DialogResult
        $form.Close()
        $form.Dispose()

        if ($answer -eq [System.Windows.Forms.DialogResult]::Yes) {
            Write-Log 'Operator selected YES. Continuing with the final server.'
            return $true
        }

        if ($answer -eq [System.Windows.Forms.DialogResult]::No) {
            Write-Log 'Operator selected NO. Final server step canceled.' 'WARNING'
            return $false
        }

        Write-Log "No answer within $TimeoutSeconds second(s) (timeout). Continuing automatically." 'WARNING'
        return $true
    }
    catch {
        Write-Warning "The confirmation window could not be displayed: $($_.Exception.Message)"
        Write-Log "Confirmation window failed: $($_.Exception.Message)" 'ERROR'
    }

    # ------------------------------------------------------------------------
    # Fallback 1: native Windows dialog with a built-in timeout.
    # Returns 6 = Yes, 7 = No, -1 = timeout.
    # ------------------------------------------------------------------------
    try {
        $popupText = "$Message`n`n(No answer in $TimeoutSeconds second(s) = $TimeoutActionText)"
        $popupResult = (New-Object -ComObject WScript.Shell).Popup($popupText, $TimeoutSeconds, $Title, 4 + 48)

        switch ($popupResult) {
            6 {
                Write-Log 'Operator selected YES (native dialog). Continuing with the final server.'
                return $true
            }
            7 {
                Write-Log 'Operator selected NO (native dialog). Final server step canceled.' 'WARNING'
                return $false
            }
            default {
                Write-Log "No answer within $TimeoutSeconds second(s) (native dialog timeout). Continuing automatically." 'WARNING'
                return $true
            }
        }
    }
    catch {
        Write-Warning "The native confirmation dialog could not be displayed: $($_.Exception.Message)"
        Write-Log "Native confirmation dialog failed: $($_.Exception.Message)" 'ERROR'
    }

    # ------------------------------------------------------------------------
    # Fallback 2: no user interface available at all. Apply the configured
    # policy (continue) and leave a clear audit trail.
    # ------------------------------------------------------------------------
    Write-Log 'No user interface available. Continuing according to policy.' 'WARNING'
    return $true
}

# ----------------------------------------------------------------------------
# Main
# ----------------------------------------------------------------------------

$results = @()

Write-Host ''
Write-Host '============================================' -ForegroundColor Cyan
Write-Host ' SERVER RESTART PROCESS' -ForegroundColor Cyan
Write-Host " Simulation mode: $simulationMode" -ForegroundColor Yellow
Write-Host '============================================' -ForegroundColor Cyan
Write-Host ''

if ($simulationMode) {
    Write-Host 'SIMULATION MODE: Restart-Computer will run with -WhatIf. No server will be restarted.' -ForegroundColor Yellow
    Write-Host ''
}

Write-Log "Script started. Host: $currentComputer; Final server: $finalServer; SimulationMode: $simulationMode; Log: $logFile"

if ($currentComputer -ieq $finalServer) {
    if ($simulationMode) {
        Write-Log "This script is running on the final server ($finalServer). Simulation mode is enabled, so this machine will NOT be restarted."
    }
    else {
        Write-Log "This script is running on the final server ($finalServer). The last step will reboot this machine." 'WARNING'
    }
}

# Process servers from the main list
foreach ($server in $servers) {

    Write-Host "Validating server $server..." -ForegroundColor Cyan

    try {

        # Verify that the server is reachable through PowerShell Remoting
        Test-WSMan -ComputerName $server -ErrorAction Stop | Out-Null

        Write-Host "PowerShell Remoting is available on $server." -ForegroundColor Green

        if ($simulationMode) {
            # SIMULATION: no restart is performed
            Restart-Computer `
                -ComputerName $server `
                -Force `
                -WhatIf `
                -Confirm:$false `
                -ErrorAction Stop

            $status = 'Simulation successful'
        }
        else {
            # REAL RESTART
            Restart-Computer `
                -ComputerName $server `
                -Force `
                -Confirm:$false `
                -ErrorAction Stop

            $status = 'Restart command sent'
        }

        $results += [PSCustomObject]@{
            Server    = $server
            Status    = $status
            Error     = ''
            Timestamp = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
        }

        Write-Host "$status for $server." -ForegroundColor Green
        Write-Log "$status for $server."
    }
    catch {

        $errorMessage = $_.Exception.Message

        $results += [PSCustomObject]@{
            Server    = $server
            Status    = 'Failed'
            Error     = $errorMessage
            Timestamp = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
        }

        Write-Host "ERROR processing ${server}: $errorMessage" -ForegroundColor Red
        Write-Log "ERROR processing ${server}: $errorMessage" 'ERROR'
    }

    Write-Host ''
}

# Display the complete result before processing the final server
Write-Host ''
Write-Host '============================================' -ForegroundColor Cyan
Write-Host ' VALIDATION SUMMARY' -ForegroundColor Cyan
Write-Host '============================================' -ForegroundColor Cyan
Write-Host ''

$results | Format-Table -AutoSize

foreach ($result in $results) {
    Write-Log ("Summary: {0} - {1} {2}" -f $result.Server, $result.Status, $result.Error)
}

# Check whether any server failed
$failedServers = @(
    $results | Where-Object { $_.Status -eq 'Failed' }
)

if ($simulationMode) {
    $actionNote = 'NOTE: simulation mode is enabled, so selecting YES only runs Restart-Computer -WhatIf. No server will be restarted.'
    $timeoutActionText = 'the simulation will continue automatically'
}
else {
    $actionNote = 'WARNING: selecting YES will immediately restart this server.'
    $timeoutActionText = 'the server will be rebooted automatically'
}

if ($failedServers.Count -eq 0) {

    $summaryMessage = @"
All servers in the primary list were processed successfully.

Do you want to continue with the final server?

Final server: $finalServer
Simulation mode: $simulationMode

$actionNote
"@

    $messageTitle = 'Confirm Final Server Restart'
}
else {

    $failedServerNames = ($failedServers.Server -join ', ')

    $summaryMessage = @"
One or more servers failed validation.

Failed servers: $failedServerNames

Do you still want to continue with the final server?

Final server: $finalServer
Simulation mode: $simulationMode

$actionNote
"@

    $messageTitle = 'Warning - Validation Failures'
}

# Ask for confirmation before processing the final server
$userApproved = Show-RebootConfirmation `
    -Message $summaryMessage `
    -Title $messageTitle `
    -TimeoutSeconds $confirmTimeoutSeconds `
    -TimeoutActionText $timeoutActionText

if ($userApproved) {

    Write-Host ''

    try {

        if ($simulationMode) {

            # SIMULATION: validate the final server but never restart it.
            # When the final server is the local machine, PowerShell Remoting
            # validation is skipped, exactly as in real mode.
            if ($currentComputer -ine $finalServer) {
                Write-Host "Validating final server $finalServer..." -ForegroundColor Cyan

                Test-WSMan -ComputerName $finalServer -ErrorAction Stop | Out-Null

                Write-Host "PowerShell Remoting is available on $finalServer." -ForegroundColor Green
                Write-Host ''
            }

            Write-Host "SIMULATION: Testing final restart for $finalServer..." -ForegroundColor Yellow
    
            Restart-Computer `
                -ComputerName $finalServer `
                -Force `
                -WhatIf `
                -Confirm:$false `
                -ErrorAction Stop

            Write-Host "SIMULATION: Final restart tested for $finalServer. No server was restarted." -ForegroundColor Yellow
            Write-Log "SIMULATION: final restart tested for $finalServer. No server was restarted."
        }
        elseif ($currentComputer -ieq $finalServer) {

            # The final server is the local machine: restart it locally.
            # PowerShell Remoting validation is not required for a local reboot.
            Write-Host "The final server is the local machine. Rebooting $finalServer locally..." -ForegroundColor Yellow
            Write-Log "Sending local restart command to final server $finalServer."
            Restart-Computer -Force -Confirm:$false -ErrorAction Stop

            Write-Host ''
            Write-Host "Restart command sent successfully to $finalServer." -ForegroundColor Green
            Write-Log "Restart command sent to final server $finalServer."
        }
        else {

            Write-Host "Validating final server $finalServer..." -ForegroundColor Cyan

            Test-WSMan `
                -ComputerName $finalServer `
                -ErrorAction Stop | Out-Null

            Write-Host "PowerShell Remoting is available on $finalServer." -ForegroundColor Green

            Write-Host ''
            Write-Host "Sending restart command to $finalServer..." -ForegroundColor Yellow
            Write-Log "Sending restart command to final server $finalServer."

            # REAL RESTART (remote)
            Restart-Computer `
                -ComputerName $finalServer `
                -Force `
                -Confirm:$false `
                -ErrorAction Stop

            Write-Host ''
            Write-Host "Restart command sent successfully to $finalServer." -ForegroundColor Green
            Write-Log "Restart command sent to final server $finalServer."
        }
    }
    catch {

        $errorMessage = $_.Exception.Message

        Write-Host ''
        Write-Host "ERROR processing final server ${finalServer}: $errorMessage" -ForegroundColor Red
        Write-Log "ERROR processing final server ${finalServer}: $errorMessage" 'ERROR'

        # Native dialog with a built-in timeout, so it cannot hang the session
        # if it happens to be rendered behind another window.
        try {
            $null = (New-Object -ComObject WScript.Shell).Popup(
                "The final server could not be processed.`n`nServer: $finalServer`n`nError: $errorMessage",
                60,
                'Final Server Error',
                16
            )
        }
        catch {
            Write-Warning "The error dialog could not be displayed: $($_.Exception.Message)"
        }
    }
}
else {

    Write-Host ''
    Write-Host 'Final server step was canceled by the user.' -ForegroundColor Yellow
    Write-Log 'Final server step was canceled by the user.' 'WARNING'
}

Write-Host ''
Write-Host "Script completed. Simulation mode: $simulationMode" -ForegroundColor Cyan
Write-Log "Script completed. SimulationMode: $simulationMode"
