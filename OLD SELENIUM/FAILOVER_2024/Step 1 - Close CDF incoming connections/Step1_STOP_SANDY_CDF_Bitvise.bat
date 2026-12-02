@Echo On

::This will set below services to be opened manually after machine restart

echo Initiate Stopping of  SANDY Services Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_StopCDFbitvise.txt
Ping 127.0.0.1 -n 3 > nul
Goto X

:X
echo Start Date/Time: SU6CDFFTP1_BvSshServer  %DATE% ^ ^ ^ %time%
sc \\SU6CDFFTP1 Stop BvSshServer 
echo Start Date/Time: SU6CDFFTP2_BvSshServer  %DATE% ^ ^ ^ %time%
sc \\SU6CDFFTP2 Stop BvSshServer 
echo Start Date/Time: SU6CDFFTP3_BvSshServer  %DATE% ^ ^ ^ %time%
sc \\SU6CDFFTP3 Stop BvSshServer 
Echo IDIS_CDF Btivise Services have been STOPPED: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_StopCDFbitvise.txt

Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed Stopping of SANDY CDF Bitvise Date/Time:  %DATE% ^ ^ ^ %Time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_StopCDFbitvise.txt

Pause

exit




