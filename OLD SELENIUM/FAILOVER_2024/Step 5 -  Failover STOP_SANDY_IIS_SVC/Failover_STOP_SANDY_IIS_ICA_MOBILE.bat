@Echo On

echo Initiate Stopping of  SANDY IIS Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_IIS_ICA_MOBILE.txt
Ping 127.0.0.1 -n 3 > nul
Goto X

:X

::ICA WEB
echo Start Date/Time: SU6BOCWEB1  %DATE% ^ ^ ^ %time%
iisreset \\SU6BOCWEB1 /Stop
echo Start Date/Time: SU6BOCWEB2  %DATE% ^ ^ ^ %time%
iisreset \\SU6BOCWEB2 /Stop
echo Start Date/Time: SU6BOCWEB3  %DATE% ^ ^ ^ %time%
iisreset \\SU6BOCWEB3 /Stop
echo Start Date/Time: SU6BOCWEB4  %DATE% ^ ^ ^ %time%
iisreset \\SU6BOCWEB4 /Stop
echo Start Date/Time: SU6BOCWEB5  %DATE% ^ ^ ^ %time%
iisreset \\SU6BOCWEB5 /Stop
Echo ICA WEB servers IIS have been STOPPED: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_IIS_ICA_MOBILE.txt


::MOBILE WEB
echo Start Date/Time: SUCIMMOBWEB01  %DATE% ^ ^ ^ %time%
IISRESET \\SUCIMMOBWEB01 /Stop
echo Start Date/Time: SUCIMMOBWEB02  %DATE% ^ ^ ^ %time%
IISRESET \\SUCIMMOBWEB02 /Stop
echo Start Date/Time: SUCIMMOBWEB03  %DATE% ^ ^ ^ %time%
IISRESET \\SUCIMMOBWEB03 /Stop
echo Start Date/Time: SUCIMMOBWEB04  %DATE% ^ ^ ^ %time%
IISRESET \\SUCIMMOBWEB04 /Stop
Echo MOBILE WEB servers IIS have been STOPPED: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_IIS_ICA_MOBILE.txt

Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed Stopping of SANDY IIS Date/Time:  %DATE% ^ ^ ^ %Time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_IIS_ICA_MOBILE.txt

Pause

exit







