@ Echo On

::Set Lex IIS start up type to Auto
echo Initiate modification of StartUP type for Lex IIS Date/Time:  %DATE% ^ ^ ^ %time% >C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Enable_Lex_IIS_StartUP.txt
Ping 127.0.0.1 -n 3 > nul
Goto X

:X
echo Start Date/Time: LU6IDISWEB2  %DATE% ^ ^ ^ %time%
sc \\LU6IDISWEB2 config W3SVC start= Auto
echo Start Date/Time: LU6IDISWEB3  %DATE% ^ ^ ^ %time%
sc \\LU6IDISWEB3 config W3SVC start= Auto
echo Start Date/Time: LU6IDISWEB4  %DATE% ^ ^ ^ %time%
sc \\LU6IDISWEB4 config W3SVC start= Auto
echo Start Date/Time: LU6IDISWEB5  %DATE% ^ ^ ^ %time%
sc \\LU6IDISWEB5 config W3SVC start= Auto
echo Start Date/Time: LU6IDISWEB6  %DATE% ^ ^ ^ %time%
sc \\LU6IDISWEB6 config W3SVC start= Auto
echo Start Date/Time: LU6IDISWEB7  %DATE% ^ ^ ^ %time%
sc \\LU6IDISWEB7 config W3SVC start= Auto
echo Start Date/Time: LU6IDISWEB8  %DATE% ^ ^ ^ %time%
sc \\LU6IDISWEB8 config W3SVC start= Auto
echo Start Date/Time: LU6IDISWEB9  %DATE% ^ ^ ^ %time%
sc \\LU6IDISWEB9 config W3SVC start= Auto

echo Start Date/Time: LU6BDISWEB2  %DATE% ^ ^ ^ %time%
sc \\LU6BDISWEB2 config W3SVC start= Auto
echo Start Date/Time: LU6BDISWEB3  %DATE% ^ ^ ^ %time%
sc \\LU6BDISWEB3 config W3SVC start= Auto
echo Start Date/Time: LU6BDISWEB4  %DATE% ^ ^ ^ %time%
sc \\LU6BDISWEB3 config W3SVC start= Auto
echo Start Date/Time: LU6BDISWEB5  %DATE% ^ ^ ^ %time%
sc \\LU6BDISWEB3 config W3SVC start= Auto

echo Start Date/Time: LU6BDISSOAP1  %DATE% ^ ^ ^ %time%
sc \\LU6BDISSOAP1 config W3SVC start= Auto
echo Start Date/Time: LU6BDISSOAP2  %DATE% ^ ^ ^ %time%
sc \\LU6BDISSOAP2 config W3SVC start= Auto
echo Start Date/Time: LU6BDISSOAP3  %DATE% ^ ^ ^ %time%
sc \\LU6BDISSOAP3 config W3SVC start= Auto
echo Start Date/Time: LU6BDISSOAP4  %DATE% ^ ^ ^ %time%
sc \\LU6BDISSOAP4 config W3SVC start= Auto
echo Start Date/Time: LU6BDISSOAP5  %DATE% ^ ^ ^ %time%
sc \\LU6BDISSOAP5 config W3SVC start= Auto
echo Start Date/Time: LU6BDISSOAP6  %DATE% ^ ^ ^ %time%
sc \\LU6BDISSOAP6 config W3SVC start= Auto
echo Start Date/Time: LU6BDISSOAP7  %DATE% ^ ^ ^ %time%
sc \\LU6BDISSOAP7 config W3SVC start= Auto
echo Start Date/Time: LU6BDISSOAP8  %DATE% ^ ^ ^ %time%
sc \\LU6BDISSOAP8 config W3SVC start= Auto

echo Start Date/Time: LU6BDISREST01  %DATE% ^ ^ ^ %time%
sc \\LU6BDISREST01 config W3SVC start= Auto
echo Start Date/Time: LU6BDISREST02  %DATE% ^ ^ ^ %time%
sc \\LU6BDISREST02 config W3SVC start= Auto
echo Start Date/Time: LU6BDISREST03  %DATE% ^ ^ ^ %time%
sc \\LU6BDISREST03 config W3SVC start= Auto
echo Start Date/Time: LU6BDISREST04  %DATE% ^ ^ ^ %time%
sc \\LU6BDISREST04 config W3SVC start= Auto


