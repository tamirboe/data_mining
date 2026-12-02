/* =====================================================================
   בדיקות פער: שאילתת שיחות נכנסות מול הדשבורד
   תקופה: 01/11/2026 עד 30/11/2026 (חודש סגור, בלי השפעה של שעת הרצה)
   הדרך הכי נוחה: בדשבורד לסנן גם כן 1.11 עד 30.11 ולהשוות לכל בדיקה.

   רשימת התורים (48) מופיעה בכל בדיקה. אם משנים אותה, לשנות בכל המקומות:
   60256,60528,60709,60288,60568,60539,60370,60342,60207,60406,60520,60052,
   60514,60552,60294,60008,60828,60626,60486,60356,60250,60642,60582,60914,
   60584,60738,60432,60270,60398,60344,60612,60482,60538,60762,60075,60578,
   60272,60618,60337,60586,60580,60378,60022,60109,60261,60572,60574,60790
   ===================================================================== */


/* ---------------------------------------------------------------------
   בדיקה 0: השאילתה המקורית שלך, רק עם תאריכי נובמבר
   מה לעשות: לבנות ממנה Pivot לפי "מספר תור" כמו קודם ולהשוות לדשבורד.
   שים לב: "מספר תור" הוא dq.queue_code מ-LEFT JOIN. שורות שלא נמצאו
   בטבלת התורים יופיעו ב-Pivot עם תור ריק (blank).
   --------------------------------------------------------------------- */
SELECT
    EXTRACT(MONTH FROM I.Start_Date) AS "חודש",
    I.Start_Date AS "תאריך שיחה",
    DEP.Department_Code AS "מוקד",
    DEP.TeamLeader_Name AS "שם מנהל צוות",
    DEP.Net_User AS "יוזר נציג",
    DEP.Last_Name ||' '||DEP.First_Name AS "שם נציג",
    dq.queue_code AS "מספר תור",
    i.queue_name,
    COUNT(DISTINCT CASE WHEN I.Interaction_Type = 'INBOUND' AND (I.Interaction_Subtype = 'LEUMI' OR I.Interaction_Subtype IS NULL)
        THEN I.Connection_Id END) AS "כמות שיחות נכנסות",
    COUNT(DISTINCT CASE WHEN I.Interaction_Type = 'INBOUND' AND I.Interaction_Subtype = 'ASPIRE'
        THEN I.Connection_Id END) AS "כמות שיחות call-back",
    COUNT(DISTINCT CASE WHEN I.Interaction_Type = 'OUTBOUND' AND I.Interaction_Subtype = 'OCS'
        THEN I.Connection_Id END) AS "כמות שיחות יוצאות",
    COUNT(DISTINCT CASE WHEN I.Interaction_Type = 'INBOUND'
        THEN Application_Nbr END) AS " כמות בקשות משיחות נכנסות",
    COUNT(DISTINCT CASE WHEN I.Interaction_Type = 'OUTBOUND' AND I.Interaction_Subtype = 'OCS'
        THEN Application_Nbr END) AS " כמות בקשות משיחות יוצאות",
    COUNT(DISTINCT CASE WHEN I.Interaction_Type = 'INBOUND' AND I.Interaction_Subtype = 'ASPIRE'
        THEN Application_Nbr END) AS " כמות בקשות משיחות call-back",
    COUNT(DISTINCT CASE WHEN I.Interaction_Type = 'INBOUND'
        AND APP.Code_Status IN (71, 54, 76, 22, 24, 28, 52, 61, 700, 710, 505, 515, 64, 26)
        THEN Application_Nbr END) AS " כמות בקשות מאושרות משיחות נכנסות",
    COUNT(DISTINCT CASE WHEN I.Interaction_Type = 'OUTBOUND' AND I.Interaction_Subtype = 'OCS'
        AND APP.Code_Status IN (71, 54, 76, 22, 24, 28, 52, 61, 700, 710, 505, 515, 64, 26)
        THEN Application_Nbr END) AS " כמות בקשות מאושרות משיחות יוצאות",
    COUNT(DISTINCT CASE WHEN I.Interaction_Type = 'INBOUND' AND I.Interaction_Subtype = 'ASPIRE'
        AND APP.Code_Status IN (71, 54, 76, 22, 24, 28, 52, 61, 700, 710, 505, 515, 64, 26)
        THEN Application_Nbr END) AS " כמות בקשות מאושרות משיחות call-back"
