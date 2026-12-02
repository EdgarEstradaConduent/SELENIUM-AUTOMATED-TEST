@ECHO ON

echo Initiate Closing of ICA apps Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILBACK\FAILBACKLogs\FAILBACK_Sandy_Close_ICA_Apps.txt
Ping 127.0.0.1 -n 3 > nul
Goto X

:X

Echo SU6BOCPROD1 close: %Date% ^ %time%
taskkill /s SU6BOCPROD1/f /im BOC_DataFeed.exe /T
Ping 127.0.0.1 -n 1 > nul
taskkill /s SU6BOCPROD1/f /im BOC_DataFeed_For_CIS.exe /T
Ping 127.0.0.1 -n 1 > nul
taskkill /s SU6BOCPROD1/f /im ICADataFeed.exe /T
Ping 127.0.0.1 -n 1 > nul
taskkill /s SU6BOCPROD1/f /im DataFeedFormatter.exe /T
Ping 127.0.0.1 -n 1 > nul
taskkill /s SU6BOCPROD1/f /im SFTPWatchPush.exe /T 
Ping 127.0.0.1 -n 1 > nul

Echo SU6BOCPROD2 close: %Date% ^ %time%
taskkill /s SU6BOCPROD2 /f /im ICADataFeedWatcher.exe /T
Ping 127.0.0.1 -n 1 > nul
taskkill /s SU6BOCPROD2 /f /im SFTPWatchPush.exe /T 
Ping 127.0.0.1 -n 1 > nul
taskkill /s SU6BOCPROD2 /f /im CISDataFeedWatcher.exe /T
Ping 127.0.0.1 -n 1 > nul

Echo SU6BOCPROD1 and 2 service close: %Date% ^ %time%

sc \\su6bocprod1 stop VVLauncher
sc \\su6bocprod2 stop VVLauncher

Ping 127.0.0.1 -n 1 > nul
sc \\su6bocprod1 stop BOCFTZDatafeed
Ping 127.0.0.1 -n 1 > nul
sc \\su6bocprod2 stop BOCFTZDatafeed

Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed  Closing of ICA apps Date/Time:  %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILBACK\FAILBACKLogs\FAILBACK_Sandy_Close_ICA_Apps.txt

Pause

Exit