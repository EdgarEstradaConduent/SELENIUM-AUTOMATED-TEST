@ECHO ON


Echo LU6EISRCV1 Start: %Date% ^ %time%
taskkill /s LU6EISRCV1 /f /im IDISsslConfirm.exe
Echo IDISsslConfirm
Echo LU6EISRCV1 End: %Date% ^ %time%

Echo LU6EISRCV1 Start: %Date% ^ %time%
taskkill /s LU6EISRCV1 /f /im IDISsslRecv.exe
Echo IDISsslRecv
Echo LU6EISRCV1 End: %Date% ^ %time%

exit