FROM operational_prod.tdw0053_fact_cc_interactions AS Interaction
INNER JOIN operational_prod.tdw0053_fact_cc_interaction_queues AS I
    ON Interaction.interaction_id = I.interaction_id
LEFT JOIN operational_prod.tdw0053_dim_cc_queues AS dq
    ON I.queue_Code = dq.queue_code
   AND I.start_date BETWEEN dq.from_date AND COALESCE(dq.To_Date, DATE+10)
   AND dq.department_al = 6
   AND dq.department_code = 71
   AND dq.queue_type_id = 23
LEFT JOIN Operational_Prod.TDW0042_CustsDep_Codes_and_Names DEP
    ON DEP.Net_User = I.AGENT_USER_ID
   AND DEP.Department_Code IN (198,203,191,143,119,123,147,121,225)
LEFT JOIN VMDATA.R0525_APPLICATION_DETAILS APP
    ON I.AGENT_USER_ID = APP.Open_User
   AND I.Start_Date = APP.Application_Open_Date
   AND APP.Card_Holder_Id = I.Party_Id
WHERE I.Start_Date BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'
  AND Interaction.interaction_type = 'INBOUND'
  AND I.queue_code IN (60256,60528,60709,60288,60568,60539,60370,60342,60207,60406,60520,60052,
                       60514,60552,60294,60008,60828,60626,60486,60356,60250,60642,60582,60914,
                       60584,60738,60432,60270,60398,60344,60612,60482,60538,60762,60075,60578,
                       60272,60618,60337,60586,60580,60378,60022,60109,60261,60572,60574,60790)
GROUP BY 1,2,3,4,5,6,7,8;


/* ---------------------------------------------------------------------
   בדיקה 1: שאילתה בלוגיקת הדשבורד (שורה אחת לכל שיחה), לפי תור
   מה לבדוק: inbound_calls אמור להיות שווה לדשבורד.
   in_my_list = 0 אומר שהתור לא ברשימה שלך, אבל הדשבורד כן סופר אותו
   (בהרצה הקודמת הופיעו למשל 60730, 60716, 60722).
   --------------------------------------------------------------------- */
SELECT queue_code,
       CASE WHEN queue_code IN (60256,60528,60709,60288,60568,60539,60370,60342,60207,60406,60520,60052,
                                60514,60552,60294,60008,60828,60626,60486,60356,60250,60642,60582,60914,
                                60584,60738,60432,60270,60398,60344,60612,60482,60538,60762,60075,60578,
                                60272,60618,60337,60586,60580,60378,60022,60109,60261,60572,60574,60790)
            THEN 1 ELSE 0 END AS in_my_list,
       COUNT(DISTINCT interaction_id) AS inbound_calls,
       COUNT(DISTINCT CASE WHEN interaction_subtype = 'ASPIRE' THEN interaction_id END) AS aspire_calls,
       COUNT(DISTINCT CASE WHEN interaction_subtype IS NULL OR interaction_subtype = 'LEUMI' THEN interaction_id END) AS regular_calls
