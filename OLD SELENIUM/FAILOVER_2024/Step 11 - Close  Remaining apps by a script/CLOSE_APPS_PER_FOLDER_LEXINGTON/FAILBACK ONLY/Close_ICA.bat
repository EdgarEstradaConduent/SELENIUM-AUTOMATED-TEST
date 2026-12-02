@ECHO ON
echo Initiate Closing of  EW ICA apps Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILBACK\FAILBACKLogs\FAILBACK_EW_StopICA_Apps.txt
Ping 127.0.0.1 -n 3 > nul


taskkill /s LU6BOCPROD1/f /im BOC_DataFeed.exe /T
taskkill /s LU6BOCPROD1/f /im BOC_DataFeed_For_CIS.exe /T
taskkill /s LU6BOCPROD1/f /im ICADataFeed.exe /T
taskkill /s LU6BOCPROD1/f /im DataFeedFormatter.exe /T
taskkill /s LU6BOCPROD1/f /im SFTPWatchPush.exe /T
taskkill /s LU6BOCPROD2 /f /im ICADataFeedWatcher.exe /T
taskkill /s LU6BOCPROD2/f /im SFTPWatchPush.exe /T
taskkill /s LU6BOCPROD2 /f /im CISDataFeedWatcher.exe /T

Ping 127.0.0.1 -n 2 > nul
sc \\Lu6bocprod1 stop VVLauncher
Ping 127.0.0.1 -n 2 > nul
sc \\Lu6bocprod1 stop BOCFTZDatafeed
Ping 127.0.0.1 -n 2 > nul
sc \\Lu6bocprod2 stop BOCFTZDatafeed
Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed  Closing of  EW ICA apps Date/Time:  %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILBACK\FAILBACKLogs\FAILBACK_EW_StopICA_Apps.txt


Exit