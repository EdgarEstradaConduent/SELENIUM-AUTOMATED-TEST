@ECHO ON


Echo SU6EISRCV1 start: %Date% ^ %time%
taskkill /s SU6EISRCV1 /f /im IDISsslConfirm.exe
Echo IDISsslConfirm.exe
Echo SU6EISRCV1 End: %Date% ^ %time%


Echo SU6EISRCV1 start: %Date% ^ %time%
taskkill /s SU6EISRCV1 /f /im IDISsslRecv.exe
Echo IDISsslRecv.exe
Echo SU6EISRCV1 End: %Date% ^ %time%


exit