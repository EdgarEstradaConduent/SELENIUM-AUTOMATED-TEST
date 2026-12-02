@Echo On

echo Initiate Stopping of  SANDY IIS Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_IIS_IDIS.txt
Ping 127.0.0.1 -n 3 > nul
Goto X

:X
::FTPS
echo Start Date/Time: SUCIMFTPS1  %DATE% ^ ^ ^ %time%
iisreset \\SUCIMFTPS1 /Stop
echo Start Date/Time: SUCIMFTPS2  %DATE% ^ ^ ^ %time%
iisreset \\SUCIMFTPS2 /Stop
echo Start Date/Time: SUCIMFTPS3  %DATE% ^ ^ ^ %time%
iisreset \\SUCIMFTPS3 /Stop
echo Start Date/Time: SUCIMFTPS4  %DATE% ^ ^ ^ %time%
iisreset \\SUCIMFTPS4 /Stop
Echo ADMIN SFTP servers IIS have been STOPPED: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_IIS_IDIS.txt

::IDIS WEB
echo Start Date/Time: SU6IDISWEB2  %DATE% ^ ^ ^ %time%
iisreset \\SU6IDISWEB2 /Stop
echo Start Date/Time: SU6IDISWEB3  %DATE% ^ ^ ^ %time%
iisreset \\SU6IDISWEB3 /Stop
echo Start Date/Time: SU6IDISWEB4  %DATE% ^ ^ ^ %time%
iisreset \\SU6IDISWEB4 /Stop
echo Start Date/Time: SU6IDISWEB5  %DATE% ^ ^ ^ %time%
iisreset \\SU6IDISWEB5 /Stop
echo Start Date/Time: SU6IDISWEB6  %DATE% ^ ^ ^ %time%
iisreset \\SU6IDISWEB6 /Stop
echo Start Date/Time: SU6IDISWEB7  %DATE% ^ ^ ^ %time%
iisreset \\SU6IDISWEB7 /Stop
echo Start Date/Time: SU6IDISWEB8  %DATE% ^ ^ ^ %time%
iisreset \\SU6IDISWEB8 /Stop
echo Start Date/Time: SU6IDISWEB9  %DATE% ^ ^ ^ %time%
iisreset \\SU6IDISWEB9 /Stop
Echo IDIS WEB servers IIS have been STOPPED: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_IIS_IDIS.txt


Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed Stopping of SANDY IIS Date/Time:  %DATE% ^ ^ ^ %Time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_IIS_IDIS.txt

Pause

exit







