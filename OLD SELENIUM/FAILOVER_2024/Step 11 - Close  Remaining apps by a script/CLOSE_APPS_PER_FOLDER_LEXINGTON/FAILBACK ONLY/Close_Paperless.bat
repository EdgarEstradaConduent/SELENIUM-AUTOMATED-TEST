@ECHO ON


echo Initiate Closing of  EW PPLS apps Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILBACK\FAILBACKLogs\FAILBACK_EW_ClosePPLS_Apps.txt
Ping 127.0.0.1 -n 3 > nul
Echo LU6PAPWS1 Start: %Date% ^ %time%
taskkill /s LU6PAPWS1 /f /im UDCFix.exe /T
taskkill /s LU6PAPWS1 /f /im VirtualDocsDatafeed.exe /T
taskkill /s LU6PAPWS1 /f /im FileFeedPreprocessor.exe /T
taskkill /s LU6PAPWS1 /f /im PPLSDataFeed.exe /T


Echo LU6PAPWS2 Start: %Date% ^ %time%
taskkill /s LU6PAPWS2 /f /im PPLSAnnotate.exe /T
taskkill /s LU6PAPWS2 /f /im IDISZipSender.exe /T


Echo LU6PAPWS3 Start: %Date% ^ %time%
taskkill /s LU6PAPWS3 /f /im PPLSAnnotate.exe /T
taskkill /s LU6PAPWS3 /f /im IDISZipSender.exe /T


Echo LU6PAPWS4 Start: %Date% ^ %time%
taskkill /s LU6PAPWS4 /f /im SignatureSrvr.exe /T
taskkill /s LU6PAPWS4 /f /im SigHead_Extract.exe /T
taskkill /s LU6PAPWS3 /f /im IDISZipSender.exe /T



Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed  Closing of  EW PPLS apps Date/Time:  %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILBACK\FAILBACKLogs\FAILBACK_EW_ClosePPLS_Apps.txt


exit