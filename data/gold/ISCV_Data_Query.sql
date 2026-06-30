WITH 
/* ============================================================
   CTE Name   : study_image_cnt
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : Image count performed by PerformedProcedureID.
   ============================================================ */
study_image_cnt (                                       
		PerformedProcedureID
		, Image_Count
	) as (
	SELECT IRPT.PerformedProcedureID                              
	  ,count(IRPT.ImageInstanceUID) as UID_CNT
  FROM [ISCV_DATAMININGSL].[dbo].[Images] IRPT
  WHERE IRPT.DICOMStudyId IN ('VCUHS', 'CMH', 'SP', 'COCR')
	AND (
		(CAST(IRPT.SeriesNumber as INT) > 0 AND IRPT.ImageDescription != 'NULL')
		OR (LEN(RTRIM(IRPT.SeriesNumber)) = 4)
		)
  GROUP BY IRPT.PerformedProcedureID                        
/* ============================================================
   CTE Name   : study_end_date
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : Performed procedure end date by PerformedProcedureID.
   ============================================================ */
), study_end_date (                                         
	PerformedProcedureID
	, ProcedureEndDate
	) as (
	SELECT IRPT.[PerformedProcedureID]
		,max(AINS.AcquisitionDateTime) AS ProcedureEndDate
	FROM [ISCV_DATAMININGSL].[dbo].[Images] IRPT
		, [ISCV_ECHOSL].[dbo].[A_Instance] AINS
	WHERE IRPT.ImageInstanceUID = AINS.SOPInstanceUID
	 AND (
		(CAST(IRPT.SeriesNumber as INT) > 0 AND IRPT.ImageDescription != 'NULL')
		OR (LEN(RTRIM(IRPT.SeriesNumber)) = 4)
		)
	GROUP BY IRPT.PerformedProcedureID                     
/* ============================================================
	CTE Name   : last_image_date
	Author     : Catherine Bartholomew
	Created On : 2026-06-29
	Purpose    : Last Image Date by PerformedProcedureID.
	============================================================ */
), last_image_date (                                         
	PerformedProcedureID
	, LastStudyImageDate
	) as (
	SELECT IRPT.[PerformedProcedureID]
		,max(AINS.AcquisitionDateTime) AS LastStudyImageDate
	FROM [ISCV_DATAMININGSL].[dbo].[Images] IRPT
		, [ISCV_ECHOSL].[dbo].[A_Instance] AINS
	WHERE IRPT.ImageInstanceUID = AINS.SOPInstanceUID
	 AND (
		(CAST(IRPT.SeriesNumber as INT) > 0 AND IRPT.ImageDescription != 'NULL')
		OR (LEN(RTRIM(IRPT.SeriesNumber)) = 4)
		)
	 AND IRPT.ImageNumber IS NOT NULL
	GROUP BY IRPT.PerformedProcedureID                     
/* ============================================================
   CTE Name   : first_image_date
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : First Image Date by PerformedProcedureID.
   ============================================================ */
), first_image_date (                                     
	PerformedProcedureID
	, FirstStudyImageDate
	) as (
	SELECT IRPT.[PerformedProcedureID]
	FROM [ISCV_DATAMININGSL].[dbo].[Images] IRPT
		, [ISCV_ECHOSL].[dbo].[A_Instance] AINS
	WHERE IRPT.ImageInstanceUID = AINS.SOPInstanceUID
	 AND (
		(CAST(IRPT.SeriesNumber as INT) > 0 AND IRPT.ImageDescription != 'NULL')
		OR (LEN(RTRIM(IRPT.SeriesNumber)) = 4)
		)
	 AND IRPT.ImageNumber IS NOT NULL
	GROUP BY IRPT.PerformedProcedureID                     
/* ============================================================
   CTE Name   : system_images_count
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : Count of system images taken by StudyID from vW [Echo].[dbo].[Img_RPT]
   ============================================================ */
), system_images_count (                                   
		PerformedProcedureID
		, Total_Images_Taken
	) as (
	SELECT DIR.[StudyId]
      , MAX(CAST(DIR.[ImageNumber] as INT)) Total_Images_Taken
	FROM [ISCV_ECHOSL].[dbo].[Image_Rpt] DIR
	WHERE DIR.ImageNumber is not NULL
	GROUP By DIR.[StudyId]                              
/* ============================================================
   CTE Name   : total_images_count
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : Total Count of images by PerformedProcedureID
   ============================================================ */
), total_images_count (                                   
		PerformedProcedureID
		, Total_Image_Cnt
	) as (
	SELECT IRPT.PerformedProcedureID
	,count(IRPT.ImageInstanceUID) as Total_Images
  FROM [ISCV_DATAMININGSL].[dbo].[Images] IRPT
  GROUP BY IRPT.PerformedProcedureID                    
/* ============================================================
   CTE Name   : Report1_Signed
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : Reports signed date from [Datamining].[dbo].[EchoReports]
   ============================================================ */
), Report1_Signed (                                       
		PerformedProcedureID
		, ReportSignedDate
	) as (
	SELECT DISTINCT [PerformedProcedureID]
		,[LastChangedDateTime]
	FROM [ISCV_DATAMININGSL].[dbo].[EchoReports] ER
	WHERE ER.ReportVersion = 1                          
/* ============================================================
   CTE Name   : Ejection_Fraction
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : AuxiliaryText (EjectionFraction) by FindCode from [Echo].[dbo].[A_Report] & [dbo].[A_ReportFinding]
   ============================================================ */
), Ejection_Fraction (	                                 
		PerformedProcedureID
		, EF_ReportVersion
		, EF_FindingCode
		, EjectionFraction
	) as (
	SELECT AR.[StudyIdk]
		, AR.ReportVersion
		,ARF.FindingCode
		,ARF.[AuxiliaryText] as Prelim_EjectionFraction
	FROM [ISCV_ECHOSL].[dbo].[A_Report] AR
		, [ISCV_ECHOSL].[dbo].[A_ReportFinding] ARF
	WHERE AR.Recency = 'CURRENT'
		AND AR.StudyIdk = ARF.StudyIdk
		AND AR.ReportVersion = ARF.ReportVersion
		AND AR.LanguageIdk = ARF.LanguageIdk
		AND ARF.FindingCode IN ( 'LV-0082'
			, 'LV-0144'
			, 'LV-0166'
			, 'AD-078'
			, 'AD-079'
			, 'AD-1149'
			, 'LV-0082'
			, 'LV-0144'
			, 'LV-0166'
			, 'OR-0025'
			, 'ACV-0356'
			, 'ACV-0357'
			)                                           
/* ============================================================
   CTE Name   : Crit_Finding_Date
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : Critical Finding Date/Time from [ISCV_ECHOSL].[dbo].[A_Report], [ISCV_ECHOSL].[dbo].[A_ReportFinding], [ISCV_ECHOSL].[dbo].[D_FindingCode]
   ============================================================ */
), Crit_Finding_Date (                                  
		PerformedProcedureID
		, CritFinding_RptAtLbl
		, CritFinding_RptAtVal
	) as (
	SELECT AR.[StudyIdk]
		,DFC.FindingCodeText as CritFinding_RptAtLbl
		,ARF.[AuxiliaryText] as CritFinding_RptAtVal
	FROM [ISCV_ECHOSL].[dbo].[A_Report] AR
		, [ISCV_ECHOSL].[dbo].[A_ReportFinding] ARF
		, [ISCV_ECHOSL].[dbo].[D_FindingCode] DFC
	WHERE AR.Recency = 'CURRENT'
		AND AR.StudyIdk = ARF.StudyIdk
		AND AR.ReportVersion = ARF.ReportVersion
		AND AR.LanguageIdk = ARF.LanguageIdk
		AND ARF.FindingCode IN ('ACV-0466','SC-054')
		AND ARF.FindingCode = DFC.FindingCode
		AND DFC.CodingScheme != 'PROFILE TO MOVE_'       
/* ============================================================
   CTE Name   : Crit_Finding_MD
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : Critical Finding with MD from [ISCV_ECHOSL].[dbo].[A_Report], [ISCV_ECHOSL].[dbo].[A_ReportFinding], [ISCV_ECHOSL].[dbo]..[D_FindingCode]
   ============================================================ */
), Crit_Finding_MD (                                     
		PerformedProcedureID
		, CritFinding_MDLbl
		, CritFinding_MDVal
	) as (
	SELECT AR.[StudyIdk]                                
		,DFC.FindingCodeText as CritFinding_MDLbl
		,ARF.[AuxiliaryText] as CritFinding_MDVal
	FROM [ISCV_ECHOSL].[dbo].[A_Report] AR
		, [ISCV_ECHOSL].[dbo].[A_ReportFinding] ARF
		, [ISCV_ECHOSL].[dbo].[D_FindingCode] DFC
	WHERE AR.Recency = 'CURRENT'
		AND AR.StudyIdk = ARF.StudyIdk
		AND AR.ReportVersion = ARF.ReportVersion
		AND AR.LanguageIdk = ARF.LanguageIdk
		AND ARF.FindingCode IN ('ACV-0468','SC-056')
		AND ARF.FindingCode = DFC.FindingCode
		AND DFC.CodingScheme != 'PROFILE TO MOVE_'       
/* ============================================================
   CTE Name   : Crit_Finding_Rslt
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : Critical Finding Results Date/Time
   ============================================================ */
), Crit_Finding_Rslt (                                   
		PerformedProcedureID
		, CritFinding_RsltAtLbl
		, CritFinding_RsltAtVal
	) as (
	SELECT AR.[StudyIdk]
		,DFC.FindingCodeText as CritFinding_AckAtLbl
		,ARF.[AuxiliaryText] as CritFinding_AckAtVal
	FROM [ISCV_ECHOSL].[dbo].[A_Report] AR
		, [ISCV_ECHOSL].[dbo].[A_ReportFinding] ARF
		, [ISCV_ECHOSL].[dbo].[D_FindingCode] DFC
	WHERE AR.Recency = 'CURRENT'
		AND AR.StudyIdk = ARF.StudyIdk
		AND AR.ReportVersion = ARF.ReportVersion
		AND AR.LanguageIdk = ARF.LanguageIdk
		AND ARF.FindingCode IN ('ACV-0467','SC-055')
		AND ARF.FindingCode = DFC.FindingCode
		AND DFC.CodingScheme != 'PROFILE TO MOVE_'       
/* ============================================================
   CTE Name   : Crit_Finding_NoComm
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : Critical Finding No Contact
   ============================================================ */
), Crit_Finding_NoComm (                                 
		PerformedProcedureID
		, CritFinding_NoContactLbl
		, CritFinding_NoContactVal
	) as (
	SELECT AR.[StudyIdk]
		,DFC.FindingCodeText as CritFinding_NoContactLbl
		,ARF.[AuxiliaryText] as CritFinding_NoContactVal
	FROM [ISCV_ECHOSL].[dbo].[A_Report] AR
		, [ISCV_ECHOSL].[dbo].[A_ReportFinding] ARF
		, [ISCV_ECHOSL].[dbo].[D_FindingCode] DFC
	WHERE AR.Recency = 'CURRENT'
		AND AR.StudyIdk = ARF.StudyIdk
		AND AR.ReportVersion = ARF.ReportVersion
		AND AR.LanguageIdk = ARF.LanguageIdk
		AND ARF.FindingCode IN ('ACV-0469','SC-053')
		AND ARF.FindingCode = DFC.FindingCode
		AND DFC.CodingScheme != 'PROFILE TO MOVE_'        
/* ============================================================
   CTE Name   : TEE_Assist
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : Teaching TEE Assisting Sonographer
   ============================================================ */
), TEE_Assist (                                            
	PerformedProcedureID
	, AssistTEE_FC
	, AssistTEE_Lbl
	, AssistTEE_Val
	) as (
	SELECT AR.[StudyIdk]       
		, ARF.FindingCode
		,DFC.FindingCodeText as TeachingTEE_Lbl
		,ARF.[AuxiliaryText] as TeachingTEE_Val
	FROM [ISCV_ECHOSL].[dbo].[A_Report] AR
		, [ISCV_ECHOSL].[dbo].[A_ReportFinding] ARF
		, [ISCV_ECHOSL].[dbo].[D_FindingCode] DFC
	WHERE AR.Recency = 'CURRENT'
		AND AR.StudyIdk = ARF.StudyIdk
		AND AR.ReportVersion = ARF.ReportVersion
		AND AR.LanguageIdk = ARF.LanguageIdk
		AND ARF.FindingCode IN ('SU-0378', 'SU-0403', 'ACV-0641')
		AND ARF.FindingCode = DFC.FindingCode
		AND DFC.CodingScheme != 'PROFILE TO MOVE_'         
/* ============================================================
   CTE Name   : Teaching_Sono
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : Teaching TEE Sonographer
   ============================================================ */
), Teaching_Sono (                                         
	PerformedProcedureID
	, TeachSono_FC
	, TeachSono_Lbl
	, TeachSono_Val
	) as (
	SELECT AR.[StudyIdk]
		, ARF.FindingCode
		,DFC.FindingCodeText as TeachingTEE_Lbl
		,ARF.[AuxiliaryText] as TeachingTEE_Val
	FROM [ISCV_ECHOSL].[dbo].[A_Report] AR
		, [ISCV_ECHOSL].[dbo].[A_ReportFinding] ARF
		, [ISCV_ECHOSL].[dbo].[D_FindingCode] DFC
	WHERE AR.Recency = 'CURRENT'
		AND AR.StudyIdk = ARF.StudyIdk
		AND AR.ReportVersion = ARF.ReportVersion
		AND AR.LanguageIdk = ARF.LanguageIdk
		AND ARF.FindingCode IN ('SU-0379', 'SU-0404', 'ACV-0640')
		AND ARF.FindingCode = DFC.FindingCode
		AND DFC.CodingScheme != 'PROFILE TO MOVE_'          
/* ============================================================
   CTE Name   : TTE_Assist
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : Teaching TEE Assisting Sonographer
   ============================================================ */
), TTE_Assist (
	PerformedProcedureID
	, AssistTTE_FC
	, AssistTTE_Lbl
	, AssistTTE_Val
	) as (
	SELECT AR.[StudyIdk]                                     
		, ARF.FindingCode
		,DFC.FindingCodeText as TeachingTEE_Lbl
		,ARF.[AuxiliaryText] as TeachingTEE_Val
	FROM [ISCV_ECHOSL].[dbo].[A_Report] AR
		, [ISCV_ECHOSL].[dbo].[A_ReportFinding] ARF
		, [ISCV_ECHOSL].[dbo].[D_FindingCode] DFC
	WHERE AR.Recency = 'CURRENT'
		AND AR.StudyIdk = ARF.StudyIdk
		AND AR.ReportVersion = ARF.ReportVersion
		AND AR.LanguageIdk = ARF.LanguageIdk
		AND ARF.FindingCode IN ('SU-0380', 'SU-0405', 'ACV-0639')
		AND ARF.FindingCode = DFC.FindingCode
		AND DFC.CodingScheme != 'PROFILE TO MOVE_'           
/* ============================================================
   CTE Name   : Assist_3D
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : 3D Assisting Sonographer
   ============================================================ */
), Assist_3D (                                              
	PerformedProcedureID
	, Assist3D_FC
	, Assist3D_Lbl
	, Assist3D_Val
	) as (
	SELECT AR.[StudyIdk]
		, ARF.FindingCode
		,DFC.FindingCodeText as Teaching3D_Lbl
		,ARF.[AuxiliaryText] as Teaching3D_Val
	FROM [ISCV_ECHOSL].[dbo].[A_Report] AR
		, [ISCV_ECHOSL].[dbo].[A_ReportFinding] ARF
		, [ISCV_ECHOSL].[dbo].[D_FindingCode] DFC
	WHERE AR.Recency = 'CURRENT'
		AND AR.StudyIdk = ARF.StudyIdk
		AND AR.ReportVersion = ARF.ReportVersion
		AND AR.LanguageIdk = ARF.LanguageIdk
		AND ARF.FindingCode IN ('SU-0331', 'SU-0338', 'SU-0344', 'SU-0359', 'SU-0381' )
		AND ARF.FindingCode = DFC.FindingCode
		AND DFC.CodingScheme != 'PROFILE TO MOVE_'           
/* ============================================================
   CTE Name   : Stat_Exam 
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : STAT Exam from [ISCV_ECHOSL].[dbo].[A_Report] & [ISCV_ECHOSL].[dbo].[A_ReportFinding]
   ============================================================ */
), Stat_Exam (                                               
	PerformedProcedureID
	, Stat_FC
	, Stat_Val
	) as (
	SELECT AR.[StudyIdk]
		, ARF.FindingCode
		, CASE
			WHEN ARF.FindingCode IN ('SU-0253', 'ACV-0629') THEN 'STAT'
			WHEN ARF.FindingCode IN ('SU-0392', 'ACV-0630') THEN 'STAT ON CALL'
		  END as STAT
	FROM [ISCV_ECHOSL].[dbo].[A_Report] AR
		, [ISCV_ECHOSL].[dbo].[A_ReportFinding] ARF
	WHERE AR.Recency = 'CURRENT'
		AND AR.StudyIdk = ARF.StudyIdk
		AND AR.ReportVersion = ARF.ReportVersion
		AND AR.LanguageIdk = ARF.LanguageIdk
		AND ARF.FindingCode IN ( 'SU-0253'
			, 'SU-0392'
			, 'ACV-0629'
			, 'ACV-0630'
			)                                             
/* ============================================================
   CTE Name   : FC_Exam_Location
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : Exam Location by FindingCode
   ============================================================ */
 ), FC_Exam_Location (                                                   
	PerformedProcedureID 
	, Loc_FC
	, Loc_Val
	) as (
	SELECT AR.[StudyIdk]
		, ARF.FindingCode
		, CASE
			WHEN ARF.FindingCode = 'SU-0264' THEN 'SP'
			WHEN ARF.FindingCode = 'SU-0390' THEN 'Ridgefield'
			WHEN ARF.FindingCode = 'SU-0396' THEN 'Colonial Square'
			WHEN ARF.FindingCode = 'SU-0315' THEN 'LVAD Clinic'
		  END as Location
	FROM [ISCV_ECHOSL].[dbo].[A_Report] AR
		, [ISCV_ECHOSL].[dbo].[A_ReportFinding] ARF
	WHERE AR.Recency = 'CURRENT'
		AND AR.StudyIdk = ARF.StudyIdk
		AND AR.ReportVersion = ARF.ReportVersion
		AND AR.LanguageIdk = ARF.LanguageIdk
		AND ARF.FindingCode IN ( 'SU-0264'
			, 'SU-0390'
			, 'SU-0396'
			, 'SU-0315'
			)                                                
/* ============================================================
   CTE Name   : FC_Research
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : FindingCode Research
   ============================================================ */
 ), FC_Research (                                                    
	PerformedProcedureID 
	, Res_FC
	, Res_Val
	) as (
	SELECT AR.[StudyIdk]
		, ARF.FindingCode
		, 'Research' as Res_Val
	FROM [ISCV_ECHOSL].[dbo].[A_Report] AR
		, [ISCV_ECHOSL].[dbo].[A_ReportFinding] ARF
	WHERE AR.Recency = 'CURRENT'
		AND AR.StudyIdk = ARF.StudyIdk
		AND AR.ReportVersion = ARF.ReportVersion
		AND AR.LanguageIdk = ARF.LanguageIdk
		AND ARF.FindingCode IN ( 'SU-0252'
			, 'ACV-0637'
			)                                             
/* ============================================================
   CTE Name   : FC_Contrast
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : FindingCode Contrast
   ============================================================ */
 ), FC_Contrast (                                            
	PerformedProcedureID
	, Contrast_Val
	) as (
	SELECT DISTINCT AR.[StudyIdk]
		, 'Contrast' as Contrast_Ind
	FROM [ISCV_ECHOSL].[dbo].[A_Report] AR
		, [ISCV_ECHOSL].[dbo].[A_ReportFinding] ARF
	WHERE AR.Recency = 'CURRENT'
		AND AR.StudyIdk = ARF.StudyIdk
		AND AR.ReportVersion = ARF.ReportVersion
		AND AR.LanguageIdk = ARF.LanguageIdk
		AND ARF.FindingCode IN ( 'ACV-0622'
			,'SC-033'          
			,'SC-065'          
			,'SC-032'          
			,'SC-064'          
			,'ACV-0621'        
			,'AD-1332'         
			,'AD-1333'         
			,'AT-0062'         
			,'ACV-0615'        
			,'SC-028'          
			,'SU-0050'         
			)                                              
/* ============================================================
   CTE Name   : FC_Contrast_AT
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : FindingCode Contrast-Apical Thrombus
   ============================================================ */
 ), FC_Contrast_AT (                                        
	PerformedProcedureID
	, Contrast_FC
	, Contrast_Val
	) as (
	SELECT AR.[StudyIdk]
		, ARF.FindingCode
		, 'Contrast - Apical Thrombus' as Contrast_Val
	FROM [ISCV_ECHOSL].[dbo].[A_Report] AR
		, [ISCV_ECHOSL].[dbo].[A_ReportFinding] ARF
	WHERE AR.Recency = 'CURRENT'
		AND AR.StudyIdk = ARF.StudyIdk
		AND AR.ReportVersion = ARF.ReportVersion
		AND AR.LanguageIdk = ARF.LanguageIdk
		AND ARF.FindingCode IN ( 'ACV-0622'
			,'SC-033'          
			,'SC-065'          
   			)                                               
/* ============================================================
   CTE Name   : FC_Contrast_LV
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : FindingCode Contrast-LV
   ============================================================ */
 ), FC_Contrast_LV (                                        
	PerformedProcedureID
	, Contrast_FC
	, Contrast_Val
	) as (
	SELECT AR.[StudyIdk]
		, ARF.FindingCode
		, 'Contrast - LV fx' as Contrast_Val
	FROM [ISCV_ECHOSL].[dbo].[A_Report] AR
		, [ISCV_ECHOSL].[dbo].[A_ReportFinding] ARF
	WHERE AR.Recency = 'CURRENT'
		AND AR.StudyIdk = ARF.StudyIdk
		AND AR.ReportVersion = ARF.ReportVersion
		AND AR.LanguageIdk = ARF.LanguageIdk
		AND ARF.FindingCode IN ('SC-032', 'SC-064' )       
/* ============================================================
   CTE Name   : FC_Contrast_IC
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : FindingCode Contrast-Image Quality
   ============================================================ */
 ), FC_Contrast_IC (                                        
	PerformedProcedureID
	, Contrast_FC
	, Contrast_Val
	) as (
	SELECT AR.[StudyIdk]
		, ARF.FindingCode
		, 'Contrast - Image Quality' as Contrast_Val
	FROM [ISCV_ECHOSL].[dbo].[A_Report] AR
		, [ISCV_ECHOSL].[dbo].[A_ReportFinding] ARF
	WHERE AR.Recency = 'CURRENT'
		AND AR.StudyIdk = ARF.StudyIdk
		AND AR.ReportVersion = ARF.ReportVersion
		AND AR.LanguageIdk = ARF.LanguageIdk
		AND ARF.FindingCode IN ( 'ACV-0621'        
			,'AD-1332'         
			,'AD-1333'         
   			)                                              
/* ============================================================
   CTE Name   : FC_Contrast_Sep
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : FindingCode Contrast-Septum
   ============================================================ */
 ), FC_Contrast_Sep (                                      
	PerformedProcedureID
	, Contrast_FC
	, Contrast_Val
	) as (
	SELECT AR.[StudyIdk]
		, ARF.FindingCode
		, 'Contrast - Septum' as Contrast_Val
	FROM [ISCV_ECHOSL].[dbo].[A_Report] AR
		, [ISCV_ECHOSL].[dbo].[A_ReportFinding] ARF
	WHERE AR.Recency = 'CURRENT'
		AND AR.StudyIdk = ARF.StudyIdk
		AND AR.ReportVersion = ARF.ReportVersion
		AND AR.LanguageIdk = ARF.LanguageIdk
		AND ARF.FindingCode = 'AT-0062'                   
/* ============================================================
   CTE Name   : FC_Contrast_Sal
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : FindingCode Contrast-Saline
   ============================================================ */
 ), FC_Contrast_Sal (                                       
	PerformedProcedureID
	, Contrast_FC
	, Contrast_Val
	) as (
	SELECT AR.[StudyIdk]
		, ARF.FindingCode
		, 'Contrast - Saline' as Contrast_Val
	FROM [ISCV_ECHOSL].[dbo].[A_Report] AR
		, [ISCV_ECHOSL].[dbo].[A_ReportFinding] ARF
	WHERE AR.Recency = 'CURRENT'
		AND AR.StudyIdk = ARF.StudyIdk
		AND AR.ReportVersion = ARF.ReportVersion
		AND AR.LanguageIdk = ARF.LanguageIdk
		AND ARF.FindingCode IN ('ACV-0615'        
			,'SC-028'                
			)                                            
/* ============================================================
   CTE Name   : FC_Contrast_TEE
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : FindingCode Contrast w. FindingCode
   ============================================================ */
 ), FC_Contrast_TEE (                                     
	PerformedProcedureID
	, Contrast_FC
	, Contrast_Val
	) as (
	SELECT AR.[StudyIdk]
		, ARF.FindingCode
		, 'Contrast' as Contrast_Val
	FROM [ISCV_ECHOSL].[dbo].[A_Report] AR
		, [ISCV_ECHOSL].[dbo].[A_ReportFinding] ARF
	WHERE AR.Recency = 'CURRENT'
		AND AR.StudyIdk = ARF.StudyIdk
		AND AR.ReportVersion = ARF.ReportVersion
		AND AR.LanguageIdk = ARF.LanguageIdk
		AND ARF.FindingCode = 'SU-0050'                     
/* ============================================================
   CTE Name   : FC_AorticStenosis_Severity
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : FindingCode for AorticStenosis with Severity
   ============================================================ */
 ), FC_AorticStenosis_Severity (                            
	PerformedProcedureID
	, AorticStenosis_FC
	, AS_Text
  , AS_Severity
	) as (
	SELECT AR.[StudyIdk]
		, ARF.FindingCode
    , 'Aortic Stenosis Severity' as FindingCodeText
    , LTRIM(DQL.Qualifier) as Severity
  FROM [ISCV_ECHOSL].[dbo].[A_Report] AR
		INNER JOIN [ISCV_ECHOSL].[dbo].[A_ReportFinding] ARF ON AR.StudyIdk = ARF.StudyIdk
		  AND AR.ReportVersion = ARF.ReportVersion
		  AND AR.LanguageIdk = ARF.LanguageIdk
    INNER JOIN [ISCV_ECHOSL].[dbo].[D_FindingCode] DFC ON ARF.CodingScheme = DFC.CodingScheme
      AND ARF.FindingCode = DFC.FindingCode
      AND ARF.LanguageIdk = DFC.LanguageIdk
    INNER JOIN [ISCV_ECHOSL].[dbo].[D_QualifierList] DQL ON ARF.CodingScheme = DQL.CodingScheme
      AND ARF.FindingCode = DQL.FindingCode
      AND ARF.QualifierIdk = DQL.QualifierIdk
  WHERE AR.Recency = 'CURRENT'
		AND ARF.FindingCode IN (
      'ACV-0212'
      , 'ACV-0192'
      )
    AND (
      ( DQL.FindingCode = 'ACV-0192'
        AND DQL.QualifierIdk >= 5)
      OR
      ( DQL.FindingCode = 'ACV-0212'
        AND DQL.QualifierIdk >= 4)
    )                                                        
/* ============================================================
   CTE Name   : FC_TricuspidRegurgitation
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : FindingCode for Tricuspid Regurgitation with Severity
   ============================================================ */
 ), FC_TricuspidRegurgitation (                              
	PerformedProcedureID
	, TricuspidRegurgitation_FC
	, TR_Text
  , TR_Severity
	) as (
	SELECT AR.[StudyIdk]
		, ARF.FindingCode
    , 'Aortic Stenosis Severity' as FindingCodeText ---Tricuspid Regurgitation (CB)
    , LTRIM(DQL.Qualifier) as Severity
  FROM [Echo].[dbo].[A_Report] AR
		INNER JOIN [Echo].[dbo].[A_ReportFinding] ARF ON AR.StudyIdk = ARF.StudyIdk
		  AND AR.ReportVersion = ARF.ReportVersion
		  AND AR.LanguageIdk = ARF.LanguageIdk
    INNER JOIN [Echo].[dbo].[D_FindingCode] DFC ON ARF.CodingScheme = DFC.CodingScheme
      AND ARF.FindingCode = DFC.FindingCode
      AND ARF.LanguageIdk = DFC.LanguageIdk
    INNER JOIN [Echo].[dbo].[D_QualifierList] DQL ON ARF.CodingScheme = DQL.CodingScheme
      AND ARF.FindingCode = DQL.FindingCode
      AND ARF.QualifierIdk = DQL.QualifierIdk
  WHERE AR.Recency = 'CURRENT'
		AND ARF.FindingCode IN (
      'ACV-0764'
      )
    AND (
          DQL.FindingCode = 'ACV-0764'
          AND DQL.QualifierIdk = 6
        )                                                    
/* ============================================================
   CTE Name   : Study_Measures
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : ISCV Study Measures
   ============================================================ */
 ), Study_Measures as (																
	SELECT ASI.[StudyIdk] AS PerformedProcedureID
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 6838 THEN ROUND(AMA.[Value], 4) END) AS ISCV_BMI_VALUE
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 6838 THEN DU.[UnitCV] END) AS ISCV_BMI_Unit
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5214 THEN ROUND(AMA.[Value], 4) END) AS ISCV_BSA
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5214 THEN DU.[UnitCV] END) AS ISCV_BSA_Unit
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 6837 THEN ROUND(AMA.[Value], 4) END) AS ISCV_BSA_Haycock
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 6837 THEN DU.[UnitCV] END) AS ISCV_BSA_Haycock_Unit
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 6836 THEN ROUND(AMA.[Value], 4) END) AS ISCV_Diastolic
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 6836 THEN DU.[UnitCV] END) AS ISCV_Diastolic_Unit
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5227 THEN ROUND(AMA.[Value], 4) END) AS ISCV_EDV_cubed
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5227 THEN DU.[UnitCV] END) AS ISCV_EDV_cubed_Unit
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5133 THEN ROUND(AMA.[Value], 4) END) AS ISCV_EDV_Tiech
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5133 THEN DU.[UnitCV] END) AS ISCV_EDV_Tiech_Unit
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 6834 THEN ROUND(AMA.[Value], 4) END) AS ISCV_HR
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 6834 THEN DU.[UnitCV] END) AS ISCV_HR_Unit
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 6832 THEN ROUND(AMA.[Value], 4) END) AS ISCV_Height_metric
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 6832 THEN DU.[UnitCV] END) AS ISCV_Height_metric_Unit
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5099 THEN ROUND(AMA.[Value], 4) END) AS ISCV_IVSd
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5099 THEN DU.[UnitCV] END) AS ISCV_IVSd_Unit
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5102 THEN ROUND(AMA.[Value], 4) END) AS ISCV_LVIDd
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5102 THEN DU.[UnitCV] END) AS ISCV_LVIDd_Unit
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 6835 THEN ROUND(AMA.[Value], 4) END) AS ISCV_Systolic
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 6835 THEN DU.[UnitCV] END) AS ISCV_Systolic_Unit
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 6833 THEN ROUND(AMA.[Value], 4) END) AS ISCV_Weight_metric
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 6833 THEN DU.[UnitCV] END) AS ISCV_Weight_metric_Unit
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5105 THEN ROUND(AMA.[Value], 4) END) AS ISCV_LVPWd
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5105 THEN DU.[UnitCV] END) AS ISCV_LVPWd_Unit
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5464 THEN ROUND(AMA.[Value], 4) END) AS ISCV_LV_mass_C_d
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5464 THEN DU.[UnitCV] END) AS ISCV_LV_mass_C_d_Unit
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5423 THEN ROUND(AMA.[Value], 4) END) AS ISCV_IVS_LVPW
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5423 THEN DU.[UnitCV] END) AS ISCV_IVS_LVPW_Unit
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5455 THEN ROUND(AMA.[Value], 4) END) AS ISCV_LV_mass_C_dl
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5455 THEN DU.[UnitCV] END) AS ISCV_LV_mass_C_dl_Unit
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5134 THEN ROUND(AMA.[Value], 4) END) AS ISCV_ESV_Tiech
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5134 THEN DU.[UnitCV] END) AS ISCV_ESV_Tiech_Unit
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5103 THEN ROUND(AMA.[Value], 4) END) AS ISCV_LVIDs
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5103 THEN DU.[UnitCV] END) AS ISCV_LVIDs_Unit
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5271 THEN ROUND(AMA.[Value], 4) END) AS ISCV_FS
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5271 THEN DU.[UnitCV] END) AS ISCV_FS_Unit
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5270 THEN ROUND(AMA.[Value], 4) END) AS ISCV_EF_Tiech
		, MIN(CASE AMA.[MeasCalcBaseIdk] WHEN 5270 THEN DU.[UnitCV] END) AS ISCV_EF_Tiech_Unit
	FROM [ISCV_ECHOSL].[dbo].[A_StudyInstance] ASI
		, [ISCV_ECHOSL].[dbo].[A_Study] AST
		, [ISCV_ECHOSL].[dbo].[A_MeasAbstract] AMA
		, [ISCV_ECHOSL].[dbo].[D_MeasCalcBase] DMCB
		, [ISCV_ECHOSL].[dbo].[D_Unit]  DU
		, [ISCV_ECHOSL].[dbo].[D_MeasCalcLabel] DMCL

	WHERE ASI.StudyIdk = AST.StudyIdk
		AND AST.StudyIdk = AMA.StudyIdk
		AND AST.StudyStatusIdk = 5
		AND AMA.MeasCalcBaseIdk = DMCB.MeasCalcBaseIdk
		AND DMCB.UnitIdk = DU.UnitIdk
		AND DMCB.MeasCalcBaseIdk = DMCL.MeasCalcBaseIdk
		AND DMCL.LanguageIdk = 1
  GROUP BY ASI.[StudyIdk]
 )                                                          
