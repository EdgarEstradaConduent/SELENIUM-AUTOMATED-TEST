/********************************************************************************
IDIS QUERIES
CURRENT WINDOW : 2026-09-30 10:00:00 -> 2026-09-30 11:00:00
HISTORY WINDOW : 2026-09-30 09:00:00 -> 2026-09-30 10:00:00
********************************************************************************/
/*==============================================================================
MORE FASTES WAY TO COLLECT SCAN VL 
===============================================================================*/

USE UPSDISDATA;
GO

SELECT
    CONVERT(DATE, TimeReceived) AS TimeReceived,

    COUNT(1) AS TotalPkgCount,

    -- Document Counts
  /*  SUM(CASE WHEN OpID = 'PPLSAnno' THEN 1 ELSE 0 END) AS PPLSAnno,
    SUM(CASE WHEN OpID = 'CDF2IDIS' THEN 1 ELSE 0 END) AS CDF2IDIS,
    SUM(CASE WHEN OpID = 'MOBILE'   THEN 1 ELSE 0 END) AS MOBILE,
    SUM(CASE WHEN OpID = 'PPLSUCF_' THEN 1 ELSE 0 END) AS PPLSUCF_UMF,
    SUM(CASE WHEN OpID = 'AESFEED'  THEN 1 ELSE 0 END) AS AESFEED,
    SUM(CASE WHEN OpID = 'CIDFEED'  THEN 1 ELSE 0 END) AS CIDFEED,
    SUM(CASE WHEN OpID = 'COFEED'   THEN 1 ELSE 0 END) AS COFEED,

    SUM(
        CASE
            WHEN OpID NOT IN (
                'PPLSAnno',
                'CDF2IDIS',
                'MOBILE',
                'PPLSUCF_',
                'AESFEED',
                'CIDFEED',
                'COFEED'
            )
            AND LEFT(DocName, 1) = 'W'
            THEN 1
            ELSE 0
        END
    ) AS NativeFileUpload,

    SUM(
        CASE
            WHEN LEFT(DocName, 1) <> 'W'
            THEN 1
            ELSE 0
        END
    ) AS SCAN */
    
    -- Image Counts
    SUM(CASE WHEN OpID = 'PPLSAnno' THEN ImageCount ELSE 0 END) AS PPLSAnno_ImageCnt,
    SUM(CASE WHEN OpID = 'CDF2IDIS' THEN ImageCount ELSE 0 END) AS CDF2IDIS_ImageCnt,
    SUM(CASE WHEN OpID = 'MOBILE'   THEN ImageCount ELSE 0 END) AS MOBILE_ImageCnt,
    SUM(CASE WHEN OpID = 'PPLSUCF_' THEN ImageCount ELSE 0 END) AS PPLSUCF_UMF_ImageCnt,
    SUM(CASE WHEN OpID = 'AESFEED'  THEN ImageCount ELSE 0 END) AS AESFEED_ImageCnt,
    SUM(CASE WHEN OpID = 'CIDFEED'  THEN ImageCount ELSE 0 END) AS CIDFEED_ImageCnt,
    SUM(CASE WHEN OpID = 'COFEED'   THEN ImageCount ELSE 0 END) AS COFEED_ImageCnt,

    SUM(
        CASE
            WHEN OpID NOT IN (
                'PPLSAnno',
                'CDF2IDIS',
                'MOBILE',
                'PPLSUCF_',
                'AESFEED',
                'CIDFEED',
                'COFEED'
            )
            AND LEFT(DocName, 1) = 'W'
            THEN ImageCount
            ELSE 0
        END
    ) AS NativeFileUpload_ImageCnt,

    SUM(
        CASE
            WHEN LEFT(DocName, 1) <> 'W'
            THEN ImageCount
            ELSE 0
        END
    ) AS SCAN_ImageCnt

FROM dbo.Document WITH (NOLOCK)

WHERE TimeReceived >= '20261005'
  AND TimeReceived <  '20261010'

GROUP BY CONVERT(DATE, TimeReceived)

ORDER BY CONVERT(DATE, TimeReceived);