FROM (
    SELECT i.interaction_id, iq.queue_code, iq.interaction_subtype
    FROM operational_prod.tdw0053_fact_cc_interactions i
    JOIN operational_prod.tdw0053_fact_cc_interaction_queues iq
      ON i.interaction_id = iq.interaction_id
    JOIN operational_prod.tdw0053_dim_cc_queues dq
      ON iq.queue_code = dq.queue_code
     AND i.start_date BETWEEN dq.from_date AND COALESCE(dq.to_date, DATE+10)
     AND dq.department_al = 6
     AND dq.department_code = 71
     AND dq.queue_type_id = 23
    WHERE i.start_date BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'
      AND i.interaction_type = 'INBOUND'
    QUALIFY ROW_NUMBER() OVER (PARTITION BY i.interaction_id
            ORDER BY CASE WHEN TRIM(iq.result_reason) = 'ANSWEREDBYAGENT' THEN 1 ELSE 0 END DESC,
                     i.start_date_time ASC) = 1
) t
GROUP BY 1,2
ORDER BY 3 DESC;


/* ---------------------------------------------------------------------
   בדיקה 2: שיחות שעברו ביותר מתור אחד מהרשימה, לפי תור
   מה לבדוק: calls_in_multi_queues הוא כמה שיחות השאילתה שלך סופרת
   גם בתור הזה וגם בתור אחר. הדשבורד סופר כל אחת מהן רק בתור אחד.
   --------------------------------------------------------------------- */
SELECT iq.queue_code,
       COUNT(DISTINCT iq.interaction_id) AS calls,
       COUNT(DISTINCT CASE WHEN m.queues > 1 THEN iq.interaction_id END) AS calls_in_multi_queues
FROM operational_prod.tdw0053_fact_cc_interaction_queues iq
JOIN (
    SELECT interaction_id, COUNT(DISTINCT queue_code) AS queues
    FROM operational_prod.tdw0053_fact_cc_interaction_queues
    WHERE start_date BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'
      AND queue_code IN (60256,60528,60709,60288,60568,60539,60370,60342,60207,60406,60520,60052,
                         60514,60552,60294,60008,60828,60626,60486,60356,60250,60642,60582,60914,
                         60584,60738,60432,60270,60398,60344,60612,60482,60538,60762,60075,60578,
                         60272,60618,60337,60586,60580,60378,60022,60109,60261,60572,60574,60790)
    GROUP BY 1
) m ON iq.interaction_id = m.interaction_id
WHERE iq.start_date BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'
  AND iq.queue_code IN (60256,60528,60709,60288,60568,60539,60370,60342,60207,60406,60520,60052,
                        60514,60552,60294,60008,60828,60626,60486,60356,60250,60642,60582,60914,
                        60584,60738,60432,60270,60398,60344,60612,60482,60538,60762,60075,60578,
                        60272,60618,60337,60586,60580,60378,60022,60109,60261,60572,60574,60790)
GROUP BY 1
ORDER BY 2 DESC;


/* ---------------------------------------------------------------------
   בדיקה 3: שורות מול שיחות מול חיבורים, לפי תור וסוג משנה
   מה לבדוק: אם total_rows גדול מ-interactions, לאותה שיחה יש כמה
   שורות באותו תור. אם connections שונה מ-interactions, ספירה לפי
   Connection_Id (בשאילתה שלך) שונה מספירה לפי interaction_id (בדשבורד).
   --------------------------------------------------------------------- */
SELECT iq.queue_code,
       iq.interaction_subtype,
       COUNT(*) AS total_rows,
       COUNT(DISTINCT iq.interaction_id) AS interactions,
       COUNT(DISTINCT iq.connection_id) AS connections,
       SUM(CASE WHEN iq.connection_id IS NULL THEN 1 ELSE 0 END) AS null_conn
FROM operational_prod.tdw0053_fact_cc_interaction_queues iq
JOIN operational_prod.tdw0053_fact_cc_interactions i
  ON i.interaction_id = iq.interaction_id
WHERE iq.start_date BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'
  AND i.interaction_type = 'INBOUND'
  AND iq.queue_code IN (60256,60528,60709,60288,60568,60539,60370,60342,60207,60406,60520,60052,
                        60514,60552,60294,60008,60828,60626,60486,60356,60250,60642,60582,60914,
                        60584,60738,60432,60270,60398,60344,60612,60482,60538,60762,60075,60578,
                        60272,60618,60337,60586,60580,60378,60022,60109,60261,60572,60574,60790)
