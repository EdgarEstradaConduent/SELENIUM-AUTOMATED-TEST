@Echo On

::This will set below services to be opened AUTOMATICALLY after machine restart
echo Initiate modification of StartUP type for SANDY IIS Date/Time: %DATE% ^ ^ ^ %time%  >C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_DISABLE_Sandy_IIS_StartUP.txt
Ping 127.0.0.1 -n 3 > nul
Goto X

:X
echo Start Date/Time: SU6IDISWEB2  
sc \\SU6IDISWEB2 config W3SVC start= DISABLED
echo Start Date/Time: SU6IDISWEB3  
sc \\SU6IDISWEB3 config W3SVC start= DISABLED
echo Start Date/Time: SU6IDISWEB4  
sc \\SU6IDISWEB4 config W3SVC start= DISABLED
echo Start Date/Time: SU6IDISWEB5  
sc \\SU6IDISWEB5 config W3SVC start= DISABLED
echo Start Date/Time: SU6IDISWEB6  
sc \\SU6IDISWEB6 config W3SVC start= DISABLED
echo Start Date/Time: SU6IDISWEB7  
sc \\SU6IDISWEB7 config W3SVC start= DISABLED
echo Start Date/Time: SU6IDISWEB8  
sc \\SU6IDISWEB8 config W3SVC start= DISABLED
echo Start Date/Time: SU6IDISWEB9  
sc \\SU6IDISWEB9 config W3SVC start= DISABLED

echo Start Date/Time: SU6BDISWEB2  
sc \\SU6BDISWEB2 config W3SVC start= DISABLED
echo Start Date/Time: SU6BDISWEB3  
sc \\SU6BDISWEB3 config W3SVC start= DISABLED
echo Start Date/Time: SU6BDISWEB4  
sc \\SU6BDISWEB4 config W3SVC start= DISABLED
echo Start Date/Time: SU6BDISWEB5  
sc \\SU6BDISWEB5 config W3SVC start= DISABLED


echo Start Date/Time: SU6BDISSOAP1  
sc \\SU6BDISSOAP1 config W3SVC start= DISABLED
echo Start Date/Time: SU6BDISSOAP2  
sc \\SU6BDISSOAP2 config W3SVC start= DISABLED
echo Start Date/Time: SU6BDISSOAP3  
sc \\SU6BDISSOAP3 config W3SVC start= DISABLED
echo Start Date/Time: SU6BDISSOAP4  
sc \\SU6BDISSOAP4 config W3SVC start= DISABLED
echo Start Date/Time: SU6BDISSOAP5  
sc \\SU6BDISSOAP5 config W3SVC start= DISABLED
echo Start Date/Time: SU6BDISSOAP6  
sc \\SU6BDISSOAP6 config W3SVC start= DISABLED
echo Start Date/Time: SU6BDISSOAP7  
sc \\SU6BDISSOAP7 config W3SVC start= DISABLED
echo Start Date/Time: SU6BDISSOAP8  
sc \\SU6BDISSOAP8 config W3SVC start= DISABLED


echo Start Date/Time: SU6QVMSOAP1  
sc \\SU6QVMSOAP1 config W3SVC start= DISABLED
echo Start Date/Time: SU6QVMSOAP2  
sc \\SU6QVMSOAP2 config W3SVC start= DISABLED
echo Start Date/Time: SU6QVMSOAP3  
sc \\SU6QVMSOAP3 config W3SVC start= DISABLED

echo Start Date/Time: SU6BOCWEB1  
sc \\SU6BOCWEB1 config W3SVC start= DISABLED
echo Start Date/Time: SU6BOCWEB2  
sc \\SU6BOCWEB2 config W3SVC start= DISABLED
echo Start Date/Time: SU6BOCWEB3  
sc \\SU6BOCWEB3 config W3SVC start= DISABLED
echo Start Date/Time: SU6BOCWEB4  
sc \\SU6BOCWEB4 config W3SVC start= DISABLED

::echo Start Date/Time: SUCIMCKEWEB01  
::sc \\SUCIMCKEWEB01 config W3SVC start= DISABLED
::echo Start Date/Time: SUCIMCKEWEB02  
::sc \\SUCIMCKEWEB02 config W3SVC start= DISABLED
::echo Start Date/Time: SUCIMCKEWEB03  
::sc \\SUCIMCKEWEB03 config W3SVC start= DISABLED
::echo Start Date/Time: SUCIMCKEWEB04  
::sc \\SUCIMCKEWEB04 config W3SVC start= DISABLED
::echo Start Date/Time: SUCIMCKEWEB05  
::sc \\SUCIMCKEWEB05 config W3SVC start= DISABLED

echo Start Date/Time: SUCIMMOBWEB01  
sc \\SUCIMMOBWEB01 config W3SVC start= DISABLED
echo Start Date/Time: SUCIMMOBWEB02  
sc \\SUCIMMOBWEB02 config W3SVC start= DISABLED
echo Start Date/Time: SUCIMMOBWEB03  
sc \\SUCIMMOBWEB03 config W3SVC start= DISABLED
echo Start Date/Time: SUCIMMOBWEB04  
sc \\SUCIMMOBWEB04 config W3SVC start= DISABLED

echo Start Date/Time: SU6HWEB01  
sc \\SU6HWEB01 config W3SVC start= DISABLED
echo Start Date/Time: SUCIMHPWEB01  
sc \\SUCIMHPWEB01 config W3SVC start= DISABLED
echo Start Date/Time: SUCIMHPWEB02  
sc \\SUCIMHPWEB02 config W3SVC start= DISABLED

echo Start Date/Time: SUCIMWEB1  
sc \\SUCIMWEB1 config W3SVC start= DISABLED
echo Start Date/Time: SUCIMWEB2  
sc \\SUCIMWEB2 config W3SVC start= DISABLED

echo Start Date/Time: SUCIMFTPS1  
sc \\SUCIMFTPS1 config W3SVC start= DISABLED
echo Start Date/Time: SUCIMFTPS2  
sc \\SUCIMFTPS2 config W3SVC start= DISABLED
echo Start Date/Time: SUCIMFTPS3  
sc \\SUCIMFTPS3 config W3SVC start= DISABLED
echo Start Date/Time: SUCIMFTPS4  
sc \\SUCIMFTPS4 config W3SVC start= DISABLED

echo Start Date/Time: SUCIMFTP1  
sc \\SUCIMFTP1 config W3SVC start= DISABLED
echo Start Date/Time: SUCIMFTP2
sc \\SUCIMFTP2 config W3SVC start= DISABLED
echo Start Date/Time: SUCIMFTP3 
sc \\SUCIMFTP3 config W3SVC start= DISABLED

Ping 127.0.0.1 -n 3 > nul
Goto Y

:Y
echo Completed DISABLING StartUP type for SANDY IIS Date/Time: %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_DISABLE_Sandy_IIS_StartUP.txt

Pause










