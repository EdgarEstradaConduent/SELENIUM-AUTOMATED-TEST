@Echo On

::This will set below services to be opened manually after machine restart
echo Initiate modification of StartUP type for Sandy Services Date/Time: %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Disable_SANDY_SVC_StartUP.txt
Ping 127.0.0.1 -n 3 > nul
Goto X

:X
echo Start Date/Time: SU6IDISPROD1_IDIS_DataFeed  
sc \\SU6IDISPROD1 config IDIS_DataFeed start= demand

echo Start Date/Time: SU6CDFPROD1_CDFProcessor  
sc \\SU6CDFPROD1 config CDFProcessor start= demand
echo Start Date/Time: SU6CDFPROD2_CDFProcessor  
sc \\SU6CDFPROD2 config CDFProcessor start= demand
echo Start Date/Time: SU6CDFPROD3_CDFProcessor  
sc \\SU6CDFPROD3 config CDFProcessor start= demand
echo Start Date/Time: SU6CDFPROD4_CDFProcessor  
sc \\SU6CDFPROD4 config CDFProcessor start= demand
echo Start Date/Time: SU6CDFFTP1_BvSshServer  
sc \\SU6CDFFTP1 config BvSshServer start= demand
echo Start Date/Time: SU6CDFFTP2_BvSshServer  
sc \\SU6CDFFTP2 config BvSshServer start= demand
echo Start Date/Time: SU6CDFFTP3_BvSshServer  
sc \\SU6CDFFTP3 config BvSshServer start= demand

echo Start Date/Time: SUCIMBDISMCH2_Premium Care Data Transmitter  
sc \\SUCIMBDISMCH2 config "Premium Care Data Transmitter" start= demand
echo Start Date/Time: SUCIMBDISMCH2_PMAnnotate  
sc \\SUCIMBDISMCH1 config PMAnnotate start= demand
echo Start Date/Time: SUCIMBDISMCH1_BDIS_MatchAttach  
sc \\SUCIMBDISMCH1 config BDIS_MatchAttach start= demand
echo Start Date/Time: SUCIMBDISMCH1_BDIS_MatchAttachNotify  
sc \\SUCIMBDISMCH1 config BDIS_MatchAttachNotify start= demand
echo Start Date/Time: SUCIMBDISMCH1_Kiala Import 
sc \\SUCIMBDISMCH1 config "Kiala Import" start= demand
echo Start Date/Time: SUCIMBDISMCH1_Compensation  
sc \\SUCIMBDISMCH1 config "Compensation Statements Import" start= demand

echo Start Date/Time: BvSshServer_BvSshServer  
sc \\SUCIMFTP1 config BvSshServer start= demand
echo Start Date/Time: SUCIMFTP2_BvSshServer  
sc \\SUCIMFTP2 config BvSshServer start= demand
echo Start Date/Time: SUCIMFTP2_BvSshServer  
sc \\SUCIMFTP3 config BvSshServer start= demand

echo Start Date/Time: SU6BOCPROD2_ScsSortPushSrvc  
sc \\SU6BOCPROD2 config ScsSortPushSrvc start= demand

echo Start Date/Time: SU6PAPWS1_Pdf2TiffService  
sc \\SU6PAPWS1 config Pdf2TiffService start= demand

echo Start Date/Time: SUCIMPAPFTP1_BvSshServer  
sc \\SUCIMPAPFTP1 config BvSshServer start= demand
echo Start Date/Time: SUCIMPAPFTP2_BvSshServer  
sc \\SUCIMPAPFTP2 config BvSshServer start= demand
echo Start Date/Time: SUCIMPAPFTP3_BvSshServer  
sc \\SUCIMPAPFTP3 config BvSshServer start= demand
echo Start Date/Time: SUCIMPAPFTP4_BvSshServer  
sc \\SUCIMPAPFTP4 config BvSshServer start= demand

sc \\su6bocprod1 config VVLauncher start= demand
sc \\su6bocprod2 config VVLauncher start= demand
sc \\su6bocprod1 config BOCFTZDatafeed start= demand
sc \\su6bocprod2 config ScsSortPushSrvc start= demand


Ping 127.0.0.1 -n 3 > nul
Goto Y

:Y
echo Completed Disabling StartUP type for Sandy Services Date/Time: %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Disable_SANDY_SVC_StartUP.txt

Pause