GROUP BY 1,2
ORDER BY 1,2;


/* ---------------------------------------------------------------------
   בדיקה 4: כמה הקיבוץ שלך מנפח את הספירה
   השאילתה שלך סופרת ייחודיים בתוך כל קבוצה (תאריך × נציג × תור וכו'),
   וה-Pivot מחבר את הקבוצות. כאן משווים בין:
     pivot_like    = הסכום כמו ב-Pivot
     true_distinct = ספירה ייחודית אמיתית לכל תור
   ההפרש הוא שיחות שנספרו ביותר מקבוצה אחת (כמה נציגים, כמה ימים וכו').
   --------------------------------------------------------------------- */
SELECT g.queue_code,
       SUM(g.calls) AS pivot_like,
       MAX(d.true_distinct) AS true_distinct,
       SUM(g.calls) - MAX(d.true_distinct) AS inflation
FROM (
    SELECT I.Start_Date, I.AGENT_USER_ID, I.queue_code, I.queue_name,
           COUNT(DISTINCT I.Connection_Id) AS calls
    FROM operational_prod.tdw0053_fact_cc_interactions Interaction
    JOIN operational_prod.tdw0053_fact_cc_interaction_queues I
      ON Interaction.interaction_id = I.interaction_id
    WHERE I.Start_Date BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'
      AND Interaction.interaction_type = 'INBOUND'
      AND I.Interaction_Type = 'INBOUND'
      AND (I.Interaction_Subtype = 'LEUMI' OR I.Interaction_Subtype IS NULL)
      AND I.queue_code IN (60256,60528,60709,60288,60568,60539,60370,60342,60207,60406,60520,60052,
                           60514,60552,60294,60008,60828,60626,60486,60356,60250,60642,60582,60914,
                           60584,60738,60432,60270,60398,60344,60612,60482,60538,60762,60075,60578,
                           60272,60618,60337,60586,60580,60378,60022,60109,60261,60572,60574,60790)
    GROUP BY 1,2,3,4
) g
JOIN (
    SELECT I.queue_code, COUNT(DISTINCT I.Connection_Id) AS true_distinct
    FROM operational_prod.tdw0053_fact_cc_interactions Interaction
    JOIN operational_prod.tdw0053_fact_cc_interaction_queues I
      ON Interaction.interaction_id = I.interaction_id
    WHERE I.Start_Date BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'
      AND Interaction.interaction_type = 'INBOUND'
      AND I.Interaction_Type = 'INBOUND'
      AND (I.Interaction_Subtype = 'LEUMI' OR I.Interaction_Subtype IS NULL)
      AND I.queue_code IN (60256,60528,60709,60288,60568,60539,60370,60342,60207,60406,60520,60052,
                           60514,60552,60294,60008,60828,60626,60486,60356,60250,60642,60582,60914,
                           60584,60738,60432,60270,60398,60344,60612,60482,60538,60762,60075,60578,
                           60272,60618,60337,60586,60580,60378,60022,60109,60261,60572,60574,60790)
    GROUP BY 1
) d ON g.queue_code = d.queue_code
GROUP BY 1
ORDER BY 4 DESC;


/* ---------------------------------------------------------------------
   בדיקה 5: שורות שנופלות בסינון טבלת התורים (dim_cc_queues)
   השאילתה שלך עושה LEFT JOIN לטבלת התורים, והדשבורד עושה INNER JOIN.
   no_dim_match = שורות שהדשבורד לא סופר בכלל. בשאילתה שלך הן מופיעות
   ב-Pivot עם "מספר תור" ריק.
   --------------------------------------------------------------------- */
SELECT iq.queue_code,
       COUNT(DISTINCT iq.interaction_id) AS calls,
       COUNT(DISTINCT CASE WHEN dq.queue_code IS NULL THEN iq.interaction_id END) AS no_dim_match