/*==============================================================================
1. SCAN VOLUME
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as CurrentScanVolume
from UPSDISDATA.DBO.Document (nolock)
where Timereceived between '2026-09-30 10:00:00' and '2026-09-30 11:00:00'
and OPID <> 'CDF2IDIS'
and OPID <> 'PPLSAnno'
and OPID <> 'PPLSUCF_'
and OPID <> 'AESFEED'
and OPID <> 'CIDFEED';

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as HistoryScanVolume
from UPSDISDATA.DBO.Document (nolock)
where Timereceived between '2026-09-30 09:00:00' and '2026-09-30 10:00:00'
and OPID <> 'CDF2IDIS'
and OPID <> 'PPLSAnno'
and OPID <> 'PPLSUCF_'
and OPID <> 'AESFEED'
and OPID <> 'CIDFEED';


/*==============================================================================
2. CDF VOLUME
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as CDFVolume
from UPSDISDATA.DBO.Document (nolock)
where Timereceived between '2026-09-30 10:00:00' and '2026-09-30 11:00:00'
and OPID='CDF2IDIS';

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as CDFVolumeHistory
from UPSDISDATA.DBO.Document (nolock)
where Timereceived between '2026-09-30 09:00:00' and '2026-09-30 10:00:00'
and OPID='CDF2IDIS';


/*==============================================================================
3. PAPERLESS VOLUME
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as CurrentPaperless
from UPSDISDATA.DBO.Document (nolock)
where Timereceived between '2026-09-30 10:00:00' and '2026-09-30 11:00:00'
and OPID='PPLSAnno';

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as PaperlessHistory
from UPSDISDATA.DBO.Document (nolock)
where Timereceived between '2026-09-30 09:00:00' and '2026-09-30 10:00:00'
and OPID='PPLSAnno';


/*==============================================================================
4. INDEXKEY DATA
==============================================================================*/

-- CURRENT
Select
REPLACE(CONVERT(varchar(20),(CAST(COUNT(DISTINCT FILEID) AS money)),1),'.00','') as IDXFileReceived,
REPLACE(CONVERT(varchar(20),(CAST(COUNT(BCD) AS money)),1),'.00','') as IDXRecordsReceived
from UPSDISDATA.dbo.IndexKey (nolock)
where Timereceived between '2026-09-30 10:00:00' and '2026-09-30 11:00:00';

-- HISTORY
Select
REPLACE(CONVERT(varchar(20),(CAST(COUNT(DISTINCT FILEID) AS money)),1),'.00','') as IDXFileHistory,
REPLACE(CONVERT(varchar(20),(CAST(COUNT(BCD) AS money)),1),'.00','') as IDXRecordsHistory
from UPSDISDATA.dbo.IndexKey (nolock)
where Timereceived between '2026-09-30 09:00:00' and '2026-09-30 10:00:00';


