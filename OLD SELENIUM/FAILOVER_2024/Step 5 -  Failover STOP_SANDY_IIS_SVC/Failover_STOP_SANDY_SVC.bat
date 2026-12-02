@Echo On

::This will set below services to be opened manually after machine restart

echo Initiate Stopping of  SANDY Services Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_SVC.txt
Ping 127.0.0.1 -n 3 > nul
Goto X

:X
echo Start Date/Time: SU6IDISPROD1_IDIS_DataFeed  %DATE% ^ ^ ^ %time%
sc \\SU6IDISPROD1 Stop IDIS_DataFeed 
echo Start Date/Time: SU6CDFPROD1_CDFProcessor  %DATE% ^ ^ ^ %time%
sc \\SU6CDFPROD1 Stop CDFProcessor 
echo Start Date/Time: SU6CDFPROD2_CDFProcessor  %DATE% ^ ^ ^ %time%
sc \\SU6CDFPROD2 Stop CDFProcessor 
echo Start Date/Time: SU6CDFPROD3_CDFProcessor  %DATE% ^ ^ ^ %time%
sc \\SU6CDFPROD3 Stop CDFProcessor 
echo Start Date/Time: SU6CDFPROD4_CDFProcessor  %DATE% ^ ^ ^ %time%
sc \\SU6CDFPROD4 Stop CDFProcessor 

Echo IDIS_CDF Services have been STOPPED: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_SVC.txt

echo Start Date/Time: SUCIMBDISMCH2_Premium Care Data Transmitter  %DATE% ^ ^ ^ %time%
sc \\SUCIMBDISMCH2 Stop "Premium Care Data Transmitter" 
echo Start Date/Time: SUCIMBDISMCH2_PMAnnotate  %DATE% ^ ^ ^ %time%
sc \\SUCIMBDISMCH1 Stop PMAnnotate 
echo Start Date/Time: SUCIMBDISMCH1_BDIS_MatchAttach  %DATE% ^ ^ ^ %time%
sc \\SUCIMBDISMCH1 Stop BDIS_MatchAttach 
echo Start Date/Time: SUCIMBDISMCH1_BDIS_MatchAttachNotify  %DATE% ^ ^ ^ %time%
sc \\SUCIMBDISMCH1 Stop BDIS_MatchAttachNotify 
echo Start Date/Time: SUCIMBDISMCH1_Kiala Import %DATE% ^ ^ ^ %time%
sc \\SUCIMBDISMCH1 Stop "Kiala Import" 
echo Start Date/Time: SUCIMBDISMCH1_Compensation  %DATE% ^ ^ ^ %time%
sc \\SUCIMBDISMCH1 Stop "Compensation Statements Import" 
echo Start Date/Time: BvSshServer_BvSshServer  %DATE% ^ ^ ^ %time%
sc \\SUCIMFTP1 Stop BvSshServer 
echo Start Date/Time: SUCIMFTP2_BvSshServer  %DATE% ^ ^ ^ %time%
sc \\SUCIMFTP2 Stop BvSshServer 
echo Start Date/Time: SUCIMFTP3_BvSshServer  %DATE% ^ ^ ^ %time%
sc \\SUCIMFTP3 Stop BvSshServer 
Echo BDIS Services have been STOPPED: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_SVC.txt

echo Start Date/Time: SU6BOCPROD1_VVLauncher  %DATE% ^ ^ ^ %time%
sc \\SU6BOCPROD1 Stop VVLauncher 
sc \\SU6BOCPROD1 stop BOCFTZDatafeed
echo Start Date/Time: SU6BOCPROD2_VVLauncher  %DATE% ^ ^ ^ %time%
sc \\SU6BOCPROD2 Stop VVLauncher 
sc \\SU6BOCPROD2 Stop ScsSortPushSrvc 
sc \\SU6BOCPROD2 stop BOCFTZDatafeed
Echo ICA Services have been STOPPED: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_SVC.txt

echo Start Date/Time: SU6PAPWS1_Pdf2TiffService  %DATE% ^ ^ ^ %time%
sc \\SU6PAPWS1 Stop Pdf2TiffService 
echo Start Date/Time: SUCIMPAPFTP1_BvSshServer  %DATE% ^ ^ ^ %time%
sc \\SUCIMPAPFTP1 Stop BvSshServer 
echo Start Date/Time: SUCIMPAPFTP2_BvSshServer  %DATE% ^ ^ ^ %time%
sc \\SUCIMPAPFTP2 Stop BvSshServer 
echo Start Date/Time: SUCIMPAPFTP3_BvSshServer  %DATE% ^ ^ ^ %time%
sc \\SUCIMPAPFTP3 Stop BvSshServer 
echo Start Date/Time: SUCIMPAPFTP4_BvSshServer  %DATE% ^ ^ ^ %time%
sc \\SUCIMPAPFTP4 Stop BvSshServer 
Echo PPLS Services have been STOPPED: %Date% ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_SVC.txt

Ping 127.0.0.1 -n 2 > nul
Goto Y

:Y
echo Completed Stopping of SANDY Services Date/Time:  %DATE% ^ ^ ^ %Time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Sandy_Stop_SVC.txt

Pause

exit




