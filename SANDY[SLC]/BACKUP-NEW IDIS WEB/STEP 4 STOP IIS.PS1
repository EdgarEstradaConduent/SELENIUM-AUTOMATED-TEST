# List of servers
$servers = @(
    "UPSPCIMWEB01",
    "UPSPCIMWEB02",
    "UPSPCIMWEB03"
)

# Run IISRESET /STOP on each server
foreach ($server in $servers) {

    Write-Host "Stopping IIS on $server..." -ForegroundColor Cyan

    try {
        Invoke-Command -ComputerName $server -ScriptBlock {
            iisreset /stop
        } -ErrorAction Stop

        Write-Host "IIS stopped successfully on $server" -ForegroundColor Green
    }
    catch {
        Write-Host "ERROR stopping IIS on $server : $($_.Exception.Message)" -ForegroundColor Red
    }
}