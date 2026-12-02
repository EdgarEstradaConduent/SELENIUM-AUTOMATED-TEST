@ECHO ON

Echo Closing All Critical Apps running in SANDY %Date% ^ ^ ^%Time% >C:\Maintenance\BCP\FAILOVER\FailoverLogs\Close_CriticalApps_Sandy.txt

::IDIS
Echo Closing IDIS SSL Receive & Confirm App on SUCIMIDISRCV01
rem taskkill /s LUCIMDISRCV01 /f /im IDIS2Receive.exe
rem taskkill /s LUCIMDISRCV01 /f /im IDIS2Confirm.exe
Echo SSL Receive & Confirm App on SU6IDISWS1 has been closed: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Close_CriticalApps_Sandy.txt
Ping 127.0.0.1 -n 2 > nul
Echo Closing IDIS SSL Receiver on SUCIMIDISRCV02
rem taskkill /s LUCIMDISRCV02 /f /im IDIS2Receive.exe
rem taskkill /s LUCIMDISRCV02 /f /im IDIS2Confirm.exe
Echo SSL Receiver on SUCIMIDISWS01 has been closed: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Close_CriticalApps_Sandy.txt
Ping 127.0.0.1 -n 2 > nul
Echo Closing IDIS SSL Receive & Confirm App on SUCIMIDISWS01
rem taskkill /s LUCIMIDISWS01 /f /im IDISsslReceive.exe 
rem taskkill /s LUCIMIDISWS01 /f /im IDISRcvBlgRqsts.exe
rem taskkill /s LUCIMIDISWS01 /f /im IDIS2Confirm.exe
Echo SSL Receive & Confirm App on SU6IDISWS1 has been closed: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Close_CriticalApps_Sandy.txt
Ping 127.0.0.1 -n 2 > nul
Echo Closing IDIS SSL Receiver on SUCIMIDISWS02
rem taskkill /s LUCIMIDISWS02 /f /im IDISsslReceive.exe 
rem taskkill /s LUCIMIDISWS02 /f /im IDIS2Confirm.exe
Echo SSL Receiver on SUCIMIDISWS02has been closed: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Close_CriticalApps_Sandy.txt
Ping 127.0.0.1 -n 2 > nul

::CDF and PPLS
Echo Closing CDF BLDG Rqst and SigLetterHead on SU6CDFWS1 and SU6PAPWS4
taskkill /s SU6PAPWS4 /f /im SignatureSvr.exe
Echo SSL Receiver on SU6EISRCV1 has been closed: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Close_CriticalApps_Sandy.txt
Ping 127.0.0.1 -n 2 > nul


::EIS
Echo Closing IDIS SSL Receiver on SU6EISRCV1
taskkill /s SU6EISRCV1 /f /im IDISsslRecv.exe
taskkill /s SU6EISRCV1 /f /im IDISsslConfirm.exe
taskkill /s SU6EISRCV1 /f /im IDISsslConfirm.exe
Echo SSL Receiver on SU6EISRCV1 has been closed: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Close_CriticalApps_Sandy.txt
Ping 127.0.0.1 -n 2 > nul

::BDIS
Echo Closing BDIS SSL Receiver and Confirm App on SUCIMBDISRCV1
taskkill /s SUCIMBDISRCV1 /f /im Bdisrcvr.exe
taskkill /s SUCIMBDISRCV1 /f /im BDISsslRcvr.exe
taskkill /s SUCIMBDISRCV1 /f /im Confirm.exe
taskkill /s SUCIMBDISRCV1 /f /im BDISsslConfirm.exe
taskkill /s SUCIMBDISRCV1 /f /im RecvImgFileProj.exe
taskkill /s SUCIMBDISRCV1 /f /im DISValidateLogin.exe
taskkill /s SUCIMBDISRCV1 /f /im BDISsslValidateLogin.exe
Echo BDIS SSL Receiver and Confirm App on SUCIMBDISRCV1 has been closed: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Close_CriticalApps_Sandy.txt
Ping 127.0.0.1 -n 2 > nul


Echo Closing BDIS SSL Receiver and Confirm App on SUCIMBDISRCV2
taskkill /s SUCIMBDISRCV2 /f /im Bdisrcvr.exe
taskkill /s SUCIMBDISRCV2 /f /im BDISsslRcvr.exe
taskkill /s SUCIMBDISRCV2 /f /im Confirm.exe
taskkill /s SUCIMBDISRCV2 /f /im BDISsslConfirm.exe
taskkill /s SUCIMBDISRCV2 /f /im RecvImgFileProj.exe
taskkill /s SUCIMBDISRCV2 /f /im DISValidateLogin.exe
taskkill /s SUCIMBDISRCV2 /f /im BDISsslValidateLogin.exe
Echo SSL Receiver \ Confirm \Validate App on SUCIMBDISRCV2 has been closed: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Close_CriticalApps_Sandy.txt
Ping 127.0.0.1 -n 3 > nul
goto X


:X
Echo Closing All SSL Receivers Completed %Date% ^ ^ ^%Time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Close_CriticalApps_Sandy.txt

pause
exit