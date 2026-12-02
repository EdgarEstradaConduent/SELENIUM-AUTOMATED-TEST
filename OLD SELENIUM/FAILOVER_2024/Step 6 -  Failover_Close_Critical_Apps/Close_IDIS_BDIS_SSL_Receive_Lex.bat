@ECHO ON

Echo Closing All Critical Apps running in Lexington %Date% ^ ^ ^%Time% >C:\Maintenance\BCP\FAILOVER\FailoverLogs\Close_CriticalApps_Lexington.txt

::IDIS
Echo Closing IDIS SSL Receive & Confirm App on LUCIMIDISRCV01
rem taskkill /s LUCIMDISRCV01 /f /im IDIS2Receive.exe
rem taskkill /s SUCIMDISRCV01 /f /im IDIS2Confirm.exe
Echo SSL Receive & Confirm App on LUCIMIDISRCV01 has been closed: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Close_CriticalApps_Lexington.txt
Ping 127.0.0.1 -n 2 > nul
Echo Closing IDIS SSL Receiver on LUCIMIDISRCV02
rem taskkill /s SUCIMDISRCV01 /f /im IDIS2Receive.exe
rem taskkill /s SUCIMDISRCV01 /f /im IDIS2Confirm.exe
Echo SSL Receiver on LUCIMIDISRCV02 has been closed: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Close_CriticalApps_Lexington.txt
Ping 127.0.0.1 -n 2 > nul

::CDF and PPLS
Echo Closing CDF BLDG Rqst and SigLetterHead on LU6CDFWS1 and LU6PAPWS4
taskkill /s LU6CDFWS1 /f /im IDISRcvBlgRqsts.exe
taskkill /s LU6PAPWS4 /f /im SignatureSvr.exe
Echo SSL Receiver on LU6EISRCV1 has been closed: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Close_CriticalApps_Lexington.txt
Ping 127.0.0.1 -n 2 > nul


::EIS
Echo Closing IDIS SSL Receiver on LU6EISRCV1
taskkill /s LU6EISRCV1 /f /im IDISsslRecv.exe
taskkill /s LU6EISRCV1 /f /im IDISsslConfirm.exe
taskkill /s LU6EISRCV1 /f /im IDISsslConfirm.exe
Echo SSL Receiver on LU6EISRCV1 has been closed: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Close_CriticalApps_Lexington.txt
Ping 127.0.0.1 -n 2 > nul

::BDIS
Echo Closing BDIS SSL Receiver and Confirm App on LUCIMBDISRCV1
taskkill /s LUCIMBDISRCV1 /f /im Bdisrcvr.exe
taskkill /s LUCIMBDISRCV1 /f /im BDISsslRcvr.exe
taskkill /s LUCIMBDISRCV1 /f /im Confirm.exe
taskkill /s LUCIMBDISRCV1 /f /im BDISsslConfirm.exe
taskkill /s LUCIMBDISRCV1 /f /im RecvImgFileProj.exe
taskkill /s LUCIMBDISRCV1 /f /im DISValidateLogin.exe
taskkill /s LUCIMBDISRCV1 /f /im BDISsslValidateLogin.exe
Echo BDIS SSL Receiver and Confirm App on LUCIMBDISRCV1 has been closed: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Close_CriticalApps_Lexington.txt
Ping 127.0.0.1 -n 2 > nul


Echo Closing BDIS SSL Receiver and Confirm App on LUCIMBDISRCV2
taskkill /s LUCIMBDISRCV2 /f /im Bdisrcvr.exe
taskkill /s LUCIMBDISRCV2 /f /im BDISsslRcvr.exe
taskkill /s LUCIMBDISRCV2 /f /im Confirm.exe
taskkill /s LUCIMBDISRCV2 /f /im BDISsslConfirm.exe
taskkill /s LUCIMBDISRCV2 /f /im RecvImgFileProj.exe
taskkill /s LUCIMBDISRCV2 /f /im DISValidateLogin.exe
taskkill /s LUCIMBDISRCV2 /f /im BDISsslValidateLogin.exe
Echo SSL Receiver \ Confirm \ Validate App on LUCIMBDISRCV2 has been closed: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Close_CriticalApps_Lexington.txt

Ping 127.0.0.1 -n 3 > nul
goto X


:X
Echo Closing All SSL Receivers Completed %Date% ^ ^ ^%Time% >>CC:\Maintenance\BCP\FAILOVER\FailoverLogs\Close_CriticalApps_Lexington.txt

pause
exit