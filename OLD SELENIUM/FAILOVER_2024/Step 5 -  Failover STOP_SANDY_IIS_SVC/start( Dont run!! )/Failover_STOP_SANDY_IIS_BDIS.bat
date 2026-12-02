@Echo On

echo Initiate Stopping of  SANDY IIS Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Start_IIS_BDIS.txt
Ping 127.0.0.1 -n 3 > nul
Goto X

:X

::BDIS WEB
echo Start Date/Time: SU6BDISWEB2  %DATE% ^ ^ ^ %time%
iisreset \\SU6BDISWEB2 /Start
echo Start Date/Time: SU6BDISWEB3  %DATE% ^ ^ ^ %time%
iisreset \\SU6BDISWEB3 /Start 
echo Start Date/Time: SU6BDISWEB4  %DATE% ^ ^ ^ %time%
iisreset \\SU6BDISWEB4 /Start
echo Start Date/Time: SU6BDISWEB5  %DATE% ^ ^ ^ %time%
iisreset \\SU6BDISWEB5 /Start
::BDIS FTPS
echo Start Date/Time: SUCIMBDISFTPS1  %DATE% ^ ^ ^ %time%
iisreset \\SUCIMBDISFTPS1 /Start
echo Start Date/Time: SUCIMBDISFTPS2  %DATE% ^ ^ ^ %time%
iisreset \\SUCIMBDISFTPS2 /Start
echo Start Date/Time: SUCIMFTP3  %DATE% ^ ^ ^ %time%
iisreset \\SUCIMFTP3 /Start
Echo BDIS SFTP & WEB servers IIS have been STOPPED: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Start_IIS_BDIS.txt


::BDIS SOAP
echo Start Date/Time: SU6BDISSOAP1  %DATE% ^ ^ ^ %time%
iisreset \\SU6BDISSOAP1 /Start
echo Start Date/Time: SU6BDISSOAP2  %DATE% ^ ^ ^ %time%
iisreset \\SU6BDISSOAP2 /Start
echo Start Date/Time: SU6BDISSOAP3  %DATE% ^ ^ ^ %time%
iisreset \\SU6BDISSOAP3 /Start
echo Start Date/Time: SU6BDISSOAP4  %DATE% ^ ^ ^ %time%
iisreset \\SU6BDISSOAP4 /Start
echo Start Date/Time: SU6BDISSOAP5  %DATE% ^ ^ ^ %time%
iisreset \\SU6BDISSOAP5 /Start
echo Start Date/Time: SU6BDISSOAP6  %DATE% ^ ^ ^ %time%
iisreset \\SU6BDISSOAP6 /Start
echo Start Date/Time: SU6BDISSOAP7  %DATE% ^ ^ ^ %time%
iisreset \\SU6BDISSOAP7 /Start

::BDIS QVM SOAP
echo Start Date/Time: SU6QVMSOAP1  %DATE% ^ ^ ^ %time%
iisreset \\SU6QVMSOAP1 /Start
echo Start Date/Time: SU6QVMSOAP2  %DATE% ^ ^ ^ %time%
iisreset \\SU6QVMSOAP2 /Start
echo Start Date/Time: SU6QVMSOAP3  %DATE% ^ ^ ^ %time%
iisreset \\SU6QVMSOAP3 /Start
Echo BDIS SOAP & QVM servers IIS have been STOPPED: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Start_IIS_BDIS.txt



Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed Stopping of SANDY IIS Date/Time:  %DATE% ^ ^ ^ %Time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Start_IIS_BDIS.txt

Pause

exit







