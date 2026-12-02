@ECHO ON

echo Initiate Closing of CDF apps Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Close_CDF_Apps.txt
Ping 127.0.0.1 -n 3 > nul
Goto X

:X
Echo SU6CDFPROD1 to 4 Start:  %Date% ^  %Time% 
taskkill /s SU6CDFPROD1 /f /im SFTPPuller.exe /T
taskkill /s SU6CDFPROD2 /f /im SFTPPuller.exe /T
taskkill /s SU6CDFPROD3 /f /im SFTPPuller.exe /T
taskkill /s SU6CDFPROD4 /f /im SFTPPuller.exe /T
Echo SFTPPuller.exe
Echo SU6CDFPROD4 End:  %Date% ^  %Time%


Echo SU6CDFWS1 Start:  %Date% ^  %Time%
taskkill /s SU6CDFWS1 /f /im CDFToIDISSender.exe /T 
taskkill /s SU6CDFWS1 /f /im IDISRcvBlgRqsts.exe /T 
taskkill /s SU6CDFWS1 /f /im CDFFileFixerC.exe /T 
Echo CDFFileFixer.exe
Echo SU6CDFWS1 End:  %Date% ^  %Time%


Echo SU6CDFWS2 Start:  %Date% ^  %Time%
taskkill /s SU6CDFWS2 /f /im CDFToIDISSender.exe /T 
taskkill /s SU6CDFWS2 /f /im AndersonWSAnnotate.exe /T 
taskkill /s SU6CDFWS2 /f /im WSAnnotate.exe /T 
Echo WSAnnotate.exe
Echo SU6CDFWS2 End:  %Date% ^  %Time%

Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed  Closing of CDF apps Date/Time:  %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Close_CDF_Apps.txt

Pause

exit