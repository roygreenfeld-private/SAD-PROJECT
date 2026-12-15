# Class diagram · תרשים מחלקות

מקור: `PartB_Group15.pdf`, סעיף 7 (עמ' 85–93). המודל תומלל מארבעת התרשימים בעמ' 88–91 (תרשים-על ושלושה תרשימי תחום) ומוזג למודל אחד: כל מחלקה מופיעה פעם אחת.

**היקף המודל:** 10 מחלקות, 7 enums ו-17 קשרים. אין מערכות חיצוניות, הורשה או מחלקת קשר. יש הרכבה אחת (ReportVersion ◆ ProductionReport). התרשימים לא כוללים מתודות.

תרשים אחד אינו נכנס בעמוד לאורך בצורה קריאה, ולכן המודל מוצג בארבעה תרשימים:

| תרשים | עמוד | תחום | מחלקות |
|---|---|---|---|
| Diagram 1 | 88 | תרשים-על (שמות בלבד) | כל 10 המחלקות, כל 7 ה-enums וכל 17 הקשרים |
| Diagram 2 | 89 | Import & Production Reports (FR-1, FR-6 עד FR-9, FR-11) | ImportFile, WorkOrder, PlantType, ProductionReport, ReportVersion, Worker |
| Diagram 3 | 90 | Checks & Exceptions (FR-2 עד FR-5, FR-10) | CheckRun, Exception |
| Diagram 4 | 91 | Thresholds & Access (FR-14, FR-15) | Threshold, User |

דוחות הניהול (FR-12 ו-FR-13) קוראים נתונים מכל התחומים, ולכן אינם מקבלים תרשים משלהם.

**מקרא (כפי שמופיע בתרשימים):** `[0..1]` = אופציונלית · `/` בתחילת שם = מחושבת · `[*]` = אוסף ערכים · `{unique}` ו-`{>= 0}` = אילוצי שדה. תכונה בלי `[0..1]` היא חובה.

---

## 1. Classes (10)

### WorkOrder (פק"ע) · Diagram 2

| Attribute | Type | Constraint / multiplicity |
|---|---|---|
| workOrderNumber | String | {unique} |
| strainName | String | |
| plannedQuantity | Integer | {> 0} |
| location | String | [0..1] |
| status | WorkOrderStatus | |
| /currentStage | ProductionStage | computed |
| /totalDefects | Integer | computed |
| /expectedQuantity | Integer | computed |

### PlantType (סוג צמח) · Diagram 2

| Attribute | Type | Constraint / multiplicity |
|---|---|---|
| name | String | {unique} |

### ProductionReport (דיווח ייצור) · Diagram 2

| Attribute | Type | Constraint / multiplicity |
|---|---|---|
| reportId | String | {unique} |
| stage | ProductionStage | |
| reportDate | Date | |
| startTime | Time | [0..1] |
| endTime | Time | [0..1] |
| goodQuantity | Integer | {>= 0} |
| defectQuantity | Integer | {>= 0} |
| defectReason | String | [0..1] |

### ReportVersion (גרסת דיווח) · Diagram 2

| Attribute | Type | Constraint / multiplicity |
|---|---|---|
| versionNumber | Integer | {>= 1} |
| stage | ProductionStage | |
| reportDate | Date | |
| startTime | Time | [0..1] |
| endTime | Time | [0..1] |
| goodQuantity | Integer | |
| defectQuantity | Integer | |
| /changedFields | String | [*], computed |

### ImportFile (ייבוא קובץ) · Diagram 2

| Attribute | Type | Constraint / multiplicity |
|---|---|---|
| fileName | String | |
| importedAt | DateTime | |
| correctedRowsCount | Integer | {>= 0} |
| identicalRowsCount | Integer | {>= 0} |
| rejectedRowsCount | Integer | {>= 0} |
| errorDetails | String | [0..1] |
| status | ImportStatus | |
| /reportsFrom | Date | computed |
| /reportsTo | Date | computed |

הערה בתרשים: errorDetails holds one text per import (row and reason of each rejected row).

### Worker (עובד) · Diagram 2

| Attribute | Type | Constraint / multiplicity |
|---|---|---|
| deviceId | String | {unique} |
| workerName | String | [0..1] |

### CheckRun (הרצת בדיקה) · Diagram 3

| Attribute | Type | Constraint / multiplicity |
|---|---|---|
| runAt | DateTime | |
| fromDate | Date | |
| toDate | Date | |
| checkedReportsCount | Integer | {>= 0} |

הערה בתרשים: CheckRun: fromDate <= toDate.

### Exception (חריגה) · Diagram 3

| Attribute | Type | Constraint / multiplicity |
|---|---|---|
| gapDescription | String | |
| detectedAt | DateTime | |
| status | ExceptionStatus | |
| negligibleReason | String | [0..1] |
| closedAt | DateTime | [0..1] |
| /handlingTime | Integer | [0..1], computed |

הערה בתרשים: Exception: negligibleReason is required when status = Negligible.

### Threshold (סף חריגה) · Diagram 4

| Attribute | Type | Constraint / multiplicity |
|---|---|---|
| checkType | CheckType | |
| thresholdValue | Decimal | [0..1] |
| stage | ProductionStage | [0..1] |
| effectiveFrom | DateTime | |
| note | String | [0..1] |
| status | ActiveStatus | |

הערה בתרשים: Threshold: thresholdValue is required for QuantityGap, MaxDuration, MinDuration (not for StageSkip). An empty stage means all stages.

### User (משתמש) · Diagram 4

| Attribute | Type | Constraint / multiplicity |
|---|---|---|
| fullName | String | |
| username | String | {unique} |
| password | String | |
| role | UserRole | |
| isSystemAdmin | Boolean | |
| email | String | {unique} |
| status | ActiveStatus | |

---

## 2. Enumerations (7)

| Enumeration | Values | Used by | Diagram |
|---|---|---|---|
| ProductionStage | Cutting, Transfer, Planting, Spacing, ReadyForSale | WorkOrder./currentStage, ProductionReport.stage, ReportVersion.stage, Threshold.stage | 2 and 4 |
| WorkOrderStatus | Open, Closed | WorkOrder.status | 2 |
| ImportStatus | Completed, Failed | ImportFile.status | 2 |
| ExceptionStatus | Open, Fixed, Negligible | Exception.status | 3 |
| CheckType | QuantityGap, StageSkip, MaxDuration, MinDuration | Threshold.checkType | 4 |
| ActiveStatus | Active, Inactive | Threshold.status, User.status | 4 |
| UserRole | CEO, OperationsManager, PlanningController | User.role | 4 |

ה-enums מצוירים בתיבות מקווקוות שאינן מחוברות בקו לאף מחלקה. ProductionStage מפורט פעמיים, בתרשים 2 ובתרשים 4.

---

## 3. Relationships (17)

הריבוי כתוב ליד המחלקה שהוא מתאר: "[ריבוי] ClassA — ClassB [ריבוי]" אומר כמה מופעים של כל מחלקה משתתפים בקשר. כל הקשרים הם אסוציאציות פשוטות, חוץ מהרכבה אחת (מס' 5). אין חיצים, הורשה או מחלקת קשר.

| # | ClassA | Mult. at A | Role name | Mult. at B | ClassB | Kind | Drawn in |
|---|---|---|---|---|---|---|---|
| 1 | WorkOrder | 1..* | | 1 | PlantType | association | Diagram 2 |
| 2 | WorkOrder | 1 | | 1..* | ProductionReport | association | Diagram 2 |
| 3 | ProductionReport | 0..* | firstImport | 1 | ImportFile | association | Diagram 2 |
| 4 | ProductionReport | 0..* | lastImport | 1 | ImportFile | association | Diagram 2 |
| 5 | ProductionReport | 1 | | 0..* | ReportVersion | composition (◆ at ProductionReport) | Diagram 2 |
| 6 | Worker | 1 | | 1..* | ProductionReport | association | Diagram 2 |
| 7 | ImportFile | 1 | | 0..* | ReportVersion | association | Diagram 2 |
| 8 | Worker | 1 | | 0..* | ReportVersion | association | Diagram 2 |
| 9 | User | 1 | importedBy | 0..* | ImportFile | association | Diagram 2 |
| 10 | ProductionReport | 1 | | 0..* | Exception | association | Diagram 3 |
| 11 | Threshold | 1 | | 0..* | Exception | association | Diagram 3 |
| 12 | User | 0..1 | markedBy | 0..* | Exception | association | Diagram 3 |
| 13 | CheckRun | 1 | detectedIn | 0..* | Exception | association | Diagram 3 |
| 14 | CheckRun | 0..1 | closedIn | 0..* | Exception | association | Diagram 3 |
| 15 | User | 1 | runBy | 0..* | CheckRun | association | Diagram 3 |
| 16 | PlantType | 0..1 | | 0..* | Threshold | association | Diagram 4 |
| 17 | User | 1 | updatedBy | 0..* | Threshold | association | Diagram 4 |

**Association classes:** none. **Inheritance:** none. **Compositions:** one (ProductionReport ◆ ReportVersion, row 5).

---

## 4. היקף ומוסכמות קריאה (סעיפים 7.2 ו-7.3)

התרשים נבנה ב-sad-mcp. קבצי המקור מצורפים להגשה: MeiAmi_class_diagram.xmi (לייבוא ל-Visual Paradigm).

התרשים מתאר את המערכת כולה: 15 הדרישות הפונקציונליות מחלק א' (FR-1 עד FR-15), כולל ניהול הספים והמשתמשים. בחלק א' אין דרישה שסומנה Won't, ולכן אין דרישה שנשארה מחוץ להיקף. מחוץ לתרשים נשארים רק הנושאים שסעיף 1.5 בחלק א' מוציא מגבולות המערכת: תמלוגים (T1–T10, R1, R2, R3, R5), פק"ע שלא דווחה (P4), מיקום (P5, P6) ומסופון (P12). אין להם ישות במילון הנתונים, ולכן הם אינם מופיעים בטבלה שלמטה.

מילון הנתונים (סעיף 3.1) כולל 11 ישויות. כולן מיוצגות בתרשים: 10 כמחלקות, ואחת כ-enum.

### ישויות ממילון הנתונים שאינן מיוצגות בתרשים כמחלקה

| הישות | הייצוג בתרשים | הנימוק |
|---|---|---|
| שלב ייצור (ProductionStage) | enum | הרשימה סגורה וקבועה, אף משתמש אינו עורך אותה, והקוד מתפצל לפי הסדר שלה. המספר הסידורי של השלב הוא סדר הערכים ולא נתון נפרד. |

ישויות שאינן מיוצגות בתרשים בכלל: אין.

### מוסכמות קריאה

- כל התרשים באנגלית. מחלקות בתיבות כחולות, ו-enums בתיבות מקווקוות שאינן מחוברות בקו לאף מחלקה.
- בתרשימי התחום מחלקה שמפורטת בתחום אחר מופיעה בתיבה בהירה עם הכיתוב (→ Diagram N), שמציין באיזה תרשים היא מפורטת. כל קשר מצויר פעם אחת, בתרשים התחום שלו. ה-enum ProductionStage מפורט פעמיים, בתרשים 2 ובתרשים 4, כי שני התחומים משתמשים בו.
- הריבוי נכתב בשני קצות כל קשר, ליד המחלקה שהוא מתאר. למשל 1..* ליד ProductionReport אומר שלכל פק"ע יש לפחות דיווח אחד.
- שם תפקיד כתוב בנטוי בקשרים שיש בהם יותר מקשר אחד בין אותן שתי מחלקות (firstImport ו-lastImport, detectedIn ו-closedIn), ובקשרים אל User (updatedBy, importedBy, runBy, markedBy).
- ◆ מסמן הרכבה: ProductionReport ◆ ReportVersion.
- {unique} ו-{>= 0} הם אילוצי שדה.
- תכונה שכתוב לידה [0..1] היא אופציונלית (יכולה להישאר ריקה). תכונה בלי הסימון היא חובה. תנאים שהסימון אינו מבטא מפורטים בהערות בתחתית התרשים.
- תכונה ששמה מתחיל ב-/ היא תכונה מחושבת: היא נגזרת מנתונים אחרים, ואינה מוזנת ואינה נשמרת (למשל /totalDefects). הסימון [*] אחרי הטיפוס מציין אוסף ערכים.

---

## 5. הסברים והנחות (סעיף 7.4)

הסעיף מסביר את הבחירות בתרשים. סעיפי המשנה הראשונים עוסקים במבנים שמופיעים בתרשים, ואחריהם החלטות מידול נוספות והנחות.

### מחלקה מתווכת

ProductionReport היא מחלקה מתווכת בין WorkOrder ל-Worker. היא מחליפה קשר רבים-לרבים: פק"ע מדווחת בידי כמה עובדים, ועובד מדווח על פק"עות רבות. כל דיווח שייך לפק"ע אחת ולעובד אחד (ריבוי 1 בצד שלהם), ולכל פק"ע ולכל עובד יש לפחות דיווח אחד (1..* בצד הדיווח). אותו צמד של פק"ע ועובד חוזר בהרבה דיווחים, בשלבים ובימים שונים, ולכל דיווח יש מזהה, שלב, תאריך, כמויות וגרסאות משלו (3.1.3). לכן הצמד אינו מזהה את המופע, והיא מחלקה מתווכת ולא מחלקת קשר.

### הרכבה ReportVersion ◆ ProductionReport

מתקיימים שני תנאי ההרכבה:

- תלות קיומית: גרסה היא תמונת מצב קודמת של דיווח מסוים, ואין לה משמעות בלעדיו (3.1.4, BR-1).
- בעלים אחד: כל גרסה שייכת לדיווח אחד בלבד. הקשרים של הגרסה אל ImportFile ואל Worker הם קשרים רגילים, כי הייבוא והעובד קיימים בפני עצמם ואינם בבעלות הגרסה.

הריבוי 0..* בצד הגרסאות: גרסה נוצרת רק בתיקון (FR-1.3), ולדיווח שלא תוקן אין גרסאות.

### מבנים שאינם בתרשים

- **הורשה: אין.** ל-User יש תפקיד אחד מתוך רשימה סגורה (UserRole), ולכל התפקידים אותן תכונות ואותם קשרים. ההבדל ביניהם הוא הרשאות בלבד (BR-9), ולכן התפקיד הוא enum ולא תת-מחלקה.
- **מחלקת קשר: אין.** הקשר היחיד שמחליף רבים-לרבים (פק"ע ועובד) מתווך במחלקה ProductionReport, ובשאר הקשרים אין נתון ששייך לזוג בלבד.
- **מערכת חיצונית: אין.** Priority אינה מערכת חיצונית בתרשים: המערכת אינה קוראת לה ואינה כותבת אליה (1.5, 5.1). אחראית התפ"י מייצאת ממנה קובץ, המערכת קולטת אותו, וכל ייבוא נשמר כמחלקה ImportFile. מערכת חיצונית בתרשים היא שירות שהמערכת פונה אליו בזמן ריצה, ובחלק א' אין דרישה ששולחת דוא"ל או פונה לשירות חיצוני אחר.

### החלטות מידול נוספות

- PlantType היא מחלקה ולא enum: סוג צמח חדש נוסף בייבוא (FR-1.2) ומשמש להגדרת ספים (FR-14), בלי שינוי קוד.
- ProductionStage הוא enum ולא מחלקה: חמשת השלבים קבועים בפרוטוקול הגידול, אף משתמש אינו עורך אותם, והקוד מתפצל לפיהם. הסדר הכרונולוגי של התהליך הוא סדר הערכים.
- ActiveStatus הוא enum אחד המשותף ל-Threshold ול-User, כי בשניהם אותם ערכים: פעיל ולא-פעיל.
- WorkOrderStatus הוא enum נפרד מ-ActiveStatus: הערכים שלו (פתוחה וסגורה) והמשמעות שלו שונים, והוא שייך לפק"ע בלבד.
- בין ImportFile ל-ProductionReport יש שני קשרים, ולכן הם מסומנים בשמות תפקיד: firstImport הוא הייבוא שיצר את הדיווח, ו-lastImport הוא הייבוא של הערכים הנוכחיים. כך גם בין CheckRun ל-Exception: detectedIn הוא ההרצה שזיהתה את החריגה, ו-closedIn הוא ההרצה שסגרה אותה.

### הנחות

1. מזהים: שדות "מזהה ... מוקצה אוטומטית" (ייבוא, סוג צמח, סף, הרצה, חריגה, משתמש) אינם תכונות, כי זהות האובייקט מובלעת. שדות "הפניה לישות" מיוצגים בקשר ולא בתכונה. נשארו מספרים שמגיעים מ-Priority או שהמשתמשים עובדים איתם: מספר פק"ע (workOrderNumber), מזהה דיווח (reportId), מזהה מכשיר (deviceId) ושם משתמש (username).

   *(הפסקה הבאה ללא מספר במקור; המספר חסר גם בעמוד עצמו.)*

   שדות מחושבים מסומנים בתרשים בקידומת / ואינם נשמרים: שלב נוכחי, סך פסולים וכמות צפויה של פק"ע (BR-3), שדות ששונו בגרסת דיווח, זמן הטיפול בחריגה וטווח תאריכי הדיווחים בייבוא (/reportsFrom ו-/reportsTo). אלה השדות שמילון הנתונים (3.1) מסמן "מחושב". גרסה נוכחית ומוני השורות החדשות, החריגות החדשות והחריגות שתוקנו אינם בתרשים, כי כל אחד נגזר מנתונים שכבר בתרשים, והוא ייכתב כפעולה בחלק ג'. נשארו כתכונות שלושה מוני ייבוא (שתוקנו, זהות, נדחו) ומספר הדיווחים שנבדקו בהרצה, כי אי אפשר לשחזר אותם מקשרים: לשורה זהה או נדחית לא נוצר אובייקט (FR-1.4, FR-2.5). סטטוס הפק"ע אינו מחושב: בחלק א' המתוקן (3.1.2) הוא נשמר ב-WorkOrder.status ומתעדכן בהרצת בדיקה (FR-2.8, BR-8), כי פק"ע שנסגרה בהרצה קודמת אינה נבדקת שוב, ונתון כזה אי אפשר לשחזר מהדיווחים. השינוי לעומת חלק א' שהוגש מפורט ב-7.1.
3. ProductionReport מחזיק את הערכים הנוכחיים של הדיווח, ו-ReportVersion מחזיק את הערכים הקודמים כפי שהיו (BR-1). לכן אין כפילות, ואי אפשר לחשב אחד מהשני. מאותה סיבה נשארו שני הקשרים firstImport ו-lastImport: הגרסאות מחזיקות ערכים קודמים בלבד.
4. פק"ע, סוג צמח ועובד נוצרים רק בייבוא (FR-1.2), ורק שם העובד מתווסף ידנית אחר כך (FR-11). לכן לכל פק"ע ולכל עובד יש לפחות דיווח אחד, ולכל סוג צמח יש לפחות פק"ע אחת (1..*).
5. פירוט השגיאות (errorDetails) הוא טקסט אחד לכל ייבוא, עם מספר השורה וסיבת הדחייה של כל שורה שנדחתה. הוא מוצג כמות שהוא בסיכום הייבוא (FR-1.5, UC-1), והמערכת אינה מסננת, ממיינת או סופרת לפיו, ולכן לא פורק למחלקה נפרדת. מספר השורות שנדחו נשמר בנפרד (FR-1.4).
6. חריגה נסגרת באחת משתי דרכים. אם תוקנה (BR-6), ההרצה שזיהתה את התיקון נשמרת ב-closedIn. אם סומנה זניחה (BR-7), המשתמש שסימן נשמר ב-markedBy והסיבה ב-negligibleReason. בחריגה פתוחה הערכים האלה ריקים.

   *(שתי הפסקאות הבאות ללא מספר במקור.)*

   בסף חריגה, סוג צמח ושלב הם אופציונליים: ריק פירושו כל סוגי הצמח או כל השלבים. הסף נבחר בנפרד לכל סוג בדיקה, לפי הקדימות: סוג צמח ושלב, סוג צמח, שלב, ואחרון הסף הכללי (BR-4). ערך הסף מסומן [0..1] כי הוא חובה רק לפער כמות ולמשך, מרבי או מינימלי (FR-14.1.2), ובהערה בתרשים. הוא אינו חובה בדילוג שלב. סוג הבדיקה MinDuration נוסף בחלק א' המתוקן (3.1.8), ופירוט השינוי ב-7.1.

   מנהל המערכת (isSystemAdmin) הוא סימון בוליאני נפרד מהתפקיד, כי אותו אדם יכול להיות גם מנהל התפעול והייצור וגם מנהל המערכת (1.5, BR-9, FR-15.3.1). לכן UserRole כולל רק את שלושת התפקידים העסקיים.

---

## 6. טבלת השינויים בחלק א' (סעיף 7.1)

הטבלה מפרטת כל שינוי שנעשה בחלק א' בעקבות המשוב על חלק א' ובעקבות בניית תרשים המחלקות: הסעיף שהשתנה, המזהה, מה שונה והסיבה. מזהים קיימים לא שונו; חוק עסקי ומקור חדשים קיבלו מזהה חדש (BR-10, S6).

| # | הסעיף בחלק א' | המזהה | מה שונה | הסיבה |
|---|---|---|---|---|
| 1 | 3.2 · 3.3 · 4.1 · 5.3 · 5.4 | FR-2.2 · FR-2.8 · BR-8 · US-3 · UC-2 | סגירת הפק"ע הועברה לסוף ההרצה, אחרי בדיקת הדיווחים (שלב 6 ב-UC-2, ושלבי הבדיקה הוזזו בהתאם). פק"ע שנסגרה בהרצה קודמת אינה נבדקת שוב, והנוסח "פתוחה" / "סגורה" הוחלף ב"שלא נסגרה בהרצה קודמת" / "שנסגרה בהרצה קודמת" | (משוב F1): דיווח "מוכנות למכירה" לא נבדק בכמות, כי הפק"ע נסגרה לפני הבדיקה, בסתירה ל-BR-3 ("בכל שלב") |
| 2 | 3.1.8 · 3.1.10 · 3.2 · 3.3 · 3.5 · 4.1 · 4.3 · 5.3 | סף חריגה · חריגה · FR-2.3 · FR-13.2 · BR-10 (חדש) · US-3 · US-18 · UC-2 · UC-12 · UC-13 | נוסף סוג בדיקה רביעי, "משך מינימלי"; נוסף חוק BR-10: משך ממוצע של פעולה מחושב רק על דיווחים בלי חריגת משך; FR-13.2 ו-UC-12 עודכנו בהתאם; נוספה שאלה פתוחה 3 על הערך ההתחלתי של המשך המינימלי | (משוב F2): P9 הבטיחה לסמן זמנים לא סבירים ולחשב ממוצע רק על דיווחים תקינים, אבל דיווח שהתחיל והסתיים באותה דקה נכנס לממוצע |
| 3 | נספח חדש בסוף המסמך | הצהרה על שימוש ב-AI (חדש) | נוסף נספח "הצהרה על שימוש ב-AI": הכלים, המטרה, אופן השילוב, ומה נבדק או שונה בידי הצוות | (משוב F4): המסמך מציין שהתרשימים נבנו ב-sad-mcp, אבל אין הצהרה על שימוש ב-AI |
| 4 | 1.3 · 1.4 · 1.6 | S6 (חדש) | טבלת הבעיות: נוסף מקור S6 (שיחה טלפונית עם המנכ"ל, 8.12.2026, לאחר הגשת חלק א', מראיין: שגיא) ומשפט המפנה אליו ב-1.3 וב-1.4; בעשר שורות עם סכומי שקלים נוספה ההפניה "אימות הערכות עלות (S6)". הסכומים לא שונו | (משוב F5): סכומי שקלים בטבלת הבעיות בלי מקור |
| 5 | 3.1.2 | פק"ע (כמות מתוכננת, סוג צמח) | נוסף מקור הנתונים: שני השדות נקלטים מעמודות בקובץ הייבוא | (משוב F11): לא צוין מאיפה נלקחים הכמות המתוכננת וסוג הצמח |
| 6 | 3.1.8 · 3.2 · 3.3 · 4.1 · 4.2 · 5.3 | ערך סף · FR-2.7 · FR-14.1.2 · BR-4 · US-3 · US-12 · UC-2 · UC-13 | הותר סף 0% לפער כמות ונקבעו טווחי ערך לכל סוג בדיקה; נקבע סדר קדימות מלא בין הספים (סוג צמח ושלב, סוג צמח, שלב, כללי); נקבעה ברירת מחדל: כשאין סף מתאים משתמשים בסף הכללי של אותו סוג בדיקה, ואם גם הוא לא הוגדר סוג הבדיקה לא נבדק | (משוב F13): סף 0 נדחה אף ש-US-12 נשען עליו, הקדימות בין הספים לא הייתה מלאה, ולא הוגדר מה קורה כשאין סף מתאים |
| 7 | 3.1.2 | פק"ע (סטטוס) | הסטטוס הוגדר כשדה שנשמר, עם ברירת מחדל "פתוחה", ומתעדכן בהרצת בדיקה (FR-2.8) | (משוב F15): סטטוס הפק"ע הוגדר כמחושב, אבל FR-2.8 ו-UC-2 מסמנים פק"ע כסגורה, ולכן הוא חייב להישמר |

---

## 7. Dictionary vs. class diagram

כל ישויות המילון (סעיף 3.1) מופות למחלקה או ל-enum. מוצגים רק פערים בין המילון לתרשים; לא תוקן דבר.

לא נרשמו כפערים: (א) שדות "מזהה ... מוקצה אוטומטית", שהתרשים משמיט במכוון (הנחה 1 בסעיף 7.4); (ב) שדות "הפניה לישות", שמיוצגים בקשר ולא בתכונה (אותה הנחה); (ג) ערכי enum שהם תרגום לאנגלית של אותם ערכים במילון (למשל נעיצה = Cutting, פתוחה = Open, תוקנה = Fixed, זניחה = Negligible, פער כמות = QuantityGap).

| Dictionary entity | Class in the diagram | Mismatch |
|---|---|---|
| ייבוא קובץ (3.1.1) | ImportFile | **שדה רק במילון:** "שורות חדשות". במילון ארבעה מונים (חדשות / שתוקנו / זהות / שנדחו); בתרשים שלושה (correctedRowsCount, identicalRowsCount, rejectedRowsCount). הנחה 2 בסעיף 7.4 מסבירה שהמונה נגזר. |
| ייבוא קובץ (3.1.1) | ImportFile | **מבנה שונה:** "טווח תאריכי הדיווחים" במילון הוא שדה מחושב אחד (מתאריך–עד תאריך); בתרשים שני שדות מחושבים: /reportsFrom ו-/reportsTo. |
| פק"ע (3.1.2) | WorkOrder | אין פער. |
| דיווח ייצור (3.1.3) | ProductionReport | **שדה רק במילון:** "גרסה נוכחית" (מספר שלם ≥ 1, אוטומטי, חובה). אינו בתרשים (הנחה 2 בסעיף 7.4). |
| גרסת דיווח (3.1.4) | ReportVersion | **אילוץ שונה:** במילון "מספר גרסה" הוא ייחודי בתוך הדיווח; בתרשים versionNumber מסומן {>= 1} בלבד, בלי {unique}. |
| שלב ייצור (3.1.5) | ProductionStage (enum) | **שדה רק במילון:** "מספר סידורי" (1–5). בתרשים אין תכונה כזו: הסדר הוא סדר הערכים (סעיף 7.2). |
| סוג צמח (3.1.6) | PlantType | אין פער. |
| עובד (3.1.7) | Worker | אין פער. |
| סף חריגה (3.1.8) | Threshold | אין פער. |
| הרצת בדיקה (3.1.9) | CheckRun | **שדות רק במילון:** "חריגות חדשות" ו-"חריגות שתוקנו". בתרשים רק checkedReportsCount (הנחה 2 בסעיף 7.4). |
| הרצת בדיקה (3.1.9) | CheckRun | **מבנה שונה:** "טווח הבדיקה" במילון הוא שדה אחד (מאז ההרצה הקודמת, או מתאריך–עד תאריך); בתרשים שני שדות: fromDate ו-toDate. |
| חריגה (3.1.10) | Exception | **שדה רק במילון:** "פק"ע" (הפניה לפק"ע, חובה). ל-Exception אין קשר ישיר ל-WorkOrder; הקשר היחיד הוא ל-ProductionReport. |
| חריגה (3.1.10) | Exception | **שדה רק במילון:** "סוג בדיקה" (חובה, וחריגה אחת לכל דיווח וסוג בדיקה, FR-2.6). ל-Exception אין תכונת סוג בדיקה; הסוג מופיע רק ב-Threshold.checkType. |
| משתמש (3.1.11) | User | אין פער. |
