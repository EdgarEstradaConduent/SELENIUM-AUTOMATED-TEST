@ECHO ON

echo Initiate Closing of  EW BDIS apps Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILOVER\FAILOVERLogs\FAILOVER_EW_StopBDIS_Apps.txt
Ping 127.0.0.1 -n 3 > nul


Echo LUCIMBDISRCV1 Start: %Date% ^ %time%
taskkill /s LUCIMBDISRCV1 /f /im DIS2Sync.exe
taskkill /s LUCIMBDISRCV1 /f /im Bdisrcvr.exe
taskkill /s LUCIMBDISRCV1 /f /im Confirm.exe
::taskkill /s LUCIMBDISRCV1 /f /im DiskSpace.exe
taskkill /s LUCIMBDISRCV1 /f /im DISValidateLogin.exe
taskkill /s LUCIMBDISRCV1 /f /im RecvlmgFileProj.exe
taskkill /s LUCIMBDISRCV1 /f /im BDISsslValidateLogin.exe
taskkill /s LUCIMBDISRCV1 /f /im BDISsslRcvr.exe
taskkill /s LUCIMBDISRCV1 /f /im BDISsslConfirm.exe

Ping 127.0.0.1 -n 1 > nul
Echo LUCIMBDISRCV2 Start: %Date% ^ %time%
taskkill /s LUCIMBDISRCV2 /f /im Bdisrcvr.exe
taskkill /s LUCIMBDISRCV2 /f /im Confirm.exe
::taskkill /s LUCIMBDISRCV2 /f /im DiskSpace.exe
taskkill /s LUCIMBDISRCV2 /f /im DISValidateLogin.exe
taskkill /s LUCIMBDISRCV2 /f /im FaxApp.exe
taskkill /s LUCIMBDISRCV2 /f /im RecvlmgFileProj.exe
taskkill /s LUCIMBDISRCV2 /f /im BDISsslValidateLogin.exe
taskkill /s LUCIMBDISRCV2 /f /im BDISsslRcvr.exe
taskkill /s LUCIMBDISRCV2 /f /im BDISsslConfirm.exe

Ping 127.0.0.1 -n 1 > nul
Echo LUCIMBDISMCH1 Start: %Date% ^ %time%
taskkill /s LUCIMBDISMCH1 /f /im BDIS_MatchAttachSvc.exe
taskkill /s LUCIMBDISMCH1 /f /im BDIS_MatchAttachNotifySvc.exe
taskkill /s LUCIMBDISMCH1 /f /im IDISGenericFtp.exe

Ping 127.0.0.1 -n 1 > nul
Echo LUCIMBDISMCH2 Start: %Date% ^ %time%
taskkill /s LUCIMBDISMCH2 /f /im CocInsDoc.exe
taskkill /s LUCIMBDISMCH2 /f /im CocInsDoc.exe
taskkill /s LUCIMBDISMCH2 /f /im CocSync.exe
taskkill /s LUCIMBDISMCH2 /f /im PremCareAnnotate.exe

Ping 127.0.0.1 -n 1 > nul
sc \\LUCIMBDISMCH1 stop VVLauncher
Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed  Closing of  EW BDIS apps Date/Time:  %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILOVER\FAILOVERLogs\FAILOVER_EW_StopBDIS_Apps.txt


exit