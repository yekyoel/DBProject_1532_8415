<div dir="rtl">

# מערכת ניהול כוח אדם ומשאבי אנוש למכללה
## &rlm;College Manpower & Human Resources (HR) Management System

**סוג המוסד:** מכללה אקדמית (College)  
**קורס:** בסיסי נתונים (מסדי נתונים)  
**שמות המגישים:** יואל יקותיאל, איתי בן עמי  
**מזהה פרויקט:** `DBProject_1532_8415`  
**סביבת עבודה טכנולוגית:** <span dir="ltr">PostgreSQL 17 / 16+, Docker Compose, pgAdmin 4, Python 3, Google AI Studio</span>  

---

## תוכן עניינים (Table of Contents)

1. [אודות המערכת ומטרת הפרויקט](#1-אודות-המערכת-ומטרת-הפרויקט)
2. [היחידה הארגונית והתחומים המטופלים](#2-היחידה-הארגונית-והתחומים-המטופלים)
3. [ארכיטקטורה וטכנולוגיות](#3-ארכיטקטורה-וטכנולוגיות)
4. [שלבי הפרויקט ודוחות מפורטים](#4-שלבי-הפרויקט-ודוחות-מפורטים)
5. [אב־טיפוס ממשק משתמש (UI Mockups)](#5-אבטיפוס-ממשק-משתמש-ui-mockups)
6. [הוראות התקנה והרצה ראשונית (Quick Start)](#6-הוראות-התקנה-והרצה-ראשונית-quick-start)
7. [מבנה התיקיות בפרויקט (Repository Structure)](#7-מבנה-התיקיות-בפרויקט-repository-structure)

---

## 1. אודות המערכת ומטרת הפרויקט

פרויקט זה עוסק באפיון, תכנון הנדסי, מידול ומימוש של בסיס נתונים רלציוני מתקדם לניהול מערך **כוח האדם ומשאבי האנוש** במכללה אקדמית כללית.

מטרת המערכת היא לייצר מאגר מידע מרכזי, אמין, מנורמל (לפחות ברמת 3NF) ומוגן באילוצי שלמות נתונים, המאפשר:
- ניהול עובדים מלא ומדויק תוך הפרדה מבנית בין מסלול אקדמי למסלול מנהלי.
- מעקב תקציבי וארגוני לפי מחלקות.
- ניהול יומני נוכחות יומיים מפורטים (שעון עבודה, שעות הגעה ועזיבה).
- מעקב הסמכות, סדנאות, קורסי בטיחות והדרכות פדגוגיות ומקצועיות של אנשי הסגל.

---

## 2. היחידה הארגונית והתחומים המטופלים

המערכת מספקת מענה לארבעה מודולים תפעוליים מרכזיים:

| 1. היררכיית עובדים | 2. מבנה מחלקתי | 3. יומני נוכחות | 4. קטלוג הדרכות |
| --- | --- | --- | --- |
| סגל אקדמי (קביעות, תחומי מחקר, דרגות) | מעקב תקציבי מחלקתי | שעון כניסה ויציאה | קורסי בטיחות |
| סגל מנהלי (משרדים, דרגי ניהול, תפקידים) | שיוך עובדים למחלקות | ישות חלשה תלויה | השתלמויות פדגוגיות |
| | מניעת מחיקת מחלקה פעילה (`RESTRICT`) | אימות זמנים יומי | מעקב הסמכות רב־פעמי |
| | | בקרה על שעות עבודה | קשר רבים־לרבים (M:N) |

1. **עובדים והתמחות סגל (Staff & Subtypes):**  
   שימוש במודל ירושה רלציוני (Supertype/Subtype) מסוג Table-per-Type. כלל הנתונים המשותפים (ת"ז, שכר יסוד, תאריך תחילת עבודה, שיוך מחלקתי) שמורים בטבלת העל `Employee`, בעוד שדות ייחודיים נשמרים בטבלאות הבן `AcademicStaff` ו־`AdministrativeStaff` עם מפתח זר תלוי מחיקה (`CASCADE`).
2. **מחלקות ותקציבים (Departments):**  
   טבלה מרכזית `Department` המגדירה שמות מחלקות ותקציב שנתי, בקשר של <span dir="ltr">1:N</span> מול העובדים.
3. **יומני נוכחות (Attendance Tracking):**  
   מידול כישות חלשה `AttendanceRecord` עם מפתח מורכב `(EmployeeID, RecordID)`. תאריכי משמרת וזמני כניסה ויציאה נבדקים באילוצי טווח תקינים.
4. **הדרכות וקורסים (Training Catalog):**  
   קטלוג קורסים `TrainingCourse` וטבלת קשר רבים־לרבים `Employee_Training` עם מפתח משולש `(EmployeeID, CourseID, CompletionDate)` המאפשר תיעוד היסטורי של השתלמויות חוזרות.

---

## 3. ארכיטקטורה וטכנולוגיות

| רכיב / שכבה | טכנולוגיה / כלי | שימוש בפרויקט |
| --- | --- | --- |
| **מנוע מסד נתונים** | <span dir="ltr">**PostgreSQL 17 / 16+**</span> | ניהול הנתונים, אילוצי שלמות, מפתחות זרים, סוגי נתונים מתקדמים |
| **ממשק ניהול בסיס נתונים** | **pgAdmin 4** | הרצת שאילתות, בדיקות ויזואליות, יצירת גיבויים ושחזורים |
| **וירטואליזציה וקונטיינרים** | **Docker & Docker Compose** | הרמת סביבת מסד נתונים ו־pgAdmin בקלות ובצורה מבודדת |
| **מחוללי נתונים ואוטומציה** | **Python (Faker), Mockaroo** | ייצור עשרות אלפי רשומות ריאליסטיות לבדיקות עומס ואמינות |
| **אפיון ממשק משתמש** | **Google AI Studio, React** | אב־טיפוס ויזואלי אינטראקטיבי למסכי המערכת |

---

## 4. שלבי הפרויקט ודוחות מפורטים

הפרויקט מחולק לשלבי פיתוח עוקבים. לכל שלב קיים דוח טכני מקיף ומלא בתיקייה הייעודית שלו:

### 📍 [שלב א׳ — תכנון סכמה, אכלוס, גיבוי ושחזור (לחצו למעבר לדוח המלא)](DBProject_1532_8415/שלב%20א/README.md)
* **מה בוצע בשלב זה:**
  - תכנון ונרמול סכמה ל־**3NF** (7 טבלאות עם מפתחות ראשיים, זרים, אילוצי CHECK ו־CASCADE).
  - הפקת תרשימי **ERD** ו־**DSD** מלאים ב־ERDPlus.
  - כתיבת מילון נתונים מפורט (`Data_Dictionary.md`).
  - אכלוס ב־3 שיטות שונות לחלוטין (Python + Faker, מחולל Mockaroo, ופקודות SQL ידניות) עד ל־**43,000 רשומות**.
  - ביצוע גיבוי כפול (CLI ו־UI) ושחזור מוצלח ומאומת במחשב השותף.
  - אפיון ארבעה מסכי מפתח באב־טיפוס אינטראקטיבי ב־Google AI Studio.
* **קישור ישיר לקובצי שלב א׳:**
  - [דוח שלב א׳ המלא — README של שלב א׳](DBProject_1532_8415/שלב%20א/README.md)
  - [סקריפט יצירת הטבלאות (`createTables.sql`)](DBProject_1532_8415/שלב%20א/createTables.sql)
  - [סקריפט מחיקת הטבלאות (`dropTables.sql`)](DBProject_1532_8415/שלב%20א/dropTables.sql)
  - [סקריפט אכלוס מאוחד (`insertTables.sql`)](DBProject_1532_8415/שלב%20א/insertTables.sql)
  - [סקריפט בדיקת ספירה (`audit.sql`)](DBProject_1532_8415/שלב%20א/audit.sql)
  - [מילון הנתונים (`Data_Dictionary.md`)](DBProject_1532_8415/שלב%20א/Data_Dictionary.md)

---

### 📍 [שלב ב׳ — שאילתות, אילוצים, טרנזקציות ואינדקסים (לחצו למעבר לדוח המלא)](DBProject_1532_8415/שלב%20ב/README.md)
* **מה בוצע בשלב זה:** 8 שאילתות SELECT (4 בשתי צורות עם השוואת יעילות), 3 DELETE, 3 UPDATE, הדגמת ROLLBACK/COMMIT, 3 אילוצים חדשים ו־3 אינדקסים עם מדידת זמני ריצה.
* **קישור ישיר לקובצי שלב ב׳:**
  - [דוח שלב ב׳ — README של שלב ב׳](DBProject_1532_8415/שלב%20ב/README.md)
  - [שאילתות (`Queries.sql`)](DBProject_1532_8415/שלב%20ב/Queries.sql)
  - [אילוצים (`Constraints.sql`)](DBProject_1532_8415/שלב%20ב/Constraints.sql)
  - [טרנזקציות (`RollbackCommit.sql`)](DBProject_1532_8415/שלב%20ב/RollbackCommit.sql)
  - [אינדקסים (`Index.sql`)](DBProject_1532_8415/שלב%20ב/Index.sql)
  - [קובץ גיבוי מעודכן (`backup2`)](DBProject_1532_8415/שלב%20ב/backup2)

---

### 📍 [שלב ג׳ — אינטגרציה ומבטים (לחצו למעבר לדוח המלא)](DBProject_1532_8415/שלב%20ג/README.md)
* **מה בוצע בשלב זה:** איחוד בסיס הנתונים שלנו עם אגף הלוגיסטיקה והרכש בשיטת Migration: הינדוס לאחור של האגף החיצוני, ERD ו־DSD משולבים, סקריפט אינטגרציה ללא יצירה מחדש של טבלאות, ושני מבטים עם ארבע שאילתות. התוצאה: 18 טבלאות ו־78,928 רשומות, ללא אובדן נתונים.
* **קישור ישיר לקובצי שלב ג׳:**
  - [דוח שלב ג׳ — README של שלב ג׳](DBProject_1532_8415/שלב%20ג/README.md)
  - [סקריפט האינטגרציה (`Integrate.sql`)](DBProject_1532_8415/שלב%20ג/Integrate.sql)
  - [מבטים ושאילתות (`Views.sql`)](DBProject_1532_8415/שלב%20ג/Views.sql)
  - [תרשימי ERD ו־DSD](DBProject_1532_8415/שלב%20ג/ERD%26DSD)
  - [קובץ גיבוי משולב (`backup3`)](DBProject_1532_8415/שלב%20ג/backup3)

---

## 5. אב־טיפוס ממשק משתמש (UI Mockups)

אופיינו ארבעה מסכים מרכזיים באפליקציית הדגמה אינטראקטיבית:

| Dashboard | Departments | Staff Directory | Attendance |
| :---: | :---: | :---: | :---: |
| ![Dashboard](screenshots/stage1/dashboard.png) | ![Departments](screenshots/stage1/department.png) | ![Staff](screenshots/stage1/staff.png) | ![Attendance](screenshots/stage1/attendence.png) |

* **קישור לאפליקציה החיה:** [פתיחה ב־Google AI Studio](https://ai.studio/apps/26c68d43-b8ed-48e8-93e4-edd17ac53a6a?fullscreenApplet=true)

---

## 6. הוראות התקנה והרצה ראשונית (Quick Start)

### א. הפעלת סביבת Docker
הפרויקט כולל קובץ `docker-compose.yml` המרים מסד נתונים PostgreSQL ושרת pgAdmin 4 ברקע, בפקודה אחת:

```bash
docker compose up -d
```
* **גישה ל־pgAdmin:** בדפדפן בכתובת `http://localhost:8080`.

### ב. יצירת הטבלאות ואכלוס הנתונים
להקמת הסכמה והזנת כל 43,000 הרשומות מתוך הטרמינל (PowerShell):

```powershell
$stage = "DBProject_1532_8415\שלב א"

# יצירת סכמת הטבלאות (DDL)
docker exec -i PostgreSQL_DB psql -U postgres -d college_hr_db -f - < "$stage\createTables.sql"

# אכלוס מלא של כל הטבלאות
docker exec -i PostgreSQL_DB psql -U postgres -d college_hr_db -f - < "$stage\insertTables.sql"

# בדיקת ספירת רשומות
docker exec -i PostgreSQL_DB psql -U postgres -d college_hr_db -f - < "$stage\audit.sql"
```

---

## 7. מבנה התיקיות בפרויקט (Repository Structure)

<div dir="ltr">

<pre>
collegeProject/
│
├── README.md                      # <span dir="rtl">מסמך זה — שער וסקירה כללית של כלל המערכת והשלבים</span>
├── docker-compose.yml             # <span dir="rtl">קובץ הגדרת שירותי Docker (PostgreSQL + pgAdmin)</span>
├── .env                           # <span dir="rtl">קובץ הגדרות סביבה וסיסמאות מקומי</span>
│
├── screenshots/                   # <span dir="rtl">צילומי מסך של ממשקי המערכת, הגיבויים, השאילתות והבדיקות</span>
│   ├── stage1/                    # <span dir="rtl">צילומי מסך של שלב א' (UI, אכלוס, גיבויים)</span>
│   └── stage2/                    # <span dir="rtl">צילומי מסך של שלב ב' (שאילתות, אילוצים, טרנזקציות ואינדקסים)</span>
│
├── init-db/                       # <span dir="rtl">סקריפטים לאתחול אוטומטי של קונטיינר PostgreSQL</span>
│   ├── 01-schema.sql
│   └── 02-seed-data.sql
│
└── DBProject_1532_8415/           # <span dir="rtl">תיקיית ההגשה הראשית</span>
    └── שלב א/                    # <span dir="rtl">שלב א' המלא</span>
        ├── README.md              # <span dir="rtl">דוח שלב א' המפורט והמקיף (ERD, אכלוס, גיבוי וכו')</span>
        ├── createTables.sql       # <span dir="rtl">סקריפט יצירת 7 הטבלאות ב-3NF</span>
        ├── dropTables.sql         # <span dir="rtl">סקריפט מחיקת הטבלאות בסדר הפוך</span>
        ├── insertTables.sql       # <span dir="rtl">סקריפט אכלוס מלא (43,000 שורות)</span>
        ├── selectAll.sql          # <span dir="rtl">שאילתות לבדיקת תוכן הטבלאות</span>
        ├── audit.sql              # <span dir="rtl">שאילתת ספירת שורות</span>
        ├── Data_Dictionary.md     # <span dir="rtl">מילון נתונים מפורט</span>
        ├── backups/               # <span dir="rtl">קובצי הגיבוי הרשמיים (<span dir="ltr">.dump</span>)</span>
        ├── DataImportFiles/       # <span dir="rtl">שיטת אכלוס 3: SQL ידני</span>
        ├── mockarooFiles/         # <span dir="rtl">שיטת אכלוס 2: קובצי Mockaroo</span>
        ├── Programing/            # <span dir="rtl">שיטת אכלוס 1: סקריפט Python ו-Faker</span>
        ├── ERD&amp;DSD/               # <span dir="rtl">תרשימי המודל וקובצי מקור ב-ERDPlus</span>
        └── UI_mockUp/             # <span dir="rtl">קוד מקור מלא של אב-הטיפוס (React)</span>
    └── שלב ב/                    # <span dir="rtl">שלב ב' — שאילתות, אילוצים ואינדקסים</span>
        ├── README.md              # <span dir="rtl">דוח שלב ב'</span>
        ├── Queries.sql            # 8 SELECT, 3 DELETE, 3 UPDATE
        ├── Constraints.sql        # <span dir="rtl">3 אילוצים חדשים (ALTER TABLE)</span>
        ├── RollbackCommit.sql     # <span dir="rtl">הדגמת ROLLBACK ו-COMMIT</span>
        ├── Index.sql              # <span dir="rtl">3 אינדקסים + EXPLAIN ANALYZE</span>
        └── backup2                # <span dir="rtl">גיבוי מעודכן</span>
    └── שלב ג/                    # <span dir="rtl">שלב ג' — אינטגרציה ומבטים</span>
        ├── README.md              # <span dir="rtl">דוח שלב ג'</span>
        ├── Integrate.sql          # <span dir="rtl">סקריפט האינטגרציה</span>
        ├── Views.sql              # <span dir="rtl">2 מבטים ו-4 שאילתות</span>
        ├── backup3                # <span dir="rtl">גיבוי בסיס הנתונים המשולב</span>
        ├── ERD&amp;DSD/               # <span dir="rtl">4 תרשימים: קובצי ERDPlus ותמונות</span>
        ├── screenshots/           # <span dir="rtl">צילומי תוצאות מ-pgAdmin</span>
        └── tests/                 # <span dir="rtl">בדיקות והפלט שלהן</span>
</pre>

</div>

</div>