/* ============================================================
   CTE Name   : SELECT statement (data source for Power BI reports)
   Author     : Catherine Bartholomew
   Created On : 2026-06-29
   Purpose    : Beginning of SELECT statement (aka future data source for Power BI reports)
   ============================================================ */
SELECT DISTINCT                                             
	ES.[PerformedProcedureID]
  ,ES.[StudyConfig4] AS FIN
  ,ES.[StudyConfig5] AS ACCESSION
  ,ES.[MRN]
  ,ES.[PatientName]
  ,ES.[PatientHeight]
  ,ES.[HeightUnitOfMeasure]
  ,ES.[PatientWeight]
  ,ES.[WeightUnitOfMeasure]
  ,ES.[ProcedureStatus]
  ,ES.[ProcedureStartDate]
  ,FID.FirstStudyImageDate
  ,LID.LastStudyImageDate
  ,SED.ProcedureEndDate
  ,R1S.ReportSignedDate as ReadCompletedDate
  ,ES.StatusLastChangedDateTime
  ,ES.[StudyType]
  ,ES.[StudyTypeCategory]
  ,ES.[ModalityType]
  ,ES.[Technologist]
  ,ES.[ReadingPhysician]
  ,ES.[Reviewer]
  ,ES.[StudyLocation]
  ,ES.[StudyLocationID]
  , CASE WHEN ES.[EchoReasonForStudy] = 'NULL' THEN EPR.EchoReasonForStudy ELSE ES.EchoReasonForStudy END as ReasonForStudy
  ,ES.[PrimaryStudyFlag]
  ,ES.[StudyTypeShortName]
  ,ES.[PatientLocationID]
  ,ES.[PatientLocation]
  ,ES.[StudyConfig2]
  ,ES.PatientClass                  --brought in from ES
  ,ES.ReferringPhysician            --brought in from ES
  ,FEL.Loc_Val
  ,SE.Stat_Val as Stat
  ,CFD.CritFinding_RptAtLbl
  ,CFD.CritFinding_RptAtVal
  ,CFM.CritFinding_MDLbl
  ,CFM.CritFinding_MDVal
  ,CFA.CritFinding_RsltAtLbl
  ,CFA.CritFinding_RsltAtVal
  ,CFNC.CritFinding_NoContactLbl
  ,CFNC.CritFinding_NoContactVal
  ,TEEA.AssistTEE_Val as AssistTEE
  ,TSono.TeachSono_Val as AssistTeaching
  ,TTEA.AssistTTE_Val as AssistTTE
  ,T3D.Assist3D_Val as Assist3D
  ,EFP.EF_FindingCode
  ,EFP.EjectionFraction
  ,SIC.Image_Count as Image_Count
  ,SIT.Total_Images_Taken as Images_Taken_Raw
  , CASE WHEN SIT.Total_Images_Taken < SIC.Image_Count THEN SIC.Image_Count ELSE SIT.Total_Images_Taken END as Images_Taken
  ,FR.Res_Val
	,FC.Contrast_Val as Contrast_Ind
	,FCA.Contrast_Val as Contrast_AT
	,FCLV.Contrast_Val as Contrast_LV
	,FCIC.Contrast_Val as Contrast_IC
	,FCSEP.Contrast_Val as Contrast_Sep
	,FCSAL.Contrast_Val as Contrast_Sal
	,FCTEE.Contrast_Val as Contrast_TEE
