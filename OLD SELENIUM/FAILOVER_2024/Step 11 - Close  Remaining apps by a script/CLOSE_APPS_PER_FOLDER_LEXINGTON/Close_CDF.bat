@ECHO ON

Echo LU6CDFPROD1 Start:  %Date% ^  %Time% 
taskkill /s LU6CDFPROD1 /f /im SFTPPuller.exe /T
Echo SFTPPuller.exe
Echo LU6CDFPROD1 End:  %Date% ^  %Time%


Echo LU6CDFPROD2 Start:  %Date% ^  %Time% 
taskkill /s LU6CDFPROD2 /f /im SFTPPuller.exe /T
Echo SFTPPuller.exe
Echo LU6CDFPROD2 End:  %Date% ^  %Time%


Echo LU6CDFPROD3 Start:  %Date% ^  %Time% 
taskkill /s LU6CDFPROD3 /f /im SFTPPuller.exe /T
Echo SFTPPuller.exe
Echo LU6CDFPROD3 End:  %Date% ^  %Time%


Echo LU6CDFPROD4 Start:  %Date% ^  %Time% 
taskkill /s LU6CDFPROD4 /f /im SFTPPuller.exe /T
Echo SFTPPuller.exe
Echo LU6CDFPROD4 End:  %Date% ^  %Time%


Echo LU6CDFWS1 Start:  %Date% ^  %Time%
taskkill /s LU6CDFWS1 /f /im CDFToIDISSender.exe /T 
Echo CDFToIDISSender.exe
Echo LU6CDFWS1 End:  %Date% ^  %Time%


Echo LU6CDFWS1 Start:  %Date% ^  %Time%
taskkill /s LU6CDFWS1 /f /im IDISRcvBlgRqsts.exe /T 
Echo IDISRcvBlgRqsts.exe
Echo LU6CDFWS1 End:  %Date% ^  %Time%


Echo LU6CDFWS1 Start:  %Date% ^  %Time%
taskkill /s LU6CDFWS1 /f /im CDFFileFixerC.exe /T 
Echo CDFFileFixer.exe
Echo LU6CDFWS1 End:  %Date% ^  %Time%


Echo LU6CDFWS2 Start:  %Date% ^  %Time%
taskkill /s LU6CDFWS2 /f /im CDFToIDISSender.exe /T 
Echo CDFToIDISSender.exe
Echo LU6CDFWS2 End:  %Date% ^  %Time%


Echo LU6CDFWS2 Start:  %Date% ^  %Time%
taskkill /s LU6CDFWS2 /f /im AndersonWSAnnotate.exe /T 
Echo AndersonWSAnnotate.exe
Echo LU6CDFWS2 End:  %Date% ^  %Time%


Echo LU6CDFWS2 Start:  %Date% ^  %Time%
taskkill /s LU6CDFWS2 /f /im WSAnnotate.exe /T 
Echo WSAnnotate.exe
Echo LU6CDFWS2 End:  %Date% ^  %Time%

echo Start Date/Time: LU6CDFFTP1_BvSshServer  %DATE% ^ ^ ^ %time%
sc \\LU6CDFFTP1 Stop BvSshServer 
echo Start Date/Time: LU6CDFFTP2_BvSshServer  %DATE% ^ ^ ^ %time%
sc \\LU6CDFFTP2 Stop BvSshServer 
echo Start Date/Time: LU6CDFFTP3_BvSshServer  %DATE% ^ ^ ^ %time%
sc \\LU6CDFFTP3 Stop BvSshServer 

echo Start Date/Time: LU6IDISPROD1_IDIS_DataFeed  %DATE% ^ ^ ^ %time%
sc \\LU6IDISPROD1 Stop IDIS_DataFeed 
echo Start Date/Time: LU6CDFPROD1_CDFProcessor  %DATE% ^ ^ ^ %time%
sc \\LU6CDFPROD1 Stop CDFProcessor 
echo Start Date/Time: LU6CDFPROD2_CDFProcessor  %DATE% ^ ^ ^ %time%
sc \\LU6CDFPROD2 Stop CDFProcessor 
echo Start Date/Time: LU6CDFPROD3_CDFProcessor  %DATE% ^ ^ ^ %time%
sc \\LU6CDFPROD3 Stop CDFProcessor 
echo Start Date/Time: LU6CDFPROD4_CDFProcessor  %DATE% ^ ^ ^ %time%
sc \\LU6CDFPROD4 Stop CDFProcessor 

Ping 127.0.0.1 -n 2 > nul



exit