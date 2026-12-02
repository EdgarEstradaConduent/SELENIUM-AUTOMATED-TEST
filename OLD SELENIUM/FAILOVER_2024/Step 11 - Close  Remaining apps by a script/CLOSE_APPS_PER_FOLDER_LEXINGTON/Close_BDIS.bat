@ECHO ON

Echo LUCIMBDISRCV1 Start: %Date% ^ %time%
taskkill /s LUCIMBDISRCV1 /f /im DIS2Sync.exe
Echo DIS2Sync
Echo LUCIMBDISRCV1 End: %Date% ^ %time%

Echo LUCIMBDISRCV1 Start: %Date% ^ %time%
taskkill /s LUCIMBDISRCV1 /f /im Bdisrcvr.exe
Echo Bdisrcvr
Echo LUCIMBDISRCV1 End: %Date% ^ %time%

Echo LUCIMBDISRCV1 Start: %Date% ^ %time%
taskkill /s LUCIMBDISRCV1 /f /im Confirm.exe
Echo Confirm
Echo LUCIMBDISRCV1 End: %Date% ^ %time%

Echo LUCIMBDISRCV1 Start: %Date% ^ %time%
taskkill /s LUCIMBDISRCV1 /f /im DiskSpace.exe
Echo DiskSpace
Echo LUCIMBDISRCV1 End: %Date% ^ %time%


Echo LUCIMBDISRCV1 Start: %Date% ^ %time%
taskkill /s LUCIMBDISRCV1 /f /im DISValidateLogin.exe
Echo DISValidateLogin
Echo LUCIMBDISRCV1 End: %Date% ^ %time%

Echo LUCIMBDISRCV1 Start: %Date% ^ %time%
taskkill /s LUCIMBDISRCV1 /f /im RecvlmgFileProj.exe
Echo RecvlmgFileProj
Echo LUCIMBDISRCV1 End: %Date% ^ %time%

Echo LUCIMBDISRCV2 Start: %Date% ^ %time%
taskkill /s LUCIMBDISRCV2 /f /im Bdisrcvr.exe
Echo Bdisrcvr
Echo LUCIMBDISRCV2 End: %Date% ^ %time%

Echo LUCIMBDISRCV2 Start: %Date% ^ %time%
taskkill /s LUCIMBDISRCV2 /f /im Confirm.exe
Echo Confirm
Echo LUCIMBDISRCV2 End: %Date% ^ %time%

Echo LUCIMBDISRCV2 Start: %Date% ^ %time%
taskkill /s LUCIMBDISRCV2 /f /im DiskSpace.exe
Echo DiskSpace
Echo LUCIMBDISRCV2 End: %Date% ^ %time%

Echo LUCIMBDISRCV2 Start: %Date% ^ %time%
taskkill /s LUCIMBDISRCV2 /f /im DISValidateLogin.exe
Echo DISValidateLogin
Echo LUCIMBDISRCV2 End: %Date% ^ %time%

Echo LUCIMBDISRCV2 Start: %Date% ^ %time%
taskkill /s LUCIMBDISRCV2 /f /im FaxApp.exe
Echo FaxApp
Echo LUCIMBDISRCV2 End: %Date% ^ %time%

Echo LUCIMBDISRCV2 Start: %Date% ^ %time%
taskkill /s LUCIMBDISRCV2 /f /im RecvlmgFileProj.exe
Echo RecvlmgFileProj
Echo LUCIMBDISRCV2 End: %Date% ^ %time%

Echo LUCIMBDISMCH1 Start: %Date% ^ %time%
taskkill /s LUCIMBDISMCH1 /f /im BDIS_MatchAttachSvc.exe
Echo BDIS_MatchAttachSvc
Echo LUCIMBDISMCH1 End: %Date% ^ %time%

Echo LUCIMBDISMCH1 Start: %Date% ^ %time%
taskkill /s LUCIMBDISMCH1 /f /im BDIS_MatchAttachNotifySvc.exe
Echo BDIS_MatchAttachNotifySvc
Echo LUCIMBDISMCH1 End: %Date% ^ %time%

Echo LUCIMBDISMCH1 Start: %Date% ^ %time%
taskkill /s LUCIMBDISMCH1 /f /im IDISGenericFtp.exe
Echo IDISGenericFtp
Echo LUCIMBDISMCH1 End: %Date% ^ %time%

Echo LUCIMBDISMCH2 Start: %Date% ^ %time%
taskkill /s LUCIMBDISMCH2 /f /im CocInsDoc.exe
Echo CocInsDoc
Echo LUCIMBDISMCH2 End: %Date% ^ %time%

Echo LUCIMBDISMCH2 Start: %Date% ^ %time%
taskkill /s LUCIMBDISMCH2 /f /im CocSync.exe
Echo CocSync
Echo LUCIMBDISMCH2 End: %Date% ^ %time%


exit