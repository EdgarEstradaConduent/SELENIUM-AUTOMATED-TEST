@ECHO ON


Echo SUCIMWAZRCON03 Start: %Date% ^ %time%
taskkill /s SUCIMWAZRCON03 /f /im FileBroadcaster.exe /T
Echo  FileBroadcasterRudy.exe 
Echo SUCIMWAZRCON03 End: %Date% ^ %time%


Echo SUCIMWAZRCON03 Start: %Date% ^ %time%
taskkill /s SUCIMWAZRCON03 /f /im ZipBroadcaster.exe /T
Echo  FileBroadcasterOpsys.exe 
Echo SUCIMWAZRCON03 End: %Date% ^ %time%


exit