--  , DSES.DSEFC as DobutamineStressTestProcCode

  , SM.ISCV_BMI_VALUE
	, SM.ISCV_BMI_Unit
	, SM.ISCV_BSA
	, SM.ISCV_BSA_Unit
	, SM.ISCV_BSA_Haycock
	, SM.ISCV_BSA_Haycock_Unit
	, SM.ISCV_Diastolic
	, SM.ISCV_Diastolic_Unit
	, SM.ISCV_EDV_cubed
	, SM.ISCV_EDV_cubed_Unit
	, SM.ISCV_EDV_Tiech
	, SM.ISCV_EDV_Tiech_Unit
	, SM.ISCV_HR
	, SM.ISCV_HR_Unit
	, SM.ISCV_Height_metric
	, SM.ISCV_Height_metric_Unit
	, SM.ISCV_IVSd
	, SM.ISCV_IVSd_Unit
	, SM.ISCV_LVIDd
	, SM.ISCV_LVIDd_Unit
	, SM.ISCV_Systolic
	, SM.ISCV_Systolic_Unit
	, SM.ISCV_Weight_metric
	, SM.ISCV_Weight_metric_Unit
	, SM.ISCV_LVPWd
	, SM.ISCV_LVPWd_Unit
	, SM.ISCV_LV_mass_C_d
	, SM.ISCV_LV_mass_C_d_Unit
	, SM.ISCV_IVS_LVPW
	, SM.ISCV_IVS_LVPW_Unit
	, SM.ISCV_LV_mass_C_dl
	, SM.ISCV_LV_mass_C_dl_Unit
	, SM.ISCV_ESV_Tiech
	, SM.ISCV_ESV_Tiech_Unit
	, SM.ISCV_LVIDs
	, SM.ISCV_LVIDs_Unit
	, SM.ISCV_FS
	, SM.ISCV_FS_Unit
	, SM.ISCV_EF_Tiech
	, SM.ISCV_EF_Tiech_Unit

  , FASS.AS_Severity as Aortic_Stenosis
  , FTR.TR_Severity as Tricuspid_Regurgitation

FROM 
  [ISCV_DATAMININGSL].[dbo].[EchoStudies] AS ES
 INNER JOIN Report1_Signed R1S ON ES.PerformedProcedureID = R1S.PerformedProcedureID
  LEFT OUTER JOIN [ISCV_DATAMININGSL].[dbo].[EchoProcedureReason] EPR ON ES.EchoReasonForStudyID = EPR.EchoReasonForStudyID
	LEFT OUTER JOIN study_image_cnt SIC ON ES.PerformedProcedureID = SIC.PerformedProcedureID
	LEFT OUTER JOIN study_end_date SED ON ES.PerformedProcedureID = SED.PerformedProcedureID
	LEFT OUTER JOIN first_image_date FID ON ES.PerformedProcedureID = FID.PerformedProcedureID
	LEFT OUTER JOIN last_image_date LID ON ES.PerformedProcedureID = LID.PerformedProcedureID
	LEFT OUTER JOIN system_images_count SIT ON ES.PerformedProcedureID = SIT.PerformedProcedureID
  LEFT OUTER JOIN FC_Exam_Location FEL ON ES.PerformedProcedureID = FEL.PerformedProcedureID
	LEFT OUTER JOIN Ejection_Fraction EFP ON ES.PerformedProcedureID = EFP.PerformedProcedureID
	LEFT OUTER JOIN Crit_Finding_Date CFD ON ES.PerformedProcedureID = CFD.PerformedProcedureID
	LEFT OUTER JOIN Crit_Finding_MD CFM ON ES.PerformedProcedureID = CFM.PerformedProcedureID
	LEFT OUTER JOIN Crit_Finding_Rslt CFA ON ES.PerformedProcedureID = CFA.PerformedProcedureID
	LEFT OUTER JOIN Crit_Finding_NoComm CFNC ON ES.PerformedProcedureID = CFNC.PerformedProcedureID
  LEFT OUTER JOIN Stat_Exam SE ON ES.PerformedProcedureID = SE.PerformedProcedureID
	LEFT OUTER JOIN TEE_Assist TEEA ON ES.PerformedProcedureID = TEEA.PerformedProcedureID
	LEFT OUTER JOIN Teaching_Sono TSono ON ES.PerformedProcedureID = TSono.PerformedProcedureID
	LEFT OUTER JOIN TTE_Assist TTEA ON ES.PerformedProcedureID = TTEA.PerformedProcedureID
	LEFT OUTER JOIN Assist_3D T3D ON ES.PerformedProcedureID = T3D.PerformedProcedureID
	LEFT OUTER JOIN FC_Research FR ON ES.PerformedProcedureID = FR.PerformedProcedureID
	LEFT OUTER JOIN FC_Contrast FC ON ES.PerformedProcedureID = FC.PerformedProcedureID
	LEFT OUTER JOIN FC_Contrast_AT FCA ON ES.PerformedProcedureID = FCA.PerformedProcedureID
	LEFT OUTER JOIN FC_Contrast_LV FCLV ON ES.PerformedProcedureID = FCLV.PerformedProcedureID
	LEFT OUTER JOIN FC_Contrast_IC FCIC ON ES.PerformedProcedureID = FCIC.PerformedProcedureID
	LEFT OUTER JOIN FC_Contrast_Sep FCSEP ON ES.PerformedProcedureID = FCSEP.PerformedProcedureID
	LEFT OUTER JOIN FC_Contrast_Sal FCSAL ON ES.PerformedProcedureID = FCSAL.PerformedProcedureID
	LEFT OUTER JOIN FC_Contrast_TEE FCTEE ON ES.PerformedProcedureID = FCTEE.PerformedProcedureID
  LEFT OUTER JOIN FC_TricuspidRegurgitation FTR ON ES.PerformedProcedureID = FTR.PerformedProcedureID
  LEFT OUTER JOIN FC_AorticStenosis_Severity FASS ON ES.PerformedProcedureID = FASS.PerformedProcedureID
  LEFT OUTER JOIN Study_Measures SM ON ES.PerformedProcedureID = SM.PerformedProcedureID

WHERE ES.[ProcedureStartDate] BETWEEN '20230101' AND GETDATE()
	AND ES.[ProcedureStatus] = 'Final'
	AND ES.InstitutionID in ('205','1') --205 --PEDS --1 (1 is for Adults)
	AND ES.PrimaryStudyFlag = 1

