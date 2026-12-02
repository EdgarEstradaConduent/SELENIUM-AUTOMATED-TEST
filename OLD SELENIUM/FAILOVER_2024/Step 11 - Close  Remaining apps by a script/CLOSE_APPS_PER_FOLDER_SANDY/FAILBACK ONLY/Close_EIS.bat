@ECHO ON

echo Initiate Closing of EIS Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILBACK\FAILBACKLogs\FAILBACK_Sandy_Close_IDIS_EISApps.txt
Ping 127.0.0.1 -n 3 > nul
Goto X

:X

Echo SU6EISRCV1 start: %Date% ^ %time%
taskkill /s SU6EISRCV1 /f /im IDISsslConfirm.exe
Echo IDISsslConfirm.exe
Echo SU6EISRCV1 End: %Date% ^ %time%


Echo SU6EISRCV1 start: %Date% ^ %time%
taskkill /s SU6EISRCV1 /f /im IDISsslRecv.exe
Echo IDISsslRecv.exe
Echo SU6EISRCV1 End: %Date% ^ %time%

Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed  Closing of IDIS Critical apps Date/Time:  %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILBACK\FAILBACKLogs\FAILBACK_Sandy_Close_IDIS_EISApps.txt

Pause

exit