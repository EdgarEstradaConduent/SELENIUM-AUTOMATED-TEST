@ECHO ON


echo Initiate Closing of BDIS Apps Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Close_BDIS_Apps.txt
Ping 127.0.0.1 -n 3 > nul
Goto X

:X

Echo SUCIMBDISRCV1 Start: %Date% ^ %time%
taskkill /s SUCIMBDISRCV1 /f /im DIS2Sync.exe
taskkill /s SUCIMBDISRCV1 /f /im Bdisrcvr.exe
taskkill /s SUCIMBDISRCV1 /f /im Confirm.exe
::taskkill /s SUCIMBDISRCV1 /f /im DiskSpace.exe
taskkill /s SUCIMBDISRCV1 /f /im DISValidateLogin.exe
taskkill /s SUCIMBDISRCV1 /f /im RecvlmgFileProj.exe
taskkill /s SUCIMBDISRCV1 /f /im BDISsslValidateLogin.exe
taskkill /s SUCIMBDISRCV1 /f /im BDISsslRcvr.exe
taskkill /s SUCIMBDISRCV1 /f /im BDISsslConfirm.exe

Echo SUCIMBDISRCV2 Start: %Date% ^ %time%
taskkill /s SUCIMBDISRCV2 /f /im Bdisrcvr.exe
taskkill /s SUCIMBDISRCV2 /f /im Confirm.exe
::taskkill /s SUCIMBDISRCV2 /f /im DiskSpace.exe
taskkill /s SUCIMBDISRCV2 /f /im DISValidateLogin.exe
taskkill /s SUCIMBDISRCV2 /f /im FaxApp.exe
taskkill /s SUCIMBDISRCV2 /f /im RecvlmgFileProj.exe
taskkill /s SUCIMBDISRCV2 /f /im BDISsslValidateLogin.exe
taskkill /s SUCIMBDISRCV2 /f /im BDISsslRcvr.exe
taskkill /s SUCIMBDISRCV2 /f /im BDISsslConfirm.exe


Echo SUCIMBDISMCH1 Start: %Date% ^ %time%
taskkill /s SUCIMBDISMCH1 /f /im BDIS_MatchAttachSvc.exe
taskkill /s SUCIMBDISMCH1 /f /im BDIS_MatchAttachNotifySvc.exe
taskkill /s SUCIMBDISMCH1 /f /im IDISGenericFtp.exe

Echo SUCIMBDISMCH2 Start: %Date% ^ %time%
taskkill /s SUCIMBDISMCH2 /f /im CocInsDoc.exe
taskkill /s SUCIMBDISMCH2 /f /im CocInsDoc.exe
taskkill /s SUCIMBDISMCH2 /f /im CocSync.exe
taskkill /s SUCIMBDISMCH2 /f /im PremCareAnnotate.exe


sc \\SUCIMBDISMCH1 stop VVLauncher

Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed  Closing of BDIS apps Date/Time:  %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Close_BDIS_Apps.txt

Pause

Exit