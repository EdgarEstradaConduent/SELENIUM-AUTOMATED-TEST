@Echo On

echo Initiate Stopping of  SANDY IIS Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_IIS_BDIS.txt
Ping 127.0.0.1 -n 3 > nul
Goto X

:X
::BDIS WEB
iisreset \\SU6BDISWEB2 /Stop
iisreset \\SU6BDISWEB3 /Stop
iisreset \\SU6BDISWEB4 /Stop
iisreset \\SU6BDISWEB5 /Stop
Echo BDIS WEB servers IIS have been STOPPED: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_IIS_BDIS.txt

Ping 127.0.0.1 -n 2 > nul

echo Initiate Stopping of BDIS SOAP SANDY IIS Date/Time:  %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_IIS_BDIS.txt
iisreset \\SU6BDISSOAP1 /Stop
iisreset \\SU6BDISSOAP2 /Stop
iisreset \\SU6BDISSOAP3 /Stop
iisreset \\SU6BDISSOAP4 /Stop
iisreset \\SU6BDISSOAP5 /Stop
iisreset \\SU6BDISSOAP6 /Stop
iisreset \\SU6BDISSOAP7 /Stop
iisreset \\SU6BDISSOAP8 /Stop
iisreset \\SU6QVMSOAP1 /Stop
iisreset \\SU6QVMSOAP2 /Stop
iisreset \\SU6QVMSOAP3 /Stop
Echo BDIS SOAP servers IIS have been STOPPED: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_IIS_BDIS.txt

Ping 127.0.0.1 -n 2 > nul

echo Initiate Stopping of BDIS REST SANDY IIS Date/Time:  %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_IIS_BDIS.txt
iisreset \\SUCIMBDISREST01 /Stop
iisreset \\SUCIMBDISREST02 /Stop
iisreset \\SUCIMBDISREST03 /Stop
iisreset \\SUCIMBDISREST04 /Stop
Echo BDIS REST servers IIS have been STOPPED: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_IIS_BDIS.txt

Ping 127.0.0.1 -n 3 > nul
Goto Y

:Y
echo Completed Stopping of SANDY IIS Date/Time:  %DATE% ^ ^ ^ %Time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_IIS_BDIS_MOBILE.txt

Pause

exit







