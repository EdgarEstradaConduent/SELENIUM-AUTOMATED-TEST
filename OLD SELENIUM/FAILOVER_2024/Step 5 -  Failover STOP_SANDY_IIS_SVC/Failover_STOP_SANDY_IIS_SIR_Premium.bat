@Echo On

echo Initiate Stopping of  SANDY IIS Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_IIS_SIR_Premium.txt
Ping 127.0.0.1 -n 3 > nul
Goto X

:X


::SIR and HP WEB
echo Start Date/Time: SU6SIRWEB1  %DATE% ^ ^ ^ %time%
IISRESET \\SU6SIRWEB1 /Stop
echo Start Date/Time: SU6SIRWEB2  %DATE% ^ ^ ^ %time%
IISRESET \\SU6SIRWEB2 /Stop
echo Start Date/Time: SU6SIRWEB3  %DATE% ^ ^ ^ %time%
IISRESET \\SU6SIRWEB3 /Stop
echo Start Date/Time: SUCIMHPWEB01  %DATE% ^ ^ ^ %time%
iisreset \\SUCIMHPWEB01 /Stop
echo Start Date/Time: SUCIMHPWEB02  %DATE% ^ ^ ^ %time%
iisreset \\SUCIMHPWEB02 /stop
Echo SIR & HRSIR WEB servers IIS have been STOPPED: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_IIS_SIR_Premium.txt


::Premium CAre
echo Start Date/Time: SUCIMWEB1  %DATE% ^ ^ ^ %time%
iisreset \\SUCIMWEB1 /stop
echo Start Date/Time: SUCIMWEB2  %DATE% ^ ^ ^ %time%
iisreset \\SUCIMWEB2 /stop
echo Start Date/Time: SUCIMFTP1  %DATE% ^ ^ ^ %time%
iisreset \\SUCIMFTP1 /stop
echo Start Date/Time: SUCIMFTP2  %DATE% ^ ^ ^ %time%
iisreset \\SUCIMFTP2 /stop
Echo PremuimCare SFTP and WEB servers IIS have been STOPPED: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_IIS_SIR_Premium.txt


Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed Stopping of SANDY IIS Date/Time:  %DATE% ^ ^ ^ %Time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_IIS_SIR_Premium.txt

Pause

exit







