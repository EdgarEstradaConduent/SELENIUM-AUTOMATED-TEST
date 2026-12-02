@ECHO ON

Echo LUCIMWFMS01 Start: %Date% ^ %time%
taskkill /s LUCIMWFMS01 /f /im FileBroadcaster.exe
Echo FileBroadcaster
Echo LUCIMWFMS01 End: %Date% ^ %time%

Echo LUCIMWFMS01 Start: %Date% ^ %time%
taskkill /s LUCIMWFMS01 /f /im ZipBroadcaster.exe
Echo ZipBroadcaster
Echo LUCIMWFMS01 End: %Date% ^ %time%


EXIT