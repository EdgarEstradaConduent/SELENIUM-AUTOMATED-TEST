@ECHO ON

echo Initiate Closing of  EW EIS apps Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILBACK\FAILBACKLogs\FAILBACK_EW_CloseEIS_Apps.txt
Ping 127.0.0.1 -n 3 > nul


Echo LU6EISRCV1 Start: %Date% ^ %time%
taskkill /s LU6EISRCV1 /f /im IDISsslConfirm.exe
Echo IDISsslConfirm
Echo LU6EISRCV1 End: %Date% ^ %time%

Echo LU6EISRCV1 Start: %Date% ^ %time%
taskkill /s LU6EISRCV1 /f /im IDISsslRecv.exe
Echo IDISsslRecv
Echo LU6EISRCV1 End: %Date% ^ %time%

Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed  Closing of  EW EIS apps Date/Time:  %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILBACK\FAILBACKLogs\FAILBACK_EW_CloseEIS_Apps.txt

exit