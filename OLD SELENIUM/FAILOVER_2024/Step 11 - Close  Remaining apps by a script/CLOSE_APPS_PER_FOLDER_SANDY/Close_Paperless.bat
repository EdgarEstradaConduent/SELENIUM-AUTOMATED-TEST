@ECHO ON

echo Initiate Closing of PPLS apps Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Close_PPLS_Apps.txt
Ping 127.0.0.1 -n 3 > nul
Goto X

:X

Echo SU6PAPWS1 Start: %Date% ^ %time% 
taskkill /s SU6PAPWS1 /f /im UDCFix.exe
taskkill /s SU6PAPWS1 /f /im VirtualDocsDatafeed.exe
taskkill /s SU6PAPWS1 /f /im PaperlessDataFeedCopy.exe 
taskkill /s SU6PAPWS1 /f /im PPLSDataFeed.exe
taskkill /s SU6PAPWS1 /f /im FileFeedPreprocessor.exe 
taskkill /s SU6PAPWS1 /f /im PaperlessDataFeedCopy.exe 
taskkill /s SU6PAPWS1 /f /im IDISZipSender.exe 
Echo SU6PAPWS1 End: %Date% ^ %time%

Echo SU6PAPWS2 Start: %Date% ^ %time% 
taskkill /s SU6PAPWS2 /f /im PPLSAnnotate.exe
taskkill /s SU6PAPWS2 /f /im IDISZipSender.exe 
Echo SU6PAPWS2 End: %Date% ^ %time%

Echo SU6PAPWS3 Start: %Date% ^ %time% 
taskkill /s SU6PAPWS3 /f /im PPLSAnnotate.exe
taskkill /s SU6PAPWS3 /f /im IDISZipSender.exe
Echo SU6PAPWS3 End: %Date% ^ %time%

Echo SU6PAPWS4 Start: %Date% ^ %time% 
taskkill /s SU6PAPWS4 /f /im SignatureSrvr.exe
taskkill /s SU6PAPWS4 /f /im SigHead_Extract.exe 
taskkill /s SU6PAPWS4 /f /im IDISZipSender.exe
taskkill /s SU6PAPWS4 /f /im SigHead_Extract.exe 
Echo SU6PAPWS4 End: %Date% ^ %time%


Echo SU6PAPWS5 Start: %Date% ^ %time% 
taskkill /s SU6PAPWS5 /f /im IDISZipSender.exe
Echo SU6PAPWS5 End: %Date% ^ %time%


sc \\SU6papws1 stop pdf2Tiffservice


Echo SUCIMPAPFTP1 Start: %Date% ^ %time% 
taskkill /s SUCIMPAPFTP1 /f /im BssCtrl.exe
taskkill /s SUCIMPAPFTP1 /f /im BvSshServer.exe
Echo SUCIMPAPFTP1 End: %Date% ^ %time%

Echo SUCIMPAPFTP2 Start: %Date% ^ %time% 
taskkill /s SUCIMPAPFTP2 /f /im BssCtrl.exe
taskkill /s SUCIMPAPFTP2 /f /im BvSshServer.exe
Echo SUCIMPAPFTP2 End: %Date% ^ %time%


Echo SUCIMPAPFTP3 Start: %Date% ^ %time% 
taskkill /s SUCIMPAPFTP3 /f /im BssCtrl.exe
taskkill /s SUCIMPAPFTP3 /f /im BvSshServer.exe
Echo SUCIMPAPFTP3 End: %Date% ^ %time%

Echo SUCIMPAPFTP4 Start: %Date% ^ %time% 
taskkill /s SUCIMPAPFTP4 /f /im BssCtrl.exe
taskkill /s SUCIMPAPFTP4 /f /im BvSshServer.exe 
Echo SUCIMPAPFTP4 End: %Date% ^ %time%

Echo SUCIMPAPFTP1 Start: %Date% ^ %time% 
taskkill /s SUCIMPAPFTP1 /f /im BssCtrl.exe 
taskkill /s SUCIMPAPFTP2 /f /im BssCtrl.exe
taskkill /s SUCIMPAPFTP3 /f /im BssCtrl.exe
taskkill /s SUCIMPAPFTP4 /f /im BssCtrl.exe

Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed  Closing of PPLS apps Date/Time:  %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Close_PPLS_Apps.txt

Pause

exit

