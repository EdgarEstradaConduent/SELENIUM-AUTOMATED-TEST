@echo on


echo Initiate Closing of SIR Apps Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILBACK\FAILBACKLogs\FAILBACK_Sandy_Close_SIR_Apps.txt
Ping 127.0.0.1 -n 3 > nul
Goto X

:X
Echo SU6ASIASIR1 Start: %Date% ^ %time%
taskkill /s SU6ASIASIR1 /f /im IDIS2Confirm.exe
Echo SU6ASIASIR1 Start: %Date% ^ %time%
taskkill /s SU6ASIASIR1 /f /im AsiaReceiveSSL.exe

Echo SU6ASIASIR1 Start: %Date% ^ %time%
taskkill /s SU6SIRWS1 /f /im AsiaPull.exe
Echo SU6SIRWS1 Start: %Date% ^ %time%
taskkill /s SU6SIRWS1 /f /im ISIR_AsiaSIR_Copy.exe
Echo SU6SIRWS1 Start: %Date% ^ %time%
taskkill /s SU6SIRWS1 /f /im ISIRPull.exe
Echo SU6SIRWS1 Start: %Date% ^ %time%
taskkill /s SU6SIRWS1 /f /im SirSync.exe

Echo SU6SIRWS2 Start: %Date% ^ %time%
taskkill /s SU6SIRWS2 /f /im EuroSIRCopy.exe
Echo SU6SIRWS2 Start: %Date% ^ %time%
taskkill /s SU6SIRWS2 /f /im SIRCopy.exe

Echo SU6SIRWS3 Start: %Date% ^ %time%
taskkill /s SU6SIRWS3 /f /im SIRPush.exe
Echo SU6SIRWS3 Start: %Date% ^ %time%
taskkill /s SU6SIRWS3 /f /im SIRPush.exe
Echo SU6SIRWS3 Start: %Date% ^ %time%
taskkill /s SU6SIRWS3 /f /im SIRPush.exe
Echo SU6SIRWS3 Start: %Date% ^ %time%
taskkill /s SU6SIRWS3 /f /im SIRPush.exe
Echo SU6SIRWS3 Start: %Date% ^ %time%
taskkill /s SU6SIRWS3 /f /im SIRPush.exe
Echo SU6SIRWS3 Start: %Date% ^ %time%
taskkill /s SU6SIRWS3 /f /im SIRPush.exe

Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed  Closing of SIR apps Date/Time:  %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILBACK\FAILBACKLogs\FAILBACK_Sandy_Close_SIR_Apps.txt

Pause

Exit