FROM operational_prod.tdw0053_fact_cc_interaction_queues iq
JOIN operational_prod.tdw0053_fact_cc_interactions i
  ON i.interaction_id = iq.interaction_id
LEFT JOIN operational_prod.tdw0053_dim_cc_queues dq
  ON iq.queue_code = dq.queue_code
 AND i.start_date BETWEEN dq.from_date AND COALESCE(dq.to_date, DATE+10)
 AND dq.department_al = 6
 AND dq.department_code = 71
 AND dq.queue_type_id = 23
WHERE iq.start_date BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'
  AND i.interaction_type = 'INBOUND'
  AND iq.queue_code IN (60256,60528,60709,60288,60568,60539,60370,60342,60207,60406,60520,60052,
                        60514,60552,60294,60008,60828,60626,60486,60356,60250,60642,60582,60914,
                        60584,60738,60432,60270,60398,60344,60612,60482,60538,60762,60075,60578,
                        60272,60618,60337,60586,60580,60378,60022,60109,60261,60572,60574,60790)
GROUP BY 1
ORDER BY 3 DESC;


/* ---------------------------------------------------------------------
   בדיקה 6: הבדלי תאריך בין טבלת השיחות לטבלת התורים
   השאילתה שלך מסננת לפי תאריך בטבלת התורים, והדשבורד לפי תאריך
   בטבלת השיחות. כאן סופרים שיחות שבהן שני התאריכים שונים, ושיחות
   שנכנסות לנובמבר רק לפי אחד מהם (קצוות החודש).
   --------------------------------------------------------------------- */
SELECT iq.queue_code,
       COUNT(DISTINCT CASE WHEN i.start_date <> iq.start_date THEN i.interaction_id END) AS diff_date,
       COUNT(DISTINCT CASE WHEN iq.start_date BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'
                            AND i.start_date NOT BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'
                           THEN i.interaction_id END) AS only_in_my_query,
       COUNT(DISTINCT CASE WHEN i.start_date BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'
                            AND iq.start_date NOT BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'
                           THEN i.interaction_id END) AS only_in_dashboard
FROM operational_prod.tdw0053_fact_cc_interactions i
JOIN operational_prod.tdw0053_fact_cc_interaction_queues iq
  ON i.interaction_id = iq.interaction_id
WHERE (i.start_date BETWEEN DATE '2026-10-31' AND DATE '2026-12-01'
    OR iq.start_date BETWEEN DATE '2026-10-31' AND DATE '2026-12-01')
  AND i.interaction_type = 'INBOUND'
  AND iq.queue_code IN (60256,60528,60709,60288,60568,60539,60370,60342,60207,60406,60520,60052,
                        60514,60552,60294,60008,60828,60626,60486,60356,60250,60642,60582,60914,
                        60584,60738,60432,60270,60398,60344,60612,60482,60538,60762,60075,60578,
                        60272,60618,60337,60586,60580,60378,60022,60109,60261,60572,60574,60790)
GROUP BY 1
HAVING diff_date > 0 OR only_in_my_query > 0 OR only_in_dashboard > 0
ORDER BY 1;


/* ---------------------------------------------------------------------
   בדיקה 7: לאיזה תור הדשבורד שייך כל שיחה שהשאילתה שלך סופרת
   my_queue   = התור שבו השאילתה שלך ספרה את השיחה
   dash_queue = התור שהדשבורד בחר לאותה שיחה (NULL = הדשבורד לא סופר אותה)
   שורות שבהן my_queue = dash_queue הן התאמה. כל השאר מסבירות את הפער.
   --------------------------------------------------------------------- */
SELECT a.queue_code AS my_queue,
       d.queue_code AS dash_queue,
       COUNT(DISTINCT a.interaction_id) AS calls
