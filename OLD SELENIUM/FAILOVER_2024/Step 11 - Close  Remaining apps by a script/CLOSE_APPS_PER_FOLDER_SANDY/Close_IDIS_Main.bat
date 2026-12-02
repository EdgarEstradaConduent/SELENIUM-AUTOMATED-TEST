@ECHO ON

echo Initiate Closing of  SANDY IDIS Non Critical apps Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_StopIDIS_NonCritical.txt
Ping 127.0.0.1 -n 3 > nul
Goto X

:X
taskkill /s SU6IDISPROD1 /f /im IDISGenericFtp.exe /T

taskkill /s SU6IDISPROD1 /f /im SFTPWatchPush.exe /T

taskkill /s SU6IDISWS7 /f /im WinCCDetect.exe

taskkill /s SU6IDISWS7 /f /im WinCCMask.exe

taskkill /s SU6IDISWS8 /f /im GetBlankBldgs.exe /T

taskkill /s SU6IDISWS9 /f /im SFTPPush.exe /T

taskkill /s SU6IDISWS10 /f /im SFTPPush.exe /T

taskkill /s SU6IDISWS10 /f /im PriorityUpdt.exe /T

taskkill /s SU6IDISWS11 /f /im SFTPPush.exe /T

taskkill /s SU6IDISWS12 /f /im SFTPPush.exe /T

taskkill /s SU6IDISWS12 /f /im SFTPPush.exe /T

taskkill /s SU6IDISWS13 /f /im SFTPPush.exe /T

taskkill /s SU6IDISWS14 /f /im SFTPPush.exe /T

taskkill /s SU6IDISWS15 /f /im SFTPPush.exe /T

taskkill /s SU6IDISWS16 /f /im SFTPPush.exe /T

taskkill /s SU6IDISPROD1 /f /im IDISGenericFtp.exe /T

taskkill /s SUCIMHELPDESK2 /f /im GeneralWatcher.exe /T

sc \\su6idisprod1 stop IDIS_DataFeed

Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed  Closing of  SANDY IDIS Non Critical apps Date/Time:  %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_StopIDIS_NonCritical.txt

Pause

Exit