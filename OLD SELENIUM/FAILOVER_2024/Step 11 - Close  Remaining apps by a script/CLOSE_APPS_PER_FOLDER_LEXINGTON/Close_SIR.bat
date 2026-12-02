@echo on


Echo LU6ASIASIR1 Start: %Date% ^ %time%
taskkill /s LU6ASIASIR1 /f /im IDIS2Confirm.exe
Echo IDIS2Confirm
Echo LU6ASIASIR1 End: %Date% ^ %time%

Echo LU6ASIASIR1 Start: %Date% ^ %time%
taskkill /s LU6ASIASIR1 /f /im AsiaReceiveSSL.exe
Echo AsiaReceiveSSL
Echo LU6ASIASIR1 End: %Date% ^ %time%

Echo LU6SIRWS1 Start: %Date% ^ %time%
taskkill /s LU6SIRWS1 /f /im AsiaPull.exe
Echo AsiaPull
Echo LU6SIRWS1 End: %Date% ^ %time%

Echo LU6SIRWS1 Start: %Date% ^ %time%
taskkill /s LU6SIRWS1 /f /im ISIR_AsiaSIR_Copy.exe
Echo ISIR_AsiaSIR_Copy
Echo LU6SIRWS1 End: %Date% ^ %time%

Echo LU6SIRWS1 Start: %Date% ^ %time%
taskkill /s LU6SIRWS1 /f /im ISIRPull.exe
Echo ISIRPull
Echo LU6SIRWS1 End: %Date% ^ %time%

Echo LU6SIRWS2 Start: %Date% ^ %time%
taskkill /s LU6SIRWS2 /f /im EuroSIRCopy.exe
Echo EuroSIRCopy
Echo LU6SIRWS2 End: %Date% ^ %time%

Echo LU6SIRWS2 Start: %Date% ^ %time%
taskkill /s LU6SIRWS2 /f /im SIRCopy.exe
Echo SIRCopy
Echo LU6SIRWS2 End: %Date% ^ %time%

Echo LU6SIRWS3 Start: %Date% ^ %time%
taskkill /s LU6SIRWS3 /f /im SIRPush.exe /T
Echo SIRPush
Echo LU6SIRWS3 End: %Date% ^ %time%

exit