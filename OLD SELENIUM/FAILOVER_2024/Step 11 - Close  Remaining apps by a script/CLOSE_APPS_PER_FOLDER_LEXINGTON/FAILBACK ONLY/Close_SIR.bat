@echo on

echo Initiate Closing of  EW SIR apps Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILBACK\FAILBACKLogs\FAILBACK_EW_CloseSIR_Apps.txt
Ping 127.0.0.1 -n 3 > nul

Echo LU6ASIASIR1 Start: %Date% ^ %time%
taskkill /s LU6ASIASIR1 /f /im IDIS2Confirm.exe
taskkill /s LU6ASIASIR1 /f /im AsiaReceiveSSL.exe

Echo LU6SIRWS1 Start: %Date% ^ %time%
taskkill /s LU6SIRWS1 /f /im AsiaPull.exe
taskkill /s LU6SIRWS1 /f /im ISIR_AsiaSIR_Copy.exe
taskkill /s LU6SIRWS1 /f /im ISIRPull.exe
taskkill /s LU6SIRWS1 /f /im SirSync.exe


Echo LU6SIRWS2 Start: %Date% ^ %time%
taskkill /s LU6SIRWS2 /f /im EuroSIRCopy.exe
taskkill /s LU6SIRWS2 /f /im SIRCopy.exe

Echo LU6SIRWS3 Start: %Date% ^ %time%
taskkill /s LU6SIRWS3 /f /im SIRPush.exe /T
taskkill /s LU6SIRWS3 /f /im SIRPush.exe /T

Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed  Closing of  EW SIR apps Date/Time:  %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILBACK\FAILBACKLogs\FAILBACK_EW_CloseSIR_Apps.txt

exit