@ECHO ON

echo Initiate Closing of  EW CDF apps Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILOVER\FAILOVERLogs\FAILOVER_EW_CloseCDF_Apps.txt
Ping 127.0.0.1 -n 3 > nul

Echo LU6CDFPROD1 Start:  %Date% ^  %Time% 
taskkill /s LU6CDFPROD1 /f /im SFTPPuller.exe /T

Ping 127.0.0.1 -n 1 > nul
Echo LU6CDFPROD2 Start:  %Date% ^  %Time% 
taskkill /s LU6CDFPROD2 /f /im SFTPPuller.exe /T

Ping 127.0.0.1 -n 1 > nul
Echo LU6CDFPROD3 Start:  %Date% ^  %Time% 
taskkill /s LU6CDFPROD3 /f /im SFTPPuller.exe /T

Ping 127.0.0.1 -n 1 > nul
Echo LU6CDFPROD4 Start:  %Date% ^  %Time% 
taskkill /s LU6CDFPROD4 /f /im SFTPPuller.exe /T

Ping 127.0.0.1 -n 1 > nul
Echo LU6CDFWS1 Start:  %Date% ^  %Time%
taskkill /s LU6CDFWS1 /f /im CDFToIDISSender.exe /T 
taskkill /s LU6CDFWS1 /f /im IDISRcvBlgRqsts.exe /T 
taskkill /s LU6CDFWS1 /f /im CDFFileFixerC.exe /T 

Ping 127.0.0.1 -n 1 > nul
Echo LU6CDFWS2 Start:  %Date% ^  %Time%
taskkill /s LU6CDFWS2 /f /im CDFToIDISSender.exe /T 
taskkill /s LU6CDFWS2 /f /im AndersonWSAnnotate.exe /T 
taskkill /s LU6CDFWS2 /f /im WSAnnotate.exe /T 

echo STOP Date/Time: SU6CDF_PROCESSOR
Ping 127.0.0.1 -n 1 > nul
sc \\SU6CDFPROD1 Stop CDFProcessor
Ping 127.0.0.1 -n 1 > nul
sc \\SU6CDFPROD2 Stop CDFProcessor 
Ping 127.0.0.1 -n 1 > nul
sc \\SU6CDFPROD3 Stop CDFProcessor 
Ping 127.0.0.1 -n 1 > nul
sc \\SU6CDFPROD4 Stop CDFProcessor 


Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed  Closing of  EW CDF apps Date/Time:  %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILOVER\FAILOVERLogs\FAILOVER_EW_CloseCDF_Apps.txt

exit