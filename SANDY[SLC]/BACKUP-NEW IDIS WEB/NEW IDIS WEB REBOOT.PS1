# ============================================================================
# NEW IDIS WEB REBOOT
# ----------------------------------------------------------------------------
# Restarts the IDIS web servers in order and asks for confirmation before
# rebooting the final server (which is normally the machine running this
# script).
#
# Requirements:
#   - Windows PowerShell 5.1 in an interactive session (e.g. PowerShell ISE)
#   - PowerShell Remoting (WSMan) enabled on the target servers
#   - An account allowed to restart the target servers
# ============================================================================

# ----------------------------------------------------------------------------
# Configuration
# ----------------------------------------------------------------------------

# Servers that must be restarted first
$servers = @(
    'UPSPCIMWEB02'
    'UPSPCIMWEB03'
)

# Server that must be restarted last
$finalServer = 'UPSPCIMWEB01'

# Seconds the confirmation dialog waits before rebooting automatically.
# Use 0 to wait indefinitely.
$confirmTimeoutSeconds = 5

# ----------------------------------------------------------------------------
# Environment validation
# ----------------------------------------------------------------------------

$currentComputer = $env:COMPUTERNAME

if (-not [Environment]::UserInteractive) {
    throw 'This script requires an interactive session. Do not run it as a service or scheduled task.'
}

if ($servers -contains $currentComputer) {
    throw "Do not run this script on $currentComputer. It belongs to the first restart group, so the session would be terminated before the confirmation step."
}

# ----------------------------------------------------------------------------
# Logging
# ----------------------------------------------------------------------------

$scriptDirectory = $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($scriptDirectory)) { $scriptDirectory = $env:TEMP }

$logFile = Join-Path $scriptDirectory ('NEW-IDIS-WEB-REBOOT_{0}.log' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))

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
        [string]$Title = 'Confirm Final Server Reboot',
        [int]$TimeoutSeconds = 5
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
            $countdownLabel.Text = "No answer in $TimeoutSeconds second(s): the server will be rebooted automatically."
        }

        $yesButton = New-Object System.Windows.Forms.Button
        $yesButton.Text = 'YES - Reboot now'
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

        # Safe defaults: ENTER and ESC both cancel the reboot.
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
                    $countdownLabel.Text = "No answer in $remaining second(s): the server will be rebooted automatically."
                    $lastRemaining = $remaining
                }
            }

            Start-Sleep -Milliseconds 100
        }

        $answer = $form.DialogResult
        $form.Close()
        $form.Dispose()

        if ($answer -eq [System.Windows.Forms.DialogResult]::Yes) {
            Write-Log 'Operator selected YES. Final server reboot approved.'
            return $true
        }

        if ($answer -eq [System.Windows.Forms.DialogResult]::No) {
            Write-Log 'Operator selected NO. Final server reboot canceled.' 'WARNING'
            return $false
        }

        Write-Log "No answer within $TimeoutSeconds second(s) (timeout). Proceeding with the reboot." 'WARNING'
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
        $popupText = "$Message`n`n(No answer in $TimeoutSeconds second(s) = reboot automatically)"
        $popupResult = (New-Object -ComObject WScript.Shell).Popup($popupText, $TimeoutSeconds, $Title, 4 + 48)

        switch ($popupResult) {
            6 {
                Write-Log 'Operator selected YES (native dialog). Final server reboot approved.'
                return $true
            }
            7 {
                Write-Log 'Operator selected NO (native dialog). Final server reboot canceled.' 'WARNING'
                return $false
            }
            default {
                Write-Log "No answer within $TimeoutSeconds second(s) (native dialog timeout). Proceeding with the reboot." 'WARNING'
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
    # policy (continue with the reboot) and leave a clear audit trail.
    # ------------------------------------------------------------------------
    Write-Log 'No user interface available. Proceeding with the reboot according to policy.' 'WARNING'
    return $true
}

# ----------------------------------------------------------------------------
# Main
# ----------------------------------------------------------------------------

$results = @()

Write-Host ''
Write-Host '============================================' -ForegroundColor Cyan
Write-Host ' SERVER RESTART PROCESS' -ForegroundColor Cyan
Write-Host '============================================' -ForegroundColor Cyan
Write-Host ''

Write-Log "Script started. Host: $currentComputer; Final server: $finalServer; Log: $logFile"

if ($currentComputer -ieq $finalServer) {
    Write-Log "This script is running on the final server ($finalServer). The last step will reboot this machine." 'WARNING'
}

# Restart servers from the main list
foreach ($server in $servers) {

    Write-Host "Validating server $server..." -ForegroundColor Cyan

    try {

        # Validate PowerShell Remoting before sending the restart
        Test-WSMan -ComputerName $server -ErrorAction Stop | Out-Null

        Write-Host "PowerShell Remoting is available on $server." -ForegroundColor Green
        Write-Host "Sending restart command to $server..." -ForegroundColor Yellow

        # REAL RESTART
        Restart-Computer `
            -ComputerName $server `
            -Force `
            -Confirm:$false `
            -ErrorAction Stop

        $results += [PSCustomObject]@{
            Server    = $server
            Status    = 'Restart command sent'
            Error     = ''
            Timestamp = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
        }

        Write-Host "Restart command sent successfully to $server." -ForegroundColor Green
        Write-Log "Restart command sent to $server."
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

# Display results before restarting the final server
Write-Host ''
Write-Host '============================================' -ForegroundColor Cyan
Write-Host ' RESTART SUMMARY' -ForegroundColor Cyan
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

if ($failedServers.Count -eq 0) {

    $summaryMessage = @"
All servers in the primary list were processed successfully.

Restart commands were sent to all servers.

Do you want to REBOOT the final server now?

Final server: $finalServer

WARNING:
Selecting YES will immediately restart this server.
"@

    $messageTitle = 'Confirm Final Server Reboot'
}
else {

    $failedServerNames = ($failedServers.Server -join ', ')

    $summaryMessage = @"
WARNING

One or more servers failed during the restart process.

Failed servers:
$failedServerNames

Do you still want to REBOOT the final server?

Final server: $finalServer

Selecting YES will immediately restart this server.
"@

    $messageTitle = 'Warning - Restart Failures'
}

# Ask for confirmation before restarting the final server
$userApproved = Show-RebootConfirmation `
    -Message $summaryMessage `
    -Title $messageTitle `
    -TimeoutSeconds $confirmTimeoutSeconds

# Restart final server only if approved (YES or timeout)
if ($userApproved) {

    Write-Host ''

    try {

        if ($currentComputer -ieq $finalServer) {
            # The final server is the local machine: restart it locally.
            # PowerShell Remoting validation is not required for a local reboot.
            Write-Host "The final server is the local machine. Rebooting $finalServer locally..." -ForegroundColor Yellow
            Write-Log "Sending local restart command to final server $finalServer."
            Restart-Computer -Force -Confirm:$false -ErrorAction Stop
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
        }

        Write-Host ''
        Write-Host "Restart command sent successfully to $finalServer." -ForegroundColor Green
        Write-Log "Restart command sent to final server $finalServer."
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
                "The final server could not be restarted.`n`nServer: $finalServer`n`nError: $errorMessage",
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
    Write-Host 'Final server restart was canceled by the user.' -ForegroundColor Yellow
    Write-Log 'Final server restart was canceled by the user.' 'WARNING'
}

Write-Host ''
Write-Host 'Script completed.' -ForegroundColor Cyan
Write-Log 'Script completed.'
