@ECHO ON
echo Initiate Closing of  EW IDIS Critical apps Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILBACK\FAILBACKLogs\FAILBACK_EW_StopIDIS_Critical.txt
Ping 127.0.0.1 -n 3 > nul
Goto X

:X

Echo LU6IDISWS1 Start: %Date% ^ %time%
taskkill /s LU6IDISWS1 /f /im DiskSpace.exe /T
Echo DiskSpace
Echo LU6IDISWS1 End: %Date% ^ %time%

Echo LU6IDISWS1 Start: %Date% ^ %time%
taskkill /s LU6IDISWS1 /f /im DISSync.exe /T
Echo DISSync
Echo LU6IDISWS1 End: %Date% ^ %time%

Echo LU6IDISWS1 Start: %Date% ^ %time%
taskkill /s LU6IDISWS1 /f /im IDIS2Confirm.exe /T 
Echo IDIS2Confirm
Echo LU6IDISWS1 End: %Date% ^ %time%

Echo LU6IDISWS1 Start: %Date% ^ %time%
taskkill /s LU6IDISWS1 /f /im IDIS2Receive.exe /T
Echo IDIS2Receive
Echo LU6IDISWS1 End: %Date% ^ %time%

Echo LU6IDISWS1 Start: %Date% ^ %time%
taskkill /s LU6IDISWS1 /f /im IDISsslReceive.exe /T
Echo IDISsslReceive
Echo LU6IDISWS1 End: %Date% ^ %time%

Echo LU6IDISWS2 Start: %Date% ^ %time%
taskkill /s LU6IDISWS2 /f /im IDIS2Receive.exe /T
Echo IDIS2Receive
Echo LU6IDISWS2 End: %Date% ^ %time%

Echo LU6IDISWS2 Start: %Date% ^ %time%
taskkill /s LU6IDISWS2 /f /im IDIS2Confirm.exe /T
Echo IDIS2Confirm
Echo LU6IDISWS2 End: %Date% ^ %time%

Echo LU6IDISWS2 Start: %Date% ^ %time%
taskkill /s LU6IDISWS2 /f /im IDISsslReceive.exe /T
Echo IDISsslReceive
Echo LU6IDISWS2 End: %Date% ^ %time%

Echo LU6IDISWS3 Start: %Date% ^ %time%
taskkill /s LU6IDISWS3 /f /im MonitorJBig2.exe /T
Echo MonitorJBig2
Echo LU6IDISWS3 End: %Date% ^ %time%

Echo LU6IDISWS3 Start: %Date% ^ %time%
taskkill /s LU6IDISWS3 /f /im PopulateExportPushQueue.exe /T
Echo PopulateExportPushQueue
Echo LU6IDISWS3 End: %Date% ^ %time%

Echo LU6IDISWS3 Start: %Date% ^ %time%
taskkill /s LU6IDISWS3 /f /im ExportSitePush.exe /T
Echo ExportSitePush
Echo LU6IDISWS3 End: %Date% ^ %time%

Echo LU6IDISWS3 Start: %Date% ^ %time%
taskkill /s LU6IDISWS3 /f /im UPSSirStore.exe /T
Echo UPSSirStore
Echo LU6IDISWS3 End: %Date% ^ %time%

Echo LU6IDISWS3 Start: %Date% ^ %time%
taskkill /s LU6IDISWS3 /f /im IDISInsDoc.exe /T
Echo IDISInsDoc
Echo LU6IDISWS3 End: %Date% ^ %time%

Echo LU6IDISWS4 Start: %Date% ^ %time%
taskkill /s LU6IDISWS4 /f /im MonitorJBig2.exe /T
Echo MonitorJBig2
Echo LU6IDISWS4 End: %Date% ^ %time%

Echo LU6IDISWS4 Start: %Date% ^ %time%
taskkill /s LU6IDISWS4 /f /im UPSSirStore.exe /T
Echo UPSSirStore
Echo LU6IDISWS4 End: %Date% ^ %time%

Echo LU6IDISWS4 Start: %Date% ^ %time%
taskkill /s LU6IDISWS4 /f /im IDISInsDoc.exe /T
Echo IDISInsDoc
Echo LU6IDISWS4 End: %Date% ^ %time%

Echo LU6IDISWS5 Start: %Date% ^ %time%
taskkill /s LU6IDISWS5 /f /im IdxKeyMatching.exe /T
Echo IdxKeyMatching
Echo LU6IDISWS5 End: %Date% ^ %time%

Echo LU6IDISWS6 Start: %Date% ^ %time%
taskkill /s LU6IDISWS6 /f /im OpSysSync.exe /T
Echo OpSysSync
Echo LU6IDISWS6 End: %Date% ^ %time%

Echo LU6IDISWS6 Start: %Date% ^ %time%
taskkill /s LU6IDISWS6 /f /im OPsysTableLoad.exe /T
Echo OPsysTableLoad
Echo LU6IDISWS6 End: %Date% ^ %time%


Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed  Closing of  EW IDIS Critical apps Date/Time:  %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILBACK\FAILBACKLogs\FAILBACK_EW_StopIDIS_Critical.txt


Exit