echo Start Date/Time: LU6QVMSOAP1  %DATE% ^ ^ ^ %time%
sc \\LU6QVMSOAP1 config W3SVC start= Auto
echo Start Date/Time: LU6QVMSOAP2  %DATE% ^ ^ ^ %time%
sc \\LU6QVMSOAP2 config W3SVC start= Auto
echo Start Date/Time: LU6QVMSOAP3  %DATE% ^ ^ ^ %time%
sc \\LU6QVMSOAP3 config W3SVC start= Auto


echo Start Date/Time: LU6BOCWEB1  %DATE% ^ ^ ^ %time%
sc \\LU6BOCWEB1 config W3SVC start= Auto
echo Start Date/Time: LU6BOCWEB2  %DATE% ^ ^ ^ %time%
sc \\LU6BOCWEB2 config W3SVC start= Auto
echo Start Date/Time: LU6BOCWEB3  %DATE% ^ ^ ^ %time%
sc \\LU6BOCWEB3 config W3SVC start= Auto
echo Start Date/Time: LU6BOCWEB4  %DATE% ^ ^ ^ %time%
sc \\LU6BOCWEB4 config W3SVC start= Auto
echo Start Date/Time: LU6BOCWEB5  %DATE% ^ ^ ^ %time%
sc \\LU6BOCWEB5 config W3SVC start= Auto

::echo Start Date/Time: LUCIMCKEWEB01  %DATE% ^ ^ ^ %time%
::sc \\LUCIMCKEWEB01 config W3SVC start= Auto
::echo Start Date/Time: LUCIMCKEWEB02  %DATE% ^ ^ ^ %time%
::sc \\LUCIMCKEWEB02 config W3SVC start= Auto
::echo Start Date/Time: LUCIMCKEWEB03  %DATE% ^ ^ ^ %time%
::sc \\LUCIMCKEWEB03 config W3SVC start= Auto
::echo Start Date/Time: LUCIMCKEWEB04  %DATE% ^ ^ ^ %time%
::sc \\LUCIMCKEWEB04 config W3SVC start= Auto
::echo Start Date/Time: LUCIMCKEWEB05  %DATE% ^ ^ ^ %time%
::sc \\LUCIMCKEWEB05 config W3SVC start= Auto

echo Start Date/Time: LUCIMMOBWEB01  %DATE% ^ ^ ^ %time%
sc \\LUCIMMOBWEB01 config W3SVC start= Auto
echo Start Date/Time: LUCIMMOBWEB02  %DATE% ^ ^ ^ %time%
sc \\LUCIMMOBWEB02 config W3SVC start= Auto
echo Start Date/Time: LUCIMMOBWEB03  %DATE% ^ ^ ^ %time%
sc \\LUCIMMOBWEB03 config W3SVC start= Auto
echo Start Date/Time: LUCIMMOBWEB04  %DATE% ^ ^ ^ %time%
sc \\LUCIMMOBWEB04 config W3SVC start= Auto


echo Start Date/Time: LU6HWEB01  %DATE% ^ ^ ^ %time%
sc \\LU6HWEB01 config W3SVC start= Auto
echo Start Date/Time: LUCIMHPWEB01  %DATE% ^ ^ ^ %time%
sc \\LUCIMHPWEB01 config W3SVC start= Auto
echo Start Date/Time: LUCIMHPWEB02  %DATE% ^ ^ ^ %time%
sc \\LUCIMHPWEB02 config W3SVC start= Auto


echo Start Date/Time: LUCIMWEB1  %DATE% ^ ^ ^ %time%
sc \\LUCIMWEB1 config W3SVC start= Auto
echo Start Date/Time: LUCIMWEB2  %DATE% ^ ^ ^ %time%
sc \\LUCIMWEB2 config W3SVC start= Auto


echo Start Date/Time: LUCIMFTPS1  %DATE% ^ ^ ^ %time%
sc \\LUCIMFTPS1 config W3SVC start= Auto
echo Start Date/Time: LUCIMFTPS2  %DATE% ^ ^ ^ %time%
sc \\LUCIMFTPS2 config W3SVC start= Auto
echo Start Date/Time: LUCIMFTPS3  %DATE% ^ ^ ^ %time%
sc \\LUCIMFTPS3 config W3SVC start= Auto
echo Start Date/Time: LUCIMFTPS4  %DATE% ^ ^ ^ %time%
sc \\LUCIMFTPS4 config W3SVC start= Auto

Ping 127.0.0.1 -n 3 > nul
Goto Y

:Y
echo Completed ENABLING StartUP type for Lex IIS Date/Time:  %DATE% ^ ^ ^ %time% >>C:\Maintenance\BCP\FAILOVER\FailoverLogs\Failover_Enable_Lex_IIS_StartUP.txt

Pause
exit








