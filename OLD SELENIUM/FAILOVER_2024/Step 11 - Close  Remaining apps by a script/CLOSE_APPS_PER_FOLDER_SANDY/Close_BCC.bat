@ECHO ON

Echo SUCIMBCCDF1 Start: %Date% ^ %time%
taskkill /s SUCIMBCCDF1 /f /im GeneralWatcher.exe
Echo BCC Watch
Echo SUCIMBCCDF1  End: %Date% ^ %time%


Echo SUCIMBCCCDF1 Start: %Date% ^ %time%
taskkill /s SUCIMBCCDF1 /f /im BCCXMLgenerator.exe
Echo BCCXMLgenerator
Echo SUCIMBCCCDF1  End: %Date% ^ %time%


exit