@ECHO ON

Echo LUCIMBCCDF1 Start: %Date% ^ %time%
taskkill /s LUCIMBCCDF1 /f /im BCCXMLgenerator.exe
Echo BCCXMLgenerator
Echo LUCIMBCCDF1 End: %Date% ^ %time%

Echo LUCIMBCCDF1 Start: %Date% ^ %time%
taskkill /s LUCIMBCCDF1 /f /im GeneralWatcher.exe
Echo GeneralWatcher
Echo LUCIMBCCDF1 End: %Date% ^ %time%


exit