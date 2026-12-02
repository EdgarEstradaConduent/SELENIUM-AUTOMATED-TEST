@ECHO ON

Echo LU6PAPWS1 Start: %Date% ^ %time%
taskkill /s LU6PAPWS1 /f /im UDCFix.exe
Echo UDCFix
Echo LU6PAPWS1 End: %Date% ^ %time%

Echo LU6PAPWS1 Start: %Date% ^ %time%
taskkill /s LU6PAPWS1 /f /im VirtualDocsDatafeed.exe
Echo VirtualDocsDatafeed
Echo LU6PAPWS1 End: %Date% ^ %time%

Echo LU6PAPWS1 Start: %Date% ^ %time%
taskkill /s LU6PAPWS1 /f /im FileFeedPreprocessor.exe
Echo FileFeedPreprocessor
Echo LU6PAPWS1 End: %Date% ^ %time%

Echo LU6PAPWS1 Start: %Date% ^ %time%
taskkill /s LU6PAPWS1 /f /im PPLSDataFeed.exe
Echo PPLSDataFeed
Echo LU6PAPWS1 End: %Date% ^ %time%

Echo LU6PAPWS2 Start: %Date% ^ %time%
taskkill /s LU6PAPWS2 /f /im PPLSAnnotate.exe
Echo PPLSAnnotate
Echo LU6PAPWS2 End: %Date% ^ %time%

Echo LU6PAPWS2 Start: %Date% ^ %time%
taskkill /s LU6PAPWS2 /f /im IDISZipSender.exe
Echo IDISZipSender
Echo LU6PAPWS2 End: %Date% ^ %time%


Echo LU6PAPWS3 Start: %Date% ^ %time%
taskkill /s LU6PAPWS3 /f /im PPLSAnnotate.exe
Echo PPLSAnnotate
Echo LU6PAPWS3 End: %Date% ^ %time%

Echo LU6PAPWS3 Start: %Date% ^ %time%
taskkill /s LU6PAPWS3 /f /im IDISZipSender.exe
Echo IDISZipSender
Echo LU6PAPWS3 End: %Date% ^ %time%

Echo LU6PAPWS4 Start: %Date% ^ %time%
taskkill /s LU6PAPWS4 /f /im SignatureSrvr.exe
Echo SignatureSrvr
Echo LU6PAPWS4 End: %Date% ^ %time%

Echo LU6PAPWS4 Start: %Date% ^ %time%
taskkill /s LU6PAPWS4 /f /im SigHead_Extract.exe
Echo SigHead_Extract
Echo LU6PAPWS4 End: %Date% ^ %time%

Echo LU6PAPWS4 Start: %Date% ^ %time%
taskkill /s LU6PAPWS4 /f /im SigHead_Extract.exe
Echo SigHead_Extract
Echo LU6PAPWS4 End: %Date% ^ %time%



exit