<div dir="rtl">

# דוח פרויקט מסדי נתונים — שלב א׳

[חזרה לסיכום הפרויקט](../../README.md)
## מערכת ניהול כוח אדם ומשאבי אנוש למכללה (College Manpower & HR Management System)

**סוג המוסד:** מכללה אקדמית (College)  
**קורס:** בסיסי נתונים (מסדי נתונים)  
**שמות המגישים:** יואל יקותיאל, איתי בן עמי  
**מזהה פרויקט:** `DBProject_1532_8415`  
**סביבת עבודה טכנולוגית:** <span dir="ltr">PostgreSQL 17 / 16+, Docker Compose, pgAdmin 4, Python 3 (Faker), Mockaroo, Google AI Studio</span>  
**תאריך הגשה:** נובמבר 2026  

---

## תוכן עניינים (Table of Contents)

1. [שער ומבוא למערכת](#1-שער-ומבוא-למערכת)
2. [אפיון מסכים וממשק משתמש (UI Mockups)](#2-אפיון-מסכים-וממשק-משתמש-ui-mockups)
3. [תרשימי מבנה הנתונים (ERD ו־DSD)](#3-תרשימי-מבנה-הנתונים-erd-וdsd)
4. [החלטות תכנון ונרמול (Design Decisions & 3NF)](#4-החלטות-תכנון-ונרמול-design-decisions--3nf)
5. [מילון הנתונים ומבנה הטבלאות](#5-מילון-הנתונים-ומבנה-הטבלאות)
6. [אכלוס הנתונים בשלוש שיטות (Data Population)](#6-אכלוס-הנתונים-בשלוש-שיטות-data-population)
7. [גיבוי ושחזור בסיס הנתונים (Backup & Restore)](#7-גיבוי-ושחזור-בסיס-הנתונים-backup--restore)
8. [הוראות הרצה ובדיקה מלאה (Execution Guide)](#8-הוראות-הרצה-ובדיקה-מלאה-execution-guide)
9. [מיפוי קובצי הפרויקט בתיקייה](#9-מיפוי-קובצי-הפרויקט-בתיקייה)

---

## 1. שער ומבוא למערכת

מערכת **ניהול כוח אדם למכללה** נועדה לנהל בצורה מרכזית, מדויקת ומנורמלת את כלל הפעילות התפעולית והאקדמית הקשורה לעובדי המכללה. 

המערכת מטפלת בארבעה צירים מרכזיים:
1. **ניהול זהות ומבנה העובדים:** ריכוז פרטי עובדים כלליים, חלוקה ברורה בין סגל אקדמי (חוקרים, מרצים, ראשי מעבדות, מסלולי קביעות) לבין סגל מנהלי (מנהלה, רכש, תפעול, דרגי ניהול).
2. **מבנה ארגוני ומחלקתי:** ניהול מחלקות אקדמיות ומנהליות, מעקב תקציבי מחלקתי ושיוך עובדים למחלקת האם.
3. **יומני נוכחות ושעון עבודה:** תיעוד יומי מפורט של כניסות ויציאות עובדים, תוך אימות תקינות שעות, ימי עבודה בישראל ומניעת אנומליות של זמנים.
4. **פיתוח מקצועי והדרכות:** מעקב אחר קורסי בטיחות, הכשרות פדגוגיות (כגון שימוש ב־Generative AI בהוראה), סמינרים מקצועיים וכתיבת הצעות מחקר תחרותיות (ISF, Horizon).

---

## 2. אפיון מסכים וממשק משתמש (UI Mockups)

במסגרת תכנון המערכת והבנת צורכי המשתמש, אופיינו ארבעה מסכי מפתח באב־טיפוס אינטראקטיבי שנבנה באמצעות **Google AI Studio**:

### &rlm;Dashboard

לוח מחוונים ראשי למשאבי אנוש: התפלגות סגל, מדדי נוכחות ומעקב תקציבי.

<img src="../../screenshots/stage1/dashboard.png" alt="Dashboard" width="100%">

### &rlm;Departments

ניהול רשימת המחלקות, התקציב השנתי המוקצה ומספר אנשי הסגל המשויכים.

<img src="../../screenshots/stage1/department.png" alt="Departments" width="100%">

### &rlm;Staff Directory

מאגר עובדים המאפשר סינון לפי סגל אקדמי או מנהלי, והצגת פרטי שכר ותפקיד.

<img src="../../screenshots/stage1/staff.png" alt="Staff Directory" width="100%">

### &rlm;Attendance

שעון נוכחות ויומן מעקב לדיווחי כניסה ויציאה של עובדים.

<img src="../../screenshots/stage1/attendence.png" alt="Attendance" width="100%">

* **קישור לממשק החי ב־Google AI Studio:**  
  [פתיחת האפליקציה ב־Google AI Studio](https://ai.studio/apps/26c68d43-b8ed-48e8-93e4-edd17ac53a6a?fullscreenApplet=true)
* **קוד מקור של ה־Mockup:**  
  קוד הממשק (React + Vite + TypeScript) נשמר בתיקייה המקומית: [<span dir="ltr">`UI_mockUp/`</span>](UI_mockUp/).

---

## 3. תרשימי מבנה הנתונים (ERD ו־DSD)

### א. תרשים ישויות וקשרים (ERD — Entity Relationship Diagram)
התרשים מציג את שבע הישויות, מאפייניהן, קשרי ההיררכיה וההשתייכות, כולל התמחות הסגל וישות חלשה:

![ERD](ERD%26DSD/ERD_image.png)

*קובץ מקור הניתן לעריכה ב־ERDPlus:* [`ERD&DSD/ERD_College.erdplus`](ERD%26DSD/ERD_College.erdplus)

### ב. תרשים סכמה פיזית ומפתחות (DSD — Data Structure Diagram)
מציג את הטבלאות הפיזיות, שמות השדות, סוגי הנתונים המדויקים ב־PostgreSQL, מפתחות ראשיים (PK), מפתחות זרים (FK) ומפתחות מורכבים:

![DSD](ERD%26DSD/DSD_image.png)

*קובץ מקור הניתן לעריכה ב־ERDPlus:* [`ERD&DSD/DSD_College.erdplus`](ERD%26DSD/DSD_College.erdplus)

---

## 4. החלטות תכנון ונרמול (Design Decisions & 3NF)

### 1. מודל התמחות סגל (Supertype / Subtype Inheritance)
* **הבעיה:** לסגל אקדמי יש מאפיינים ייחודיים (תחום מחקר `ResearchField`, סטטוס קביעות `TenureStatus`), ואילו לסגל מנהלי יש מאפיינים שונים לחלוטין (מיקום משרד `OfficeNumber`, דרגת ניהול `ManagementLevel`). שמירת כל המאפיינים בטבלה יחידה הייתה גורמת לעמודות רבות המכילות `NULL` (אנטי־דפוס בבסיסי נתונים).
* **הפתרון:** יישום תבנית **Table-per-Type (TPT)**.
  - טבלת האב `Employee` מחזיקה את השדות המשותפים לכלל העובדים (`EmployeeID`, `FirstName`, `LastName`, `ID_Number`, `HireDate`, `BaseSalary`, `DepartmentID`, `EmployeeType`).
  - טבלאות הבן `AdministrativeStaff` ו־`AcademicStaff` מקושרות לטבלת האב באמצעות מפתח ראשי שהוא בו־זמנית מפתח זר (`EmployeeID`) עם אילוץ `ON DELETE CASCADE`.
  - תכנון זה שומר על עקרון האחריות היחידה ומאפשר אילוצי `NOT NULL` על שדות התמחות.

### 2. ישות חלשה לדיווחי נוכחות (Weak Entity)
* **הסבר:** רשומת נוכחות בטבלה `AttendanceRecord` אינה בעלת משמעות עצמאית ללא העובד שאליו היא שייכת (קיומה תלוי לחלוטין בעובד).
* **מפתח ראשי מורכב:** `(EmployeeID, RecordID)`. מספר הרשומה (`RecordID`) הוא מזהה פנימי/מבדיל (Discriminator) עבור אותו עובד, בעוד `EmployeeID` משמש כחלק מהמפתח הראשי וכמפתח זר ל־`Employee` עם תלות `ON DELETE CASCADE`.

### 3. קשר רבים־לרבים לקורסים והדרכות (M:N Junction Table)
* **הסבר:** עובד יכול להשתתף בקורסי הכשרה מרובים במהלך שנות עבודתו, וכל קורס מועבר למשתתפים רבים. יתרה מזאת, עובד עשוי לעבור ריענון לאותו קורס בשנים עוקבות.
* **מפתח ראשי מורכב:** `(EmployeeID, CourseID, CompletionDate)`. הכללת תאריך הסיום (`CompletionDate`) במפתח הראשי מאפשרת תיעוד של אותו עובד באותו קורס במועדי השלמה שונים.

### 4. עמידה בכללי נרמול (3NF)
* **&rlm;1NF:** כל העמודות מכילות ערכים אטומיים בלבד; אין רשימות מופרדות בפסיקים או קבוצות חוזרות.
* **2NF:** כל השדות שאינם חלק מהמפתח תלויים באופן מלא במפתח הראשי כולו (בטבלאות בעלות מפתח מורכב אין תלות חלקית).
* **3NF:** אין תלויות טרנזיטיביות בין שדות שאינם מפתחות (למשל, פרטי מחלקה ותקציבה שמורים אך ורק ב־`Department` ולא משוכפלים אצל העובד).

---

## 5. מילון הנתונים ומבנה הטבלאות

הסכמה כוללת 7 טבלאות מנורמלות:

| שם הטבלה | מהות הטבלה | מפתח ראשי (PK) | מפתחות זרים (FK) | אילוצים מרכזיים |
| --- | --- | --- | --- | --- |
| **Department** | מחלקות המכללה | `DepartmentID` | אין | `Budget >= 0`, `UNIQUE(DepartmentName)` |
| **TrainingCourse** | קטלוג קורסי הכשרה | `CourseID` | אין | `UNIQUE(CourseName)` |
| **Employee** | ישות־על לכלל עובדי המכללה | `EmployeeID` | `DepartmentID` -> Department | `LENGTH(ID_Number) = 9`, `BaseSalary >= 0`, `HireDate <= CURRENT_DATE` |
| **AdministrativeStaff** | תת־סוג: סגל מנהלי | `EmployeeID` | `EmployeeID` -> Employee | `ManagementLevel IN ('Entry', 'Junior', ...)` |
| **AcademicStaff** | תת־סוג: סגל אקדמי | `EmployeeID` | `EmployeeID` -> Employee | `TenureStatus IN ('Tenured', 'Tenure-Track', ...)` |
| **AttendanceRecord** | ישות חלשה: דיווחי נוכחות | `(EmployeeID, RecordID)` | `EmployeeID` -> Employee | `WorkDate <= CURRENT_DATE`, `ClockOutTime >= ClockInTime` |
| **Employee_Training** | טבלת קשר M:N: השלמת קורסים | `(EmployeeID, CourseID, CompletionDate)` | `EmployeeID` -> Employee<br>`CourseID` -> Course | `CompletionDate <= CURRENT_DATE` |

* **מילון נתונים מפורט ומלא:** ראו קובץ [`Data_Dictionary.md`](Data_Dictionary.md).
* **סקריפט יצירת הטבלאות:** ראו קובץ [`createTables.sql`](createTables.sql).
* **סקריפט מחיקת הטבלאות בסדר הפוך:** ראו קובץ [`dropTables.sql`](dropTables.sql).

---

## 6. אכלוס הנתונים בשלוש שיטות (Data Population)

על פי דרישות ההנחיות לשלב א׳, הנתונים נוצרו ואוכלסו ב־**3 שיטות שונות לחלוטין**, ובנוסף הורחבו לכמות מספקת (לפחות 500 בכל טבלה ולפחות 20,000 בשתיים מהן):

| שיטה 1: Python + Faker | שיטה 2: Mockaroo | שיטה 3: SQL ידני |
| --- | --- | --- |
| 20,000 רשומות `AttendanceRecord` | 500 רשומות `Employee` | 12 רשומות `Department` |
| 20,000 רשומות `Employee_Training` | 250 רשומות `AdministrativeStaff` | 18 רשומות `TrainingCourse` |
| | 250 רשומות `AcademicStaff` | |

### פירוט שלוש השיטות:
1. **שיטה 1 — תסריט Python וספריית Faker:**
   - קובץ: [`Programing/generate_data.py`](Programing/generate_data.py) -> יוצר את [`Programing/insertTables_Python.sql`](Programing/insertTables_Python.sql).
   - מייצר **20,000 רשומות** ל־`AttendanceRecord` (חלוקה לפי שבועות עבודה בישראל ראשון־חמישי, שעות עבודה הגיוניות) ו־**20,000 רשומות** ל־`Employee_Training`.
2. **שיטה 2 — מחולל Mockaroo:**
   - תיקייה: [<span dir="ltr">`mockarooFiles/`</span>](mockarooFiles/) (כולל קובץ הסכמות [`mockaroo_schemas.json`](mockarooFiles/mockaroo_schemas.json) והוראות ב־[`mockaroo_instructions.md`](mockarooFiles/mockaroo_instructions.md)).
   - מייצר **500 עובדים** ב־`Employee`, **250 רשומות** ב־`AdministrativeStaff` ו־**250 רשומות** ב־`AcademicStaff`.
3. **שיטה 3 — פקודות SQL ישירות (ידניות):**
   - קובץ: [`DataImportFiles/insertTables_Manual.sql`](DataImportFiles/insertTables_Manual.sql).
   - מייצר **12 מחלקות ריאליסטיות** של המכללה ו־**18 קורסי הדרכה** פדגוגיים ותעשייתיים.
4. **השלמה כמותית מלאה:**
   - קובץ [`insertTables_Extra.sql`](insertTables_Extra.sql) משלים את יתרת השורות הנדרשות בטבלאות התשתית לכדי לפחות 500 שורות.
   - קובץ [`insertTables.sql`](insertTables.sql) הוא הקובץ המאוחד המכיל את כלל הפקודות.

### צילומי מסך מהרצת שלוש שיטות האכלוס:

#### שיטה 1 — Python ו־Faker

<img src="../../screenshots/stage1/python_population.png" alt="הרצת אכלוס Python" width="100%">

#### שיטה 2 — Mockaroo

<img src="../../screenshots/stage1/mockaroo_population.png" alt="הרצת אכלוס Mockaroo" width="100%">

#### שיטה 3 — SQL ידני

<img src="../../screenshots/stage1/manual_population.png" alt="הרצת אכלוס SQL ידני" width="100%">

### ספירת שורות סופית במסד הנתונים (בדיקת audit.sql):

| שם הטבלה | דרישת מינימום | כמות בפועל | סטטוס |
| --- | --- | --- | :---: |
| `Department` | לפחות 500 | **500** | מאוכלס ותקין |
| `TrainingCourse` | לפחות 500 | **500** | מאוכלס ותקין |
| `Employee` | לפחות 500 | **1,000** | מאוכלס ותקין |
| `AdministrativeStaff` | לפחות 500 | **500** | מאוכלס ותקין |
| `AcademicStaff` | לפחות 500 | **500** | מאוכלס ותקין |
| `AttendanceRecord` | לפחות 20,000 | **20,000** | מאוכלס ותקין |
| `Employee_Training` | לפחות 20,000 | **20,000** | מאוכלס ותקין |
| **סה"כ רשומות במסד** | לפחות 42,000 | **43,000** | **עמידה מלאה בדרישות** |

---

## 7. גיבוי ושחזור בסיס הנתונים (Backup & Restore)

בסיס הנתונים גובה בשתי השיטות המקובלות בפורמט `Custom` (`.dump`):

| סוג גיבוי | מיקום הקובץ בפרויקט | אופן הביצוע |
| --- | --- | --- |
| **CLI (שורת הפקודה)** | [`backups/backup_2026-11-03_cli.dump`](backups/backup_2026-11-03_cli.dump) | פקודת `pg_dump -U postgres -F c` מתוך הקונטיינר |
| **GUI (ממשק pgAdmin)** | [`backups/backup_2026-11-03_ui.dump`](backups/backup_2026-11-03_ui.dump) | תפריט Backup בממשק pgAdmin 4 |

### צילומי מסך של תהליך הגיבוי:

#### גיבוי באמצעות שורת הפקודה (CLI)

<img src="../../screenshots/stage1/גיבוי.png" alt="גיבוי דרך שורת הפקודה" width="100%">

#### גיבוי באמצעות הממשק הגרפי (pgAdmin)

<img src="../../screenshots/stage1/pgAdminאישור%20לגיבוי%20של%20קובץ.png" alt="אישור גיבוי ב־pgAdmin" width="100%">

### בדיקת שחזור אצל השותף (PostgreSQL 17):
קובץ הגיבוי הועבר למחשב של השותף ושוחזר בהצלחה מלאה. כל שבע הטבלאות וכל 43,000 הרשומות עלו בצורה תקינה:

![הוכחת שחזור אצל השותף](../../screenshots/stage1/הוכחה%20לגיבוי%20אצל%20השותף.jpeg)

---

## 8. הוראות הרצה ובדיקה מלאה (Execution Guide)

להרצה מלאה של שלב א׳ על גבי מסד נתונים חדש ונקי:

```powershell
# 1. cd: מעבר לתיקיית שלב א' מתוך שורש המאגר
cd "DBProject_1532_8415\שלב א"

# 2. בניית קובץ האכלוס המאוחד (במידת הצורך)
python "Programing\build_insert_tables.py"

# 3. יצירת מסד בדיקה ייעודי
docker exec PostgreSQL_DB createdb -U postgres college_stage_a_verify

# 4. העתקת קובצי ה-SQL לקונטיינר
docker cp createTables.sql PostgreSQL_DB:/tmp/createTables.sql
docker cp insertTables.sql PostgreSQL_DB:/tmp/insertTables.sql
docker cp selectAll.sql PostgreSQL_DB:/tmp/selectAll.sql
docker cp audit.sql PostgreSQL_DB:/tmp/audit.sql

# 5. יצירת הטבלאות, אכלוס ובדיקת שורות
docker exec PostgreSQL_DB psql -v ON_ERROR_STOP=1 -U postgres -d college_stage_a_verify -f /tmp/createTables.sql
docker exec PostgreSQL_DB psql -v ON_ERROR_STOP=1 -U postgres -d college_stage_a_verify -f /tmp/insertTables.sql
docker exec PostgreSQL_DB psql -v ON_ERROR_STOP=1 -U postgres -d college_stage_a_verify -f /tmp/audit.sql
```

לבדיקה מהירה של שליפת נתונים, הריצו את [`selectAll.sql`](selectAll.sql).  
למחיקת הטבלאות בסדר תלויות תקין, הריצו את [`dropTables.sql`](dropTables.sql).

---

## 9. מיפוי קובצי הפרויקט בתיקייה

<div dir="ltr">

<pre>
DBProject_1532_8415/שלב א/
├── README.md                      # <span dir="rtl">מסמך זה — דוח שלב א' המלא והמפורט</span>
├── createTables.sql               # <span dir="rtl">סקריפט DDL ליצירת 7 הטבלאות והאילוצים (3NF)</span>
├── dropTables.sql                 # <span dir="rtl">סקריפט מחיקת טבלאות בסדר תלויות הפוך</span>
├── insertTables.sql               # <span dir="rtl">סקריפט אכלוס מאוחד ומלא (43,000 שורות)</span>
├── insertTables_Extra.sql         # <span dir="rtl">השלמות שורות מעבר לבסיס</span>
├── selectAll.sql                  # <span dir="rtl">שאילתות בדיקה ושליפה מדגמית</span>
├── audit.sql                      # <span dir="rtl">שאילתת ספירת שורות לפי טבלה</span>
├── Data_Dictionary.md             # <span dir="rtl">מילון נתונים מפורט בעברית/אנגלית</span>
├── backups/                       # <span dir="rtl">קובצי הגיבוי הרשמיים (CLI ו-UI)</span>
│   ├── backup_2026-11-03_cli.dump
│   └── backup_2026-11-03_ui.dump
├── DataImportFiles/               # <span dir="rtl">שיטה 3 — אכלוס ידני</span>
│   └── insertTables_Manual.sql
├── mockarooFiles/                 # <span dir="rtl">שיטה 2 — אכלוס באמצעות Mockaroo</span>
│   ├── insertTables_Mockaroo.sql
│   ├── mockaroo_instructions.md
│   └── mockaroo_schemas.json
├── Programing/                    # <span dir="rtl">שיטה 1 — אכלוס באמצעות Python</span>
│   ├── build_insert_tables.py
│   ├── generate_data.py
│   ├── insertTables_Python.sql
│   └── requirements.txt
├── ERD&amp;DSD/                       # <span dir="rtl">תרשימי המודל</span>
│   ├── ERD_College.erdplus
│   ├── ERD_image.png
│   ├── DSD_College.erdplus
│   └── DSD_image.png
└── UI_mockUp/                     # <span dir="rtl">קוד מקור מלא של אב-הטיפוס לממשק (React)</span>
</pre>

</div>

</div>