FROM (
    SELECT DISTINCT iq.interaction_id, iq.queue_code
    FROM operational_prod.tdw0053_fact_cc_interactions i
    JOIN operational_prod.tdw0053_fact_cc_interaction_queues iq
      ON i.interaction_id = iq.interaction_id
    WHERE iq.start_date BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'
      AND i.interaction_type = 'INBOUND'
      AND iq.interaction_type = 'INBOUND'
      AND (iq.interaction_subtype = 'LEUMI' OR iq.interaction_subtype IS NULL)
      AND iq.queue_code IN (60256,60528,60709,60288,60568,60539,60370,60342,60207,60406,60520,60052,
                            60514,60552,60294,60008,60828,60626,60486,60356,60250,60642,60582,60914,
                            60584,60738,60432,60270,60398,60344,60612,60482,60538,60762,60075,60578,
                            60272,60618,60337,60586,60580,60378,60022,60109,60261,60572,60574,60790)
) a
LEFT JOIN (
    SELECT i.interaction_id, iq.queue_code
    FROM operational_prod.tdw0053_fact_cc_interactions i
    JOIN operational_prod.tdw0053_fact_cc_interaction_queues iq
      ON i.interaction_id = iq.interaction_id
    JOIN operational_prod.tdw0053_dim_cc_queues dq
      ON iq.queue_code = dq.queue_code
     AND i.start_date BETWEEN dq.from_date AND COALESCE(dq.to_date, DATE+10)
     AND dq.department_al = 6
     AND dq.department_code = 71
     AND dq.queue_type_id = 23
    WHERE i.start_date BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'
      AND i.interaction_type = 'INBOUND'
    QUALIFY ROW_NUMBER() OVER (PARTITION BY i.interaction_id
            ORDER BY CASE WHEN TRIM(iq.result_reason) = 'ANSWEREDBYAGENT' THEN 1 ELSE 0 END DESC,
                     i.start_date_time ASC) = 1
) d ON a.interaction_id = d.interaction_id
WHERE d.queue_code IS NULL OR d.queue_code <> a.queue_code
GROUP BY 1,2
ORDER BY 3 DESC;


/* ---------------------------------------------------------------------
   בדיקה 8: פירוט יומי לפי תור (לוגיקת הדשבורד)
   מה לעשות: אם הפער מופיע רק בימים מסוימים, להשוות לדשבורד יום מול יום
   ולחפש תקלת טעינה או נתונים שנכנסו מאוחר.
   --------------------------------------------------------------------- */
SELECT start_date, queue_code, COUNT(DISTINCT interaction_id) AS inbound_calls
FROM (
    SELECT i.interaction_id, i.start_date, iq.queue_code
    FROM operational_prod.tdw0053_fact_cc_interactions i
    JOIN operational_prod.tdw0053_fact_cc_interaction_queues iq
      ON i.interaction_id = iq.interaction_id
    JOIN operational_prod.tdw0053_dim_cc_queues dq
      ON iq.queue_code = dq.queue_code
     AND i.start_date BETWEEN dq.from_date AND COALESCE(dq.to_date, DATE+10)
     AND dq.department_al = 6
     AND dq.department_code = 71
     AND dq.queue_type_id = 23
    WHERE i.start_date BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'
      AND i.interaction_type = 'INBOUND'
    QUALIFY ROW_NUMBER() OVER (PARTITION BY i.interaction_id
            ORDER BY CASE WHEN TRIM(iq.result_reason) = 'ANSWEREDBYAGENT' THEN 1 ELSE 0 END DESC,
                     i.start_date_time ASC) = 1
) t
GROUP BY 1,2
ORDER BY 1,2;


/* ---------------------------------------------------------------------
   בדיקה 9: נציגים שרשומים ביותר ממוקד אחד (לא תלוי בתאריך)
   בהרצה הקודמת יצא רק Net_User ריק, כלומר אין כפילות. נשאר כאן לשלמות.
   --------------------------------------------------------------------- */
SELECT Net_User, COUNT(*)
FROM Operational_Prod.TDW0042_CustsDep_Codes_and_Names
WHERE Department_Code IN (198,203,191,143,119,123,147,121,225)
GROUP BY 1
HAVING COUNT(*) > 1;
