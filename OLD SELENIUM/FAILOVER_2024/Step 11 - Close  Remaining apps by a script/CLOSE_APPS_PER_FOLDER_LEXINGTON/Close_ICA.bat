@ECHO ON

taskkill /s LU6BOCPROD1/f /im BOC_DataFeed.exe /T


taskkill /s LU6BOCPROD1/f /im BOC_DataFeed_For_CIS.exe /T


taskkill /s LU6BOCPROD1/f /im ICADataFeed.exe /T
taskkill /s LU6BOCPROD1/f /im DataFeedFormatter.exe /T
taskkill /s LU6BOCPROD1/f /im SFTPWatchPush.exe /T


taskkill /s LU6BOCPROD2 /f /im ICADataFeedWatcher.exe /T
taskkill /s LU6BOCPROD2/f /im SFTPWatchPush.exe /T

taskkill /s LU6BOCPROD2 /f /im CISDataFeedWatcher.exe /T

sc \\Lu6bocprod1 stop VVLauncher
sc \\Lu6bocprod1 stop BOCFTZDatafeed
sc \\Lu6bocprod2 stop BOCFTZDatafeed



exit