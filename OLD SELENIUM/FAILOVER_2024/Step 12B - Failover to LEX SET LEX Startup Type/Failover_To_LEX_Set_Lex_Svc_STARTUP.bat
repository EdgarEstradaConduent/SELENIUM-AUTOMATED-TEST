@ Echo On

::This will set below services to be opened Automatically after machine restart

echo Initiate modification of StartUP type for Lex Services Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Enable_Lex_SVC_StartUP.txt
Ping 127.0.0.1 -n 3 > nul
Goto X

:X
echo Start Date/Time: LU6IDISPROD1_IDIS_DataFeed  %DATE% ^ ^ ^ %time%
sc \\LU6IDISPROD1 config IDIS_DataFeed start= Auto

echo Start Date/Time: LU6CDFPROD1_CDFProcessor  %DATE% ^ ^ ^ %time%
sc \\LU6CDFPROD1 config CDFProcessor start= Auto
echo Start Date/Time: LU6CDFPROD2_CDFProcessor  %DATE% ^ ^ ^ %time%
sc \\LU6CDFPROD2 config CDFProcessor start= Auto
echo Start Date/Time: LU6CDFPROD3_CDFProcessor  %DATE% ^ ^ ^ %time%
sc \\LU6CDFPROD3 config CDFProcessor start= Auto
echo Start Date/Time: LU6CDFPROD4_CDFProcessor  %DATE% ^ ^ ^ %time%
sc \\LU6CDFPROD4 config CDFProcessor start= Auto
echo Start Date/Time: LU6CDFFTP1_BvSshServer  %DATE% ^ ^ ^ %time%
sc \\LU6CDFFTP1 config BvSshServer start= Auto
echo Start Date/Time: LU6CDFFTP2_BvSshServer  %DATE% ^ ^ ^ %time%
sc \\LU6CDFFTP2 config BvSshServer start= Auto
echo Start Date/Time: LU6CDFFTP3_BvSshServer  %DATE% ^ ^ ^ %time%
sc \\LU6CDFFTP3 config BvSshServer start= Auto


echo Start Date/Time: LUCIMBDISMCH2_Premium_Care  %DATE% ^ ^ ^ %time%
sc \\LUCIMBDISMCH2 config "Premium Care Data Transmitter" start= Auto
echo Start Date/Time: LUCIMBDISMCH2_PMAnnotate  %DATE% ^ ^ ^ %time%
sc \\LUCIMBDISMCH1 config PMAnnotate start= Auto


echo Start Date/Time: LUCIMBDISMCH1_BDIS_MatchAttach  %DATE% ^ ^ ^ %time%
sc \\LUCIMBDISMCH1 config BDIS_MatchAttach start= Auto
echo Start Date/Time: LUCIMBDISMCH1_BDIS_MatchAttachNotify  %DATE% ^ ^ ^ %time%
sc \\LUCIMBDISMCH1 config BDIS_MatchAttachNotify start= Auto
echo Start Date/Time: LUCIMBDISMCH1_Kiala  %DATE% ^ ^ ^ %time%
sc \\LUCIMBDISMCH1 config "Kiala Import" start= Auto
echo Start Date/Time: LUCIMBDISMCH1_Compensation  %DATE% ^ ^ ^ %time%
sc \\LUCIMBDISMCH1 config "Compensation Statements Import" start= Auto


echo Start Date/Time: LUCIMFTP1_BvSshServer  %DATE% ^ ^ ^ %time%
sc \\LUCIMFTP1 config BvSshServer start= Auto
echo Start Date/Time: LUCIMFTP2_BvSshServer  %DATE% ^ ^ ^ %time%
sc \\LUCIMFTP2 config BvSshServer start= Auto


echo Start Date/Time: LU6PAPWS1_Pdf2TiffService  %DATE% ^ ^ ^ %time%
sc \\LU6PAPWS1 config Pdf2TiffService start= Auto

sc \\Lu6bocprod1 config VVLauncher start= Auto
sc \\Lu6bocprod2 config VVLauncher start= Auto
sc \\Lu6bocprod1 config BOCFTZDatafeed start= Auto
sc \\Lu6bocprod2 config ScsSortPushSrvc start= Auto

Ping 127.0.0.1 -n 3 > nul
Goto Y

:Y
echo Completed ENABLING StartUP type for Lex Services Date/Time:  %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Enable_Lex_SVC_StartUP.txt

Pause
exit







