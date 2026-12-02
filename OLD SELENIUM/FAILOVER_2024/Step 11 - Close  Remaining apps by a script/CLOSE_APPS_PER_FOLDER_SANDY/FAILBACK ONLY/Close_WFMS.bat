@ECHO ON


Echo SUCIMWFMS01 Start: %Date% ^ %time%
taskkill /s SUCIMWFMS01 /f /im FileBroadcaster.exe /T
Echo  FileBroadcaster.exe 
Echo SUCIMWFMS01 End: %Date% ^ %time%


Echo SUCIMWFMS01 Start: %Date% ^ %time%
taskkill /s SUCIMWFMS01 /f /im ZipBroadcaster.exe /T
Echo  ZipBroadcaster.exe 
Echo SUCIMWFMS01 End: %Date% ^ %time%


exit