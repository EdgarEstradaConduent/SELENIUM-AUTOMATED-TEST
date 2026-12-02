@ECHO ON

echo Initiate Closing of IDIS SSSL recieve Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILBACK\FAILBACKLogs\FAILBACK_Sandy_Close_IDIS_CriticalApps.txt
Ping 127.0.0.1 -n 3 > nul
Goto X

:X

Echo SU6IDISWS1 and 2 Start: %Date% ^ ^ ^%Time%
taskkill /s SU6IDISWS1 /f /im IDISsslReceive.exe 
taskkill /s SU6IDISWS2 /f /im IDISsslReceive.exe 
taskkill /s SU6IDISWS1 /f /im IDISsslReceive.exe 
taskkill /s SU6IDISWS2 /f /im IDISsslReceive.exe 
Echo IDISsslReceive.exe 


::BDIS

::Echo SUCIMBDISRCV1 Start: %Date% ^ %time%
::taskkill /s SUCIMBDISRCV1 /f /im DIS2Sync.exe
::taskkill /s SUCIMBDISRCV1 /f /im Bdisrcvr.exe
::taskkill /s SUCIMBDISRCV1 /f /im Confirm.exe
::taskkill /s SUCIMBDISRCV1 /f /im DISValidateLogin.exe
::taskkill /s SUCIMBDISRCV1 /f /im RecvlmgFileProj.exe
::taskkill /s SUCIMBDISRCV2 /f /im Bdisrcvr.exe



Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed  Closing of IDIS Critical apps Date/Time:  %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILBACK\FAILBACKLogs\FAILBACK_Sandy_Close_IDIS_CriticalApps.txt

Pause


exit