/* =====================================================================
   שיחות נכנסות ובקשות, לפי נציג ותור, בלוגיקת הדשבורד
   ---------------------------------------------------------------------
   מה שונה מהשאילתה המקורית (לפי תוצאות הבדיקות על נובמבר 2026):
   1. שורה אחת לכל שיחה (QUALIFY כמו בדשבורד): כל שיחה משויכת לתור אחד
      ולנציג אחד. כך אין ספירה כפולה בין תורים, ואין ניפוח כשמחברים
      קבוצות ב-Pivot (בדיקה 4: למשל 223+ ב-60709 ו-84+ ב-60539).
   2. "שיחות נכנסות" כוללות גם call-back (ASPIRE), כמו בדשבורד.
      יש גם עמודות נפרדות לשיחות רגילות ולשיחות call-back.
   3. סינון רשימת התורים נעשה רק אחרי שנבחרה שורה לכל שיחה. כך שיוך
      השיחה לתור זהה לדשבורד.
   4. הוסרו עמודות השיחות היוצאות (OCS). השאילתה המקורית סיננה
      interaction_type = 'INBOUND', כך שלא נספרו בהן שיחות יוצאות.

   מה נבדק ונשלל: Connection_Id מול interaction_id (זהים), ערכים ריקים,
   סינון טבלת התורים, הבדלי תאריכים, נציג שרשום ביותר ממוקד אחד.

   תקופה: נובמבר 2026. לחודש הנוכחי עד אתמול, להחליף את שורת התאריך ב:
       WHERE i.start_date BETWEEN TRUNC(CURRENT_DATE,'MM') AND CURRENT_DATE - 1
   ===================================================================== */

SELECT
    EXTRACT(MONTH FROM b.start_date)                AS "חודש",
    b.start_date                                    AS "תאריך שיחה",
    DEP.Department_Code                             AS "מוקד",
    DEP.TeamLeader_Name                             AS "שם מנהל צוות",
    DEP.Net_User                                    AS "יוזר נציג",
    DEP.Last_Name || ' ' || DEP.First_Name          AS "שם נציג",
    b.queue_code                                    AS "מספר תור",
    b.queue_name                                    AS "שם תור",

    /* ---- שיחות ---- */
    COUNT(DISTINCT b.interaction_id)                AS "כמות שיחות נכנסות",
    COUNT(DISTINCT CASE WHEN b.interaction_subtype IS NULL OR b.interaction_subtype = 'LEUMI'
                        THEN b.interaction_id END)  AS "מתוכן שיחות רגילות",
    COUNT(DISTINCT CASE WHEN b.interaction_subtype = 'ASPIRE'
                        THEN b.interaction_id END)  AS "מתוכן שיחות call-back",

    /* ---- בקשות ---- */
    COUNT(DISTINCT APP.Application_Nbr)             AS "כמות בקשות משיחות נכנסות",
    COUNT(DISTINCT CASE WHEN b.interaction_subtype = 'ASPIRE'
                        THEN APP.Application_Nbr END) AS "כמות בקשות משיחות call-back",

    /* ---- בקשות מאושרות ---- */
    COUNT(DISTINCT CASE WHEN APP.Code_Status IN (71,54,76,22,24,28,52,61,700,710,505,515,64,26)
                        THEN APP.Application_Nbr END) AS "כמות בקשות מאושרות משיחות נכנסות",
    COUNT(DISTINCT CASE WHEN b.interaction_subtype = 'ASPIRE'
                         AND APP.Code_Status IN (71,54,76,22,24,28,52,61,700,710,505,515,64,26)
                        THEN APP.Application_Nbr END) AS "כמות בקשות מאושרות משיחות call-back"

FROM (
    /* שורה אחת לכל שיחה, באותה לוגיקה כמו בדשבורד */
    SELECT  i.interaction_id,
            i.start_date,
            iq.queue_code,
            iq.queue_name,
            iq.agent_user_id,
            iq.party_id,
            iq.interaction_subtype
    FROM operational_prod.tdw0053_fact_cc_interactions i
    JOIN operational_prod.tdw0053_fact_cc_interaction_queues iq
      ON i.interaction_id = iq.interaction_id
    JOIN operational_prod.tdw0053_dim_cc_queues dq
      ON iq.queue_code = dq.queue_code
     AND i.start_date BETWEEN dq.from_date AND COALESCE(dq.to_date, DATE + 10)
     AND dq.department_al   = 6
     AND dq.department_code = 71
     AND dq.queue_type_id   = 23
    WHERE i.start_date BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'
      AND i.interaction_type = 'INBOUND'
    QUALIFY ROW_NUMBER() OVER (PARTITION BY i.interaction_id
            ORDER BY CASE WHEN TRIM(iq.result_reason) = 'ANSWEREDBYAGENT' THEN 1 ELSE 0 END DESC,
                     i.start_date_time ASC) = 1
) b

LEFT JOIN Operational_Prod.TDW0042_CustsDep_Codes_and_Names DEP
       ON DEP.Net_User = b.agent_user_id
      AND DEP.Department_Code IN (198,203,191,143,119,123,147,121,225)

LEFT JOIN VMDATA.R0525_APPLICATION_DETAILS APP
       ON APP.Open_User             = b.agent_user_id
      AND APP.Application_Open_Date = b.start_date
      AND APP.Card_Holder_Id        = b.party_id

/* כל הכרטיסים בלי פליי קארד. מסננים רק אחרי שנבחרה שורה אחת לכל שיחה.
   שים לב: הדשבורד סופר גם את 60708 ואת 60730, שאינם ברשימה. */
WHERE b.queue_code IN (60256,60528,60709,60288,60568,60539,60370,60342,60207,60406,60520,60052,
                       60514,60552,60294,60008,60828,60626,60486,60356,60250,60642,60582,60914,
                       60584,60738,60432,60270,60398,60344,60612,60482,60538,60762,60075,60578,
                       60272,60618,60337,60586,60580,60378,60022,60109,60261,60572,60574,60790)

GROUP BY 1,2,3,4,5,6,7,8;


/* ---------------------------------------------------------------------
   בדיקת תקינות: סכום לפי תור. אמור להיות שווה ל-inbound_calls בבדיקה 1
   (בנובמבר למשל: 60256 = 12607, 60709 = 3545, 60528 = 3541,
   60288 = 2975, 60539 = 1170, 60207 = 607).
   --------------------------------------------------------------------- */
SELECT queue_code, COUNT(*) AS inbound_calls
FROM (
    SELECT i.interaction_id, iq.queue_code
    FROM operational_prod.tdw0053_fact_cc_interactions i
    JOIN operational_prod.tdw0053_fact_cc_interaction_queues iq
      ON i.interaction_id = iq.interaction_id
    JOIN operational_prod.tdw0053_dim_cc_queues dq
      ON iq.queue_code = dq.queue_code
     AND i.start_date BETWEEN dq.from_date AND COALESCE(dq.to_date, DATE + 10)
     AND dq.department_al   = 6
     AND dq.department_code = 71
     AND dq.queue_type_id   = 23
    WHERE i.start_date BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'
      AND i.interaction_type = 'INBOUND'
    QUALIFY ROW_NUMBER() OVER (PARTITION BY i.interaction_id
            ORDER BY CASE WHEN TRIM(iq.result_reason) = 'ANSWEREDBYAGENT' THEN 1 ELSE 0 END DESC,
                     i.start_date_time ASC) = 1
) b
WHERE b.queue_code IN (60256,60528,60709,60288,60568,60539,60370,60342,60207,60406,60520,60052,
                       60514,60552,60294,60008,60828,60626,60486,60356,60250,60642,60582,60914,
                       60584,60738,60432,60270,60398,60344,60612,60482,60538,60762,60075,60578,
                       60272,60618,60337,60586,60580,60378,60022,60109,60261,60572,60574,60790)
GROUP BY 1
ORDER BY 2 DESC;