/*==============================================================================
5. MATCHING
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as MatchingCount
from UPSDISDATA.dbo.Document (nolock)
where TimeMatched between '2026-09-30 10:00:00' and '2026-09-30 11:00:00'
and Matched='1';

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as MatchingCountHistory
from UPSDISDATA.dbo.Document (nolock)
where TimeMatched between '2026-09-30 09:00:00' and '2026-09-30 10:00:00'
and Matched='1';


/*==============================================================================
6. IMPORT PUSH COUNT
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as ImportPushedCurrent
from upsdisdata.dbo.ImportDocsPushed (nolock)
where TimePushed between '2026-09-30 10:00:00' and '2026-09-30 11:00:00';

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as ImportPushedHistory
from upsdisdata.dbo.ImportDocsPushed (nolock)
where TimePushed between '2026-09-30 09:00:00' and '2026-09-30 10:00:00';


/*==============================================================================
7. EUROPE PUSH COUNT
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as EuropePushCurrent
from UPSDISDATA.dbo.EuropeExportDocsPushed (nolock)
where TimePushed between '2026-09-30 10:00:00' and '2026-09-30 11:00:00';

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as EuropePushHistory
from UPSDISDATA.dbo.EuropeExportDocsPushed (nolock)
where TimePushed between '2026-09-30 09:00:00' and '2026-09-30 10:00:00';


/*==============================================================================
8. KEY ENTRY PUSH COUNT
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as KeyEntryPushCurrent
from upskeyEntry.dbo.Document_KeyEntry (nolock)
where TimeReceived between '2026-09-30 10:00:00' and '2026-09-30 11:00:00';

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as KeyEntryPushHistory
from upskeyEntry.dbo.Document_KeyEntry (nolock)
where TimeReceived between '2026-09-30 09:00:00' and '2026-09-30 10:00:00';


/*==============================================================================
9. PAPERLESS PUSH COUNT
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as PaperlessPushCurrent
from upsPushPaperless.dbo.Document_PaperlessPushed (nolock)
where TimeReceived between '2026-09-30 10:00:00' and '2026-09-30 11:00:00';

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as PaperlessPushHistory
from upsPushPaperless.dbo.Document_PaperlessPushed (nolock)
where TimeReceived between '2026-09-30 09:00:00' and '2026-09-30 10:00:00';


/*==============================================================================
10. US EXPORT
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as USExportCurrent
from UPSDISDATA.DBO.Document D (NOLOCK)
join UPSDISDATA.DBO.DocumentDetail DD (NOLOCK)
on D.DocName = DD.DocName
where D.TimeReceived between '2026-09-30 10:00:00' and '2026-09-30 11:00:00'
and DD.ExportPushTime is not null;

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as USExportHistory
from UPSDISDATA.DBO.Document D (NOLOCK)
join UPSDISDATA.DBO.DocumentDetail DD (NOLOCK)
on D.DocName = DD.DocName
where D.TimeReceived between '2026-09-30 09:00:00' and '2026-09-30 10:00:00'
and DD.ExportPushTime is not null;


/*==============================================================================
11. WEB USERS
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as WebUsersCurrent
from Upsdis.dbo.UserActivity (nolock)
where RequestTime between '2026-09-30 10:00:00' and '2026-09-30 11:00:00';

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as WebUsersHistory
from Upsdis.dbo.UserActivity (nolock)
where RequestTime between '2026-09-30 09:00:00' and '2026-09-30 10:00:00';


/*==============================================================================
12. AES FEED
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as AES
from UPSDISDATA.DBO.Document (nolock)
where TimeReceived between '2026-09-30 10:00:00' and '2026-09-30 11:00:00'
and OPID='AESFEED';

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as AESHistory
from UPSDISDATA.DBO.Document (nolock)
where TimeReceived between '2026-09-30 09:00:00' and '2026-09-30 10:00:00'
and OPID='AESFEED';


/*==============================================================================
13. CID FEED
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as CID
from UPSDISDATA.DBO.Document (nolock)
where TimeReceived between '2026-09-30 10:00:00' and '2026-09-30 11:00:00'
and OPID='CIDFEED'
and DocID not in
('1ZTEST106811127052','1ZTESTER2800000012','1ZQATEST0610531455','1ZQATEST0610531526');

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as CIDHistory
from UPSDISDATA.DBO.Document (nolock)
where TimeReceived between '2026-09-30 09:00:00' and '2026-09-30 10:00:00'
and OPID='CIDFEED'
and DocID not in
('1ZTEST106811127052','1ZTESTER2800000012','1ZQATEST0610531455','1ZQATEST0610531526');


/*==============================================================================
14. PAPERLESS EDI
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as EDICurrent
from UPSPaperless.dbo.InvoiceFileQueue (NOLOCK)
where CreatedDate between '2026-09-30 10:00:00' and '2026-09-30 11:00:00'
and FeedType='EDI';

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as EDIHistory
from UPSPaperless.dbo.InvoiceFileQueue (NOLOCK)
where CreatedDate between '2026-09-30 09:00:00' and '2026-09-30 10:00:00'
and FeedType='EDI';


/*==============================================================================
15. PAPERLESS IDC
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as IDCCurrent
from UPSPaperless.dbo.InvoiceFileQueue (NOLOCK)
where CreatedDate between '2026-09-30 10:00:00' and '2026-09-30 11:00:00'
and FeedType='IDC';

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as IDCHistory
from UPSPaperless.dbo.InvoiceFileQueue (NOLOCK)
where CreatedDate between '2026-09-30 09:00:00' and '2026-09-30 10:00:00'
and FeedType='IDC';


/*==============================================================================
16. PPLS ANNOTATED
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as PPLSAnnoCurrent
from UPSPaperless.dbo.PPLS_InvoiceQueue (nolock)
where CreatedDate between '2026-09-30 10:00:00' and '2026-09-30 11:00:00'
and IsAnnotated='1';

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as PPLSAnnoHistory
from UPSPaperless.dbo.PPLS_InvoiceQueue (nolock)
where CreatedDate between '2026-09-30 09:00:00' and '2026-09-30 10:00:00'
and IsAnnotated='1';


/*==============================================================================
17. SHIPPER ENROLLMENT
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as PPLSEnrollmentCurrent
from UPSPaperless.dbo.ShipperEnrollment (nolock)
where CreatedDate between '2026-09-30 10:00:00' and '2026-09-30 11:00:00';

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as PPLSEnrollmentHistory
from UPSPaperless.dbo.ShipperEnrollment (nolock)
where CreatedDate between '2026-09-30 09:00:00' and '2026-09-30 10:00:00';


/*==============================================================================
18. LETTERHEAD / SIGNATURE UPS.COM
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as LetterheadSignatureUPSCOM
from UPSPaperless.dbo.WebServiceLog (nolock)
where TimeInserted between '2026-09-30 10:00:00' and '2026-09-30 11:00:00'
and (ImageSent is not null or ImageProcessed is not null);

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as LetterheadSignatureUPSCOMHistory
from UPSPaperless.dbo.WebServiceLog (nolock)
where TimeInserted between '2026-09-30 09:00:00' and '2026-09-30 10:00:00'
and (ImageSent is not null or ImageProcessed is not null);


/*==============================================================================
19. UMF REGISTRATION
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as UMFRegistrationCurrent
from UPSPaperless.dbo.UCFEnrollment
where CreatedDate between '2026-09-30 10:00:00' and '2026-09-30 11:00:00';

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as UMFRegistrationHistory
from UPSPaperless.dbo.UCFEnrollment
where CreatedDate between '2026-09-30 09:00:00' and '2026-09-30 10:00:00';


/*==============================================================================
20. UMF DOCUMENTS
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as UMFDocsCurrent
from UPSPaperless.dbo.PayloadDeliveries (NOLOCK)
where CreatedDate between '2026-09-30 10:00:00' and '2026-09-30 11:00:00';

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as UMFDocsHistory
from UPSPaperless.dbo.PayloadDeliveries (NOLOCK)
where CreatedDate between '2026-09-30 09:00:00' and '2026-09-30 10:00:00';


/*==============================================================================
21. CDF AUTO CLASSIFY
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as CDFAutoCurrent
from DirectFeed.dbo.CustomerDirectFeedAutoClassify (nolock)
where ReceivedDate between '2026-09-30 10:00:00' and '2026-09-30 11:00:00'
and AccountName not in ('UDF','UMF');

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as CDFAutoHistory
from DirectFeed.dbo.CustomerDirectFeedAutoClassify (nolock)
where ReceivedDate between '2026-09-30 09:00:00' and '2026-09-30 10:00:00'
and AccountName not in ('UDF','UMF');


/*==============================================================================
22. EIS
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as EISCountCurrent
from UPSDISOps.dbo.DocToIPLog (nolock)
where CreatedDate between '2026-09-30 10:00:00' and '2026-09-30 11:00:00'
and ScanVersion='2.06'
and WorkstationID <> 'SUCIMSCAN1';

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as EISCountHistory
from UPSDISOps.dbo.DocToIPLog (nolock)
where CreatedDate between '2026-09-30 09:00:00' and '2026-09-30 10:00:00'
and ScanVersion='2.06'
and WorkstationID <> 'SUCIMSCAN1';


/*==============================================================================
23. MOBILE
==============================================================================*/

-- CURRENT
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as MobileCurrent
from upsdisdata.dbo.Document (nolock)
where OPID='MOBILE'
and TimeReceived between '2026-09-30 10:00:00' and '2026-09-30 11:00:00';

-- HISTORY
Select REPLACE(CONVERT(varchar(20),(CAST(COUNT(1) AS money)),1),'.00','') as MobileHistory
from upsdisdata.dbo.Document (nolock)
where OPID='MOBILE'
and TimeReceived between '2026-09-30 09:00:00' and '2026-09-30 10:00:00';


/*==============================================================================
24. PUSH VALIDATION / WATCHERS
==============================================================================*/

exec idiswatcherik.dbo.ImportPushQ;
exec idiswatcherik.dbo.KeyEntryPushQueue;
exec idiswatcherik.dbo.EuroExportPush;
exec idiswatcherik.dbo.PaperlessPushQueue;