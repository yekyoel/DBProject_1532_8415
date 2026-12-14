<div dir="rtl">

# דוח פרויקט מסדי נתונים — שלב ג׳

[חזרה לסיכום הפרויקט](../../README.md)

## אינטגרציה ומבטים

**מערכת:** מערכת משולבת למכללה — כוח אדם ומשאבי אנוש + לוגיסטיקה ורכש  
**שמות המגישים:** יואל יקותיאל, איתי בן עמי  
**מזהה פרויקט:** `DBProject_1532_8415`  
**האגף שקיבלנו:** לוגיסטיקה ורכש, פרויקט `DBProject_0837_0199` (שי אהרון, הילל גבאי)  
**שיטת האינטגרציה:** Migration  
**סביבת עבודה:** PostgreSQL 18.6, Docker, pgAdmin 4, ERDPlus  

---

## תוכן עניינים

1. [מבוא ומטרת השלב](#1-מבוא-ומטרת-השלב)
2. [שני האגפים](#2-שני-האגפים)
3. [שיטת האינטגרציה](#3-שיטת-האינטגרציה)
4. [תרשים DSD של האגף החיצוני](#4-תרשים-dsd-של-האגף-החיצוני)
5. [אלגוריתם ההינדוס לאחור](#5-אלגוריתם-ההינדוס-לאחור)
6. [תרשים ERD של האגף החיצוני](#6-תרשים-erd-של-האגף-החיצוני)
7. [תרשים ERD משולב](#7-תרשים-erd-משולב)
8. [החלטות האינטגרציה](#8-החלטות-האינטגרציה)
9. [תרשים DSD משולב](#9-תרשים-dsd-משולב)
10. [תהליך האינטגרציה ופקודות SQL](#10-תהליך-האינטגרציה-ופקודות-sql)
11. [בדיקת הנתונים לאחר האינטגרציה](#11-בדיקת-הנתונים-לאחר-האינטגרציה)
12. [הרצת שאילתות שלב ב׳](#12-הרצת-שאילתות-שלב-ב)
13. [מבט 1 — פרופיל לוגיסטי של עובד](#13-מבט-1--פרופיל-לוגיסטי-של-עובד)
14. [מבט 2 — תפעול מחסנים](#14-מבט-2--תפעול-מחסנים)
15. [גיבוי ושחזור](#15-גיבוי-ושחזור)
16. [הוראות הרצה](#16-הוראות-הרצה)
17. [קובצי השלב](#17-קובצי-השלב)

---

## 1. מבוא ומטרת השלב

בשלבים א׳ וב׳ בנינו בסיס נתונים לאגף כוח האדם של המכללה. בשלב זה קיבלנו את גיבוי שלב ב׳ של אגף אחר, לוגיסטיקה ורכש, ואיחדנו את שני האגפים לבסיס נתונים אחד.

השלב כלל ארבעה חלקים:

1. **הינדוס לאחור (Reverse Engineering):** הפקת DSD ו־ERD של האגף החיצוני מתוך הגיבוי שלו.
2. **עיצוב משולב:** ERD ו־DSD אחד לשני האגפים.
3. **אינטגרציה בפועל:** הסקריפט `Integrate.sql`, שמקשר בין האגפים בלי ליצור מחדש אף טבלה קיימת.
4. **מבטים:** מבט אחד לכל אגף, ושתי שאילתות על כל מבט.

התוצאה היא בסיס נתונים עם 18 טבלאות, 78,928 רשומות ושני קשרים חדשים בין האגפים. אף רשומה לא אבדה.

---

## 2. שני האגפים

| | כוח אדם (שלנו) | לוגיסטיקה ורכש (חיצוני) |
|---|---|---|
| **תחום** | עובדים, מחלקות, נוכחות, הדרכות | מחסנים, מלאי, ספקים, הזמנות רכש, השאלות ציוד |
| **מספר טבלאות** | 7 | 11 |
| **מספר רשומות** | 37,749 | 41,179 |
| **גרסת PostgreSQL בגיבוי** | 18.6 | 19.0 |
| **ישויות מרכזיות** | `Employee`, `Department`, `TrainingCourse` | `Warehouse`, `CatalogItem`, `PurchaseOrder`, `EquipmentLoan` |
| **ירושה** | `Employee` ← `AcademicStaff`, `AdministrativeStaff` | `CatalogItem` ← `ConsumableItem`, `FixedAssetItem` |

**שחזור הגיבויים:** כל גיבוי שוחזר תחילה לבסיס נתונים נפרד, כדי לבדוק אותו לפני האיחוד. שני השחזורים הסתיימו ללא שגיאות. הגיבוי החיצוני נוצר בגרסה 19.0 ושוחזר אצלנו בגרסה 18.6, ולכן בדקנו במיוחד שכל 11 הטבלאות, האילוצים והטריגר שלו קיימים.

**נקודת החיבור:** שני האגפים מתייחסים לאנשים. אצלנו אדם הוא עובד עם מפתח, מחלקה ותפקיד. באגף הלוגיסטיקה מנהל מחסן ושואל ציוד היו טקסט חופשי בלבד, בעמודות `Warehouse.ManagerName` ו־`EquipmentLoan.BorrowerName`.

---

## 3. שיטת האינטגרציה

בחרנו בשיטת **Migration**: הטבלאות והנתונים של האגף החיצוני מועברים לבסיס הנתונים שלנו, ושם הם משולבים לסכמה אחת.

| שלב | מה קורה | באיזה כלי |
|---|---|---|
| 1 | שחזור `backup2` שלנו לבסיס נתונים ריק | `pg_restore` |
| 2 | שחזור `backup2` של הלוגיסטיקה לאותו בסיס נתונים | `pg_restore` |
| 3 | קישור בין האגפים ושינוי הטבלאות הקיימות | `Integrate.sql` |
| 4 | יצירת המבטים | `Views.sql` |

**למה Migration:** לאחר האיחוד יש בסיס נתונים אחד, ולכן אפשר להגדיר מפתחות זרים אמיתיים בין האגפים, להריץ שאילתות `JOIN` רגילות ולגבות הכול בקובץ אחד.

**השחזור הוא שמעביר את הטבלאות.** לפני כן וידאנו שאין התנגשות בשמות של טבלאות, אילוצים או אינדקסים. לכן `Integrate.sql` אינו מכיל `CREATE TABLE` לאף אחת מ־18 הטבלאות הקיימות, אלא משנה אותן באמצעות `ALTER TABLE` ו־`UPDATE`.

---

## 4. תרשים DSD של האגף החיצוני

התרשים הופק מקטלוג המערכת של PostgreSQL, לאחר שחזור הגיבוי החיצוני, ונפתח בעורך ERDPlus. כל עמודה, מפתח ראשי ומפתח זר בו נלקחו מבסיס הנתונים עצמו.

קובץ מקור: [`External_DSD.erdplus`](ERD%26DSD/External_DSD.erdplus)

**תרשים 1 — External DSD: אגף לוגיסטיקה ורכש**

<img src="ERD%26DSD/External_DSD.png" alt="External DSD" width="100%">

**סימונים:** קו תחתון הוא מפתח ראשי, `FK` מפתח זר, `U` ערך ייחודי, `Ugroup1` צירוף עמודות ייחודי, `O` עמודה שיכולה להיות `NULL`.

> בטבלה `WarehouseStock` העמודה `WarehouseID` מופיעה פעמיים: פעם כחלק מהמפתח הראשי ופעם כחלק מהמפתח הזר המורכב אל `StorageZone`. בבסיס הנתונים זו עמודה אחת. ERDPlus מציג מפתח זר מורכב כיחידה נפרדת.

---

## 5. אלגוריתם ההינדוס לאחור

בתכנון רגיל מתקדמים מ־ERD ל־DSD. בהינדוס לאחור הכיוון הפוך: מתחילים בטבלאות קיימות ומסיקים מהן את הישויות והקשרים. לכל שלב מוצג הכלל, ואחריו היישום שלו על האגף החיצוני.

### שלב 1 — זיהוי הטבלאות

**כלל:** מוציאים מהקטלוג את כל טבלאות הבסיס.  
**יישום:** נמצאו 11 טבלאות: `CampusRoom`, `Warehouse`, `StorageZone`, `Supplier`, `CatalogItem`, `ConsumableItem`, `FixedAssetItem`, `WarehouseStock`, `PurchaseOrder`, `PurchaseOrderLine`, `EquipmentLoan`.

### שלב 2 — זיהוי תכונות וסוגי נתונים

**כלל:** כל עמודה שאינה מפתח זר היא תכונה. עמודה שמותר בה `NULL` היא תכונה אופציונלית.  
**יישום:** רק עמודה אחת בכל הסכמה מקבלת `NULL`: `EquipmentLoan.ReturnDate`, כי להשאלה פתוחה עדיין אין תאריך החזרה. היא מסומנת ב־ERD ב־`(O)`.

### שלב 3 — זיהוי מפתחות ראשיים ומפתחות מועמדים

**כלל:** `PRIMARY KEY` הוא המפתח שנבחר. `UNIQUE` על עמודות `NOT NULL` הוא מפתח מועמד נוסף.

| טבלה | מפתח ראשי | מפתח מועמד נוסף |
|---|---|---|
| `CampusRoom` | `RoomID` | `(BuildingName, RoomNumber)` |
| `Warehouse` | `WarehouseID` | `WarehouseName` |
| `Supplier` | `SupplierID` | `LicensedDealerNum` |
| `CatalogItem` | `ItemID` | — |
| `ConsumableItem` | `ItemID` | — |
| `FixedAssetItem` | `ItemID` | — |
| `PurchaseOrder` | `OrderID` | — |
| `EquipmentLoan` | `LoanID` | — |
| `StorageZone` | `(WarehouseID, ZoneCode)` | — |
| `PurchaseOrderLine` | `(OrderID, LineNumber)` | — |
| `WarehouseStock` | `(WarehouseID, ItemID)` | — |

### שלב 4 — זיהוי מפתחות זרים

**כלל:** כל מפתח זר מעיד על קשר בין שתי טבלאות.  
**יישום:** נמצאו 12 מפתחות זרים, ואחד מהם מורכב:

| טבלת הבן | עמודות | טבלת האב | במחיקת האב |
|---|---|---|---|
| `StorageZone` | `WarehouseID` | `Warehouse` | `CASCADE` |
| `ConsumableItem` | `ItemID` | `CatalogItem` | `CASCADE` |
| `FixedAssetItem` | `ItemID` | `CatalogItem` | `CASCADE` |
| `PurchaseOrderLine` | `OrderID` | `PurchaseOrder` | `CASCADE` |
| `PurchaseOrderLine` | `ItemID` | `CatalogItem` | חסימה |
| `WarehouseStock` | `ItemID` | `CatalogItem` | חסימה |
| `WarehouseStock` | `(WarehouseID, ZoneCode)` | `StorageZone` | חסימה |
| `PurchaseOrder` | `SupplierID` | `Supplier` | חסימה |
| `PurchaseOrder` | `DestinationWarehouseID` | `Warehouse` | חסימה |
| `EquipmentLoan` | `ItemID` | `FixedAssetItem` | חסימה |
| `EquipmentLoan` | `RoomID` | `CampusRoom` | חסימה |
| `EquipmentLoan` | `WarehouseID` | `Warehouse` | חסימה |

שני המפתחות הזרים של `ConsumableItem` ו־`FixedAssetItem` יהפכו ב־ERD לירושה (שלב 9), וכל השאר יהפכו לקשרים.

### שלב 5 — זיהוי ישויות רגילות

**כלל:** טבלה שהמפתח הראשי שלה אינו מכיל מפתח זר היא ישות רגילה (חזקה).  
**יישום:** `CampusRoom`, `Warehouse`, `Supplier`, `CatalogItem`, `PurchaseOrder`, `EquipmentLoan`.

### שלב 6 — זיהוי ישויות חלשות ומפתחות חלקיים

**כלל:** אם המפתח הראשי מורכב ממפתח זר ומעמודה נוספת משלה, הישות חלשה. העמודה הנוספת היא המפתח החלקי. `ON DELETE CASCADE` מחזק את המסקנה.

| ישות חלשה | ישות מזהה | מפתח חלקי |
|---|---|---|
| `StorageZone` | `Warehouse` | `ZoneCode` |
| `PurchaseOrderLine` | `PurchaseOrder` | `LineNumber` |

### שלב 7 — זיהוי סוגי הקשרים

**כלל:** מפתח זר שאינו ייחודי יוצר <span dir="ltr">1:N</span>. מפתח זר שהוא גם ייחודי יוצר 1:1. מפתח ראשי שמורכב כולו משני מפתחות זרים יוצר M:N.  
**יישום:**

- **קשרי <span dir="ltr">1:N</span>:** `Supplies`, `DeliveredTo`, `OrderedItem`, `IssuesLoan`, `LoanedAsset`, `LoanedToRoom`, `StoredInZone`, וכן הקשרים המזהים `ContainsZone` ו־`HasLine`.
- **קשרי 1:1:** שני המפתחות הזרים שהם גם המפתח הראשי המלא, `ConsumableItem.ItemID` ו־`FixedAssetItem.ItemID`. אלה קשרי ירושה, כפי שמוסבר בשלב 9.
- **קשר M:N:** בין `Warehouse` ל־`CatalogItem`, באמצעות `WarehouseStock`.

### שלב 8 — זיהוי טבלאות קישור

**כלל:** טבלה שהמפתח שלה מורכב ממפתחות של שתי ישויות אחרות היא טבלת קישור. אם יש לה תכונות או קשרים משלה, היא הופכת ב־ERD לישות אסוציאטיבית.  
**יישום:** ל־`WarehouseStock` יש תכונות (`CurrentQuantity`, `LastCountDate`) וגם קשר אל `StorageZone`. לכן היא מוצגת כישות אסוציאטיבית ולא כמעוין בלבד.

**נקודה לא מובנת מאליה:** ל־`WarehouseStock` אין מפתח זר ישיר אל `Warehouse`. הקשר `HoldsStock` הוסק מכך ש־`WarehouseID` הוא חלק מהמפתח שלה ומוביל למחסן דרך `StorageZone`.

### שלב 9 — זיהוי ירושה

**כלל:** טבלה שהמפתח הראשי המלא שלה הוא מפתח זר אל טבלה אחרת היא תת־ישות.  
**יישום:** `CatalogItem` היא ישות־על, ותת־הישויות הן `ConsumableItem` ו־`FixedAssetItem`. הסכמה אינה מונעת מפריט להופיע בשתיהן או באף אחת, ולכן בדקנו את הנתונים: מתוך 1,100 פריטים, 550 מתכלים ו־550 קבועים, 0 בשתיהן ו־0 באף אחת. לפי זה סימנו ירושה **זרה (disjoint) ומלאה (total)**.

### שלב 10 — קביעת השתתפות וריבוי

**כלל:** מפתח זר `NOT NULL` פירושו שהבן חייב אב, כלומר `(1,1)` בצד האב. בצד הבן הסכמה אינה מחייבת קיום של בנים, כלומר <span dir="ltr">`(0,M)`</span>.  
**יישום:** כל המפתחות הזרים הם `NOT NULL`. הנתונים תומכים בסימון האופציונלי: ל־110 מחסנים אין מלאי, ל־76 מחסנים אין הזמנות רכש ו־533 פריטים אינם במלאי. בקשרים אחרים לכל אב יש כרגע לפחות בן אחד (למשל, לכל ספק יש הזמנה), אבל שום אילוץ אינו דורש זאת, ולכן גם הם סומנו כאופציונליים.

### שלב 11 — בניית ה־ERD

**כלל:** ישות חלשה מקבלת מסגרת כפולה, קשר מזהה מקבל מעוין כפול, ומפתחות זרים נעלמים מרשימת התכונות והופכים לקשרים.  
**יישום:** התוצאה מוצגת בפרק 6.

### שלב 12 — אימות מול הסכמה

**כלל:** ממירים את ה־ERD בחזרה לטבלאות ומשווים לסכמה המקורית.  
**יישום:** לכל טבלה מצאנו ישות, לכל עמודה שאינה מפתח זר מצאנו תכונה, ולכל מפתח זר מצאנו קשר או ירושה. לאחר מכן השווינו ל־ERD שהקבוצה השנייה הגישה בשלב א׳ שלה. הישויות והקשרים זהים (שלושה קשרים נקראים אצלנו בשם אחר), ויש שני הבדלי סימון:

| נושא | ב־ERD המקורי שלהם | ב־ERD שלנו | הסיבה |
|---|---|---|---|
| `PurchaseOrderLine` | ישות אסוציאטיבית | ישות חלשה | המפתח שלה הוא `(OrderID, LineNumber)` ואינו כולל את `ItemID`, ולכן אותו פריט יכול להופיע בשתי שורות של אותה הזמנה |
| תת־סוגי `CatalogItem` | קשרים מזהים `ISA` | ירושה | זהו הסימון המקובל לישות־על ותת־ישות |

### נקודות אי־ודאות

- **שמות הקשרים** אינם נשמרים בבסיס נתונים. בחרנו שמות לפי משמעות המפתח הזר, ונעזרנו בשמות שבתיעוד של הקבוצה השנייה.
- **ירושה זרה ומלאה** נקבעה לפי הנתונים ולא לפי אילוץ בסכמה.

---

## 6. תרשים ERD של האגף החיצוני

קובץ מקור: [`External_ERD.erdplus`](ERD%26DSD/External_ERD.erdplus)

**תרשים 2 — External ERD: התוצאה של ההינדוס לאחור**

<img src="ERD%26DSD/External_ERD.png" alt="External ERD" width="100%">

התכונות `ManagerName` ב־`Warehouse` ו־`BorrowerName` ב־`EquipmentLoan` הן נקודות החיבור לאגף שלנו.

---

## 7. תרשים ERD משולב

קובץ מקור: [`Integrated_ERD.erdplus`](ERD%26DSD/Integrated_ERD.erdplus)

**תרשים 3 — Integrated ERD: כוח אדם בצד שמאל, לוגיסטיקה ורכש בצד ימין**

<img src="ERD%26DSD/Integrated_ERD.png" alt="Integrated ERD" width="100%">

התרשים כולל את כל 18 הישויות ושני קשרים חדשים:

| קשר חדש | בין | ריבוי | משמעות |
|---|---|---|---|
| `Manages` | `AdministrativeStaff` ← `Warehouse` | <span dir="ltr">1:N</span> | לכל מחסן מנהל אחד מהסגל המנהלי. עובד יכול לנהל כמה מחסנים |
| `Borrows` | `Employee` ← `EquipmentLoan` | <span dir="ltr">1:N</span> | לכל השאלה עובד אחד. עובד יכול לשאול פעמים רבות |

---

## 8. החלטות האינטגרציה

### החלטה 1 — מנהל מחסן הוא עובד

| | |
|---|---|
| **הבעיה** | `Warehouse.ManagerName` היה טקסט. אי אפשר לדעת מי המנהל, לאיזו מחלקה הוא שייך ואם הוא עדיין עובד |
| **חלופות** | להשאיר טקסט; לקשר אל `Employee`; לקשר אל `AdministrativeStaff` |
| **הפתרון** | עמודה `ManagerID`, מפתח זר אל `AdministrativeStaff` |
| **למה** | ניהול מחסן הוא תפקיד מנהלי. הקישור לתת־הישות גורם לבסיס הנתונים עצמו למנוע מינוי של איש סגל אקדמי |
| **השפעה על הנתונים** | 500 מחסנים קיבלו מנהל |

### החלטה 2 — שואל ציוד הוא עובד

| | |
|---|---|
| **הבעיה** | `EquipmentLoan.BorrowerName` היה טקסט, ולכן לא היה אפשר לחבר השאלה לעובד |
| **חלופות** | ישות חדשה `Borrower`; קישור אל `Employee`; קישור לתת־ישות |
| **הפתרון** | עמודה `BorrowerID`, מפתח זר אל `Employee` |
| **למה** | גם סגל אקדמי וגם סגל מנהלי שואלים ציוד, ולכן מקשרים לישות־העל. ישות `Borrower` נפרדת הייתה משכפלת אנשים שכבר קיימים |
| **השפעה על הנתונים** | 15,242 השאלות קושרו ל־300 עובדים |

### החלטה 3 — התאמת השמות לעובדים

| | |
|---|---|
| **הבעיה** | השמות באגף החיצוני הם ערכי דמה, `Manager_1` עד `Manager_500` ו־`Staff_Member_1` עד `Staff_Member_300`. אף אחד מהם אינו שם של עובד אצלנו |
| **חלופות** | להמציא עובדים חדשים; להתאים `Staff_Member_N` ישירות ל־`EmployeeID = N`; להתאים לפי סדר |
| **הפתרון** | המנהל ה־N מותאם לעובד המנהלי ה־N לפי `EmployeeID`. השואל ה־N מותאם לעובד ה־N מבין אלה שהועסקו לפני ההשאלה הראשונה (1.1.2023) |
| **למה** | לא נוספו נתונים מומצאים, והכלל קבוע וניתן לשחזור. בדקנו גם את ההתאמה הישירה: היא יצרה 1,866 השאלות שקדמו לתאריך הקבלה לעבודה. בכלל שבחרנו יש 0 |
| **השפעה על הנתונים** | המיפוי המלא, כולל השמות המקוריים, שמור בטבלה `migration.StaffMap` |

> **הבהרה:** ההתאמה היא החלטת אינטגרציה שלנו ולא עובדה שנמצאה בנתונים. במערכת אמיתית היינו מבקשים מהאגף רשימה שמקשרת בין שם לתעודת זהות.

### החלטה 4 — הסרת עמודות הטקסט

| | |
|---|---|
| **הבעיה** | אחרי הוספת המפתחות הזרים, השם היה נשמר פעמיים |
| **חלופות** | להשאיר את שתי העמודות; להסיר את הטקסט |
| **הפתרון** | `DROP COLUMN` ל־`ManagerName` ול־`BorrowerName`, רק אחרי בדיקה שכל ערך ניתן לשחזור מהמיפוי |
| **למה** | שם של אדם תלוי ב־`EmployeeID` ולא במחסן או בהשאלה. השארתו הייתה יוצרת תלות טרנזיטיבית ופוגעת ב־3NF |
| **השפעה על הנתונים** | הערכים לא אבדו והם שמורים ב־`migration.StaffMap`. חמש שאילתות של האגף החיצוני הותאמו (פרק 12) |

### החלטה 5 — מניעת מחיקה של עובד פעיל

| | |
|---|---|
| **הבעיה** | מה קורה כשמוחקים עובד שמנהל מחסן או שיש לו השאלות |
| **חלופות** | `CASCADE`, `SET NULL`, `RESTRICT` |
| **הפתרון** | `ON DELETE RESTRICT`, `ON UPDATE CASCADE` |
| **למה** | `CASCADE` היה מוחק מחסן יחד עם המנהל שלו. `SET NULL` היה משאיר מחסן ללא אחראי. `RESTRICT` מחייב למנות מחליף קודם |
| **השפעה על הנתונים** | אין שינוי בנתונים. מחיקה של עובד כזה נחסמת |

### החלטה 6 — דברים שלא קישרנו

| מועמד לקישור | ההחלטה | הסיבה |
|---|---|---|
| `AdministrativeStaff.OfficeNumber` ↔ `CampusRoom` | לא קושר | שמות הבניינים בשני האגפים שונים לחלוטין ואין התאמה |
| `TrainingCourse.ProviderName` ↔ `Supplier` | לא קושר | ספקי ההדרכה הם מוסדות בשמם, והספקים בלוגיסטיקה הם `Supplier_Corp_N`. אלו ישויות שונות |
| `PurchaseOrder` ↔ `Department` | לא נוסף מפתח זר | המחלקה ניתנת להסקה: הזמנה ← מחסן ← מנהל ← מחלקה. עמודה נוספת הייתה כפילות |

### התנגשויות שנבדקו

| סוג | תוצאה |
|---|---|
| שמות טבלאות, אילוצים ואינדקסים | אין כפילויות |
| מפתחות | טווחי המספרים חופפים (בשני האגפים מתחילים ב־1), אבל הם בטבלאות שונות ולכן אין התנגשות |
| סוגי נתונים | כל המפתחות בשני האגפים הם `INTEGER`, ולכן המפתחות הזרים החדשים תואמים |
| ישויות כפולות | אין טבלה שמופיעה בשני האגפים. הכפילות היחידה הייתה "אדם", והיא נפתרה בהחלטות <span dir="ltr">1–4</span> |

---

## 9. תרשים DSD משולב

קובץ מקור: [`Integrated_DSD.erdplus`](ERD%26DSD/Integrated_DSD.erdplus)

**תרשים 4 — Integrated DSD: הסכמה לאחר האינטגרציה**

<img src="ERD%26DSD/Integrated_DSD.png" alt="Integrated DSD" width="100%">

העמודות החדשות הן `ManagerID` ב־`Warehouse` ו־`BorrowerID` ב־`EquipmentLoan`.

הסקריפט [`check_diagrams.py`](tests/check_diagrams.py) משווה את שני התרשימים המשולבים לבסיס הנתונים: טבלאות, עמודות, מפתחות וקשרים. התוצאה:

<div dir="ltr">

```text
Database : 18 tables, 96 columns, 20 foreign keys
DSD      : 18 tables, 20 foreign keys
ERD      : 18 entities, 75 attributes, 21 links (1 of them derived: WarehouseStock - Warehouse)
Result   : MATCH
```

</div>

---

## 10. תהליך האינטגרציה ופקודות SQL

קוד מלא: [`Integrate.sql`](Integrate.sql)

כל הסקריפט רץ כטרנזקציה אחת. אם בדיקה כלשהי נכשלת, מתבצע `ROLLBACK` ובסיס הנתונים חוזר למצבו הקודם.

| שלב | פקודות | מה נעשה |
|---|---|---|
| 0 | `DO` + `RAISE EXCEPTION` | בדיקה שכל 18 הטבלאות קיימות ושהסקריפט לא רץ כבר |
| 1 | `CREATE SCHEMA`, `CREATE TABLE` | סכמה נפרדת `migration` עם שתי טבלאות תיעוד חדשות |
| 2 | `INSERT … SELECT`, `ROW_NUMBER` | בניית המיפוי בין שמות לעובדים |
| 3 | `ALTER TABLE`, `UPDATE` | `ManagerName` מוחלף ב־`ManagerID` |
| 4 | `ALTER TABLE`, `UPDATE` | `BorrowerName` מוחלף ב־`BorrowerID` |
| 5 | `DO` + `RAISE EXCEPTION` | בדיקה שמכל מפתח אפשר לחזור לשם המקורי |
| 6 | `ALTER TABLE … DROP COLUMN` | הסרת עמודות הטקסט |
| 7 | `CREATE INDEX` | אינדקסים על שני המפתחות הזרים החדשים |
| 8 | `COMMENT ON` | תיעוד העמודות בתוך בסיס הנתונים |
| 9 | `UPDATE`, `DO`, `COMMIT` | ספירת שורות אחרי, ואישור רק אם אין הפרש |

### בניית המיפוי של המנהלים

הפונקציה `ROW_NUMBER` ממספרת את השמות בצד אחד ואת העובדים בצד השני, וה־`JOIN` מחבר בין אותו מספר סידורי:

```sql
INSERT INTO migration.StaffMap (SourceRole, SourceName, SourceNumber, EmployeeID)
SELECT 'Manager', src.ManagerName, src.SourceNumber, staff.EmployeeID
FROM (
    SELECT ManagerName,
           SourceNumber,
           ROW_NUMBER() OVER (ORDER BY SourceNumber, ManagerName) AS Position
    FROM (
        SELECT DISTINCT ManagerName,
               SUBSTRING(ManagerName FROM '^Manager_([0-9]+)$')::INT AS SourceNumber
        FROM   Warehouse
    ) AS names
) AS src
JOIN (
    SELECT EmployeeID,
           ROW_NUMBER() OVER (ORDER BY EmployeeID) AS Position
    FROM   AdministrativeStaff
) AS staff ON staff.Position = src.Position;
```

### החלפת טקסט במפתח זר

הסדר חשוב: מוסיפים עמודה ריקה, ממלאים אותה, ורק אז מחייבים `NOT NULL` ומוסיפים מפתח זר. אם היינו מתחילים מ־`NOT NULL`, הפקודה הייתה נכשלת על 500 השורות הקיימות.

```sql
ALTER TABLE Warehouse ADD COLUMN ManagerID INT;

UPDATE Warehouse w
SET    ManagerID = m.EmployeeID
FROM   migration.StaffMap m
WHERE  m.SourceRole = 'Manager'
  AND  m.SourceName = w.ManagerName;

ALTER TABLE Warehouse ALTER COLUMN ManagerID SET NOT NULL;

ALTER TABLE Warehouse
    ADD CONSTRAINT fk_warehouse_manager FOREIGN KEY (ManagerID)
        REFERENCES AdministrativeStaff (EmployeeID)
        ON DELETE RESTRICT
        ON UPDATE CASCADE;
```

### הסרת הכפילות

```sql
ALTER TABLE Warehouse     DROP COLUMN ManagerName;
ALTER TABLE EquipmentLoan DROP COLUMN BorrowerName;
```

### בדיקת הטיפול בכשל

| ניסיון | תוצאה בפועל |
|---|---|
| הרצה שנייה על אותו בסיס נתונים | נעצר: <span dir="ltr">`Integrate.sql has already been run on this database.`</span> |
| הרצה על עותק שבו חסר עובד מנהלי אחד | נעצר: <span dir="ltr">`1 source names could not be mapped to an employee`</span>. בדקנו שהעמודה `ManagerName` עדיין קיימת ושהסכמה `migration` לא נוצרה |

---

## 11. בדיקת הנתונים לאחר האינטגרציה

### ספירת רשומות לפני ואחרי

**צילום 1 — התוצאה של `Integrate.sql`: הפרש 0 בכל 18 הטבלאות**

<img src="screenshots/01_row_counts.png" alt="Row counts before and after" width="100%">

### 16 בדיקות שלמות

הקובץ [`verify_integration.sql`](tests/verify_integration.sql) בודק טבלאות, מפתחות, אילוצים, רשומות יתומות, תת־ישויות ומבטים.

**צילום 2 — כל הבדיקות עברו**

<img src="screenshots/02_verify_checks.png" alt="Integrity checks" width="100%">

### הקשרים החדשים חוסמים נתונים שגויים

הקובץ [`new_links_test.sql`](tests/new_links_test.sql) מנסה ארבע פעולות אסורות. כל הארבע נכשלו כמצופה: שואל שאינו קיים, מנהל מהסגל האקדמי, מחסן ללא מנהל ומחיקת עובד שמנהל מחסן.

```sql
UPDATE EquipmentLoan SET BorrowerID = 999999 WHERE LoanID = 1;
```

**צילום 3 — אי אפשר לרשום השאלה לעובד שאינו קיים**

<img src="screenshots/03_fk_blocks_unknown_borrower.png" alt="Foreign key blocks unknown borrower" width="100%">

```sql
DELETE FROM Employee WHERE EmployeeID = 2;
```

**צילום 4 — אי אפשר למחוק עובד שמנהל מחסן**

<img src="screenshots/04_fk_blocks_manager_delete.png" alt="Foreign key blocks manager delete" width="100%">

---

## 12. הרצת שאילתות שלב ב׳

הרצנו את כל שאילתות שלב ב׳ של שני האגפים פעמיים: על הגיבוי המקורי ועל בסיס הנתונים המשולב, והשוונו את התוצאות שורה מול שורה. פעולות שמשנות נתונים רצו על עותקים זמניים בלבד.

| קבוצה | תוצאה |
|---|---|
| 12 שאילתות `SELECT` שלנו (Q1–Q8, כולל שתי הצורות) | כולן רצות ללא שינוי. אותן שורות בדיוק |
| 12 שאילתות `SELECT` של הלוגיסטיקה | 7 רצות ללא שינוי. 5 דרשו התאמה ומחזירות אותן שורות |
| 6 פעולות `DELETE` ו־`UPDATE` שלנו | אותו מספר שורות מושפעות לפני ואחרי |
| 6 פעולות `DELETE` ו־`UPDATE` של הלוגיסטיקה | אותו מספר שורות מושפעות לפני ואחרי |
| האילוצים של שני האגפים | 6 ניסיונות להכניס נתון שגוי, וכולם נחסמו |
| `ROLLBACK` ו־`COMMIT` | אותה התנהגות כמו בשלב ב׳ |

בארבע שאילתות (Q6 ו־Q8 שלנו, Q5 ו־Q7 שלהם) השורות זהות, אך סדר השורות ששוות במיון שונה. `ORDER BY` אינו קובע סדר בין שורות עם אותו ערך מיון.

**מה היה צריך להתאים:** השאילתות Q2 ו־Q3 (בשתי הצורות) ו־Q5 של הלוגיסטיקה פנו ל־`ManagerName` ול־`BorrowerName`, שהוסרו. הגרסאות המותאמות נמצאות ב־[`external_queries_adapted.sql`](tests/external_queries_adapted.sql), והקובץ המקורי של הקבוצה לא שונה. ההבדל היחיד הוא מקור השם:

```sql
-- Before:  w.ManagerName
-- After:
e.FirstName || ' ' || e.LastName AS ManagerName
...
JOIN Employee e ON e.EmployeeID = w.ManagerID
```

פלט מלא: [`stage_b_regression.txt`](tests/results/stage_b_regression.txt)

---

## 13. מבט 1 — פרופיל לוגיסטי של עובד

**שם:** `vw_employee_logistics_profile`  
**אגף:** כוח אדם  
**תיאור:** שורה אחת לכל עובד שמנהל מחסן או ששאל ציוד: שם, מחלקה, מספר מחסנים בניהולו, מספר השאלות, החזרות באיחור והחזרות במצב פגום.  
**הצורך העסקי:** לפני האינטגרציה כוח האדם לא ידע על איזה רכוש של המכללה עובד אחראי. המידע נדרש, למשל, לפני סיום העסקה או בתכנון הדרכות.

**איך זה בנוי:** ההשאלות והמחסנים מסוכמים בנפרד לפני החיבור. חיבור ישיר של שתי הטבלאות לעובד היה מכפיל שורות ומנפח את הספירות. `LEFT JOIN` ו־`COALESCE` משאירים עובד שיש לו רק מחסן או רק השאלות, עם 0 במקום `NULL`.

```sql
CREATE OR REPLACE VIEW vw_employee_logistics_profile AS
WITH LoanStats AS (
    SELECT BorrowerID,
           COUNT(*)                                            AS TotalLoans,
           COUNT(*) FILTER (WHERE ReturnDate > DueDate)        AS LateReturns,
           COUNT(*) FILTER (WHERE ReturnCondition = 'Damaged') AS DamagedReturns,
           MAX(LoanDate)                                       AS LastLoanDate
    FROM   EquipmentLoan
    GROUP  BY BorrowerID
),
ManagerStats AS (
    SELECT ManagerID,
           COUNT(*) AS ManagedWarehouses
    FROM   Warehouse
    GROUP  BY ManagerID
)
SELECT e.EmployeeID,
       e.FirstName || ' ' || e.LastName  AS EmployeeName,
       d.DepartmentName,
       e.EmployeeType,
       e.HireDate,
       COALESCE(ms.ManagedWarehouses, 0) AS ManagedWarehouses,
       COALESCE(ls.TotalLoans, 0)        AS TotalLoans,
       COALESCE(ls.LateReturns, 0)       AS LateReturns,
       COALESCE(ls.DamagedReturns, 0)    AS DamagedReturns,
       ls.LastLoanDate
FROM   Employee   e
JOIN   Department d  ON d.DepartmentID = e.DepartmentID
LEFT JOIN LoanStats    ls ON ls.BorrowerID = e.EmployeeID
LEFT JOIN ManagerStats ms ON ms.ManagerID  = e.EmployeeID
WHERE  ls.BorrowerID IS NOT NULL
   OR  ms.ManagerID  IS NOT NULL;
```

```sql
SELECT *
FROM   vw_employee_logistics_profile
ORDER  BY EmployeeID
LIMIT  10;
```

**צילום 5 — 10 שורות ראשונות מהמבט (מתוך 611)**

<img src="screenshots/05_view1_sample.png" alt="View 1 sample" width="100%">

### שאילתה 1.1 — אילו מחלקות מאחרות בהחזרת ציוד

**השאלה:** באילו מחלקות אחוז ההחזרות באיחור הוא הגבוה ביותר? התשובה עוזרת להחליט היכן לקיים תחילה תדריך על אחריות לציוד. מחלקות עם פחות מ־5 שואלים לא נכללות, כי אחוז שמבוסס על מעט אנשים אינו מייצג.

```sql
SELECT DepartmentName,
       COUNT(*)                                             AS Borrowers,
       SUM(TotalLoans)                                      AS Loans,
       SUM(LateReturns)                                     AS LateLoans,
       ROUND(100.0 * SUM(LateReturns) / SUM(TotalLoans), 1) AS LatePct
FROM   vw_employee_logistics_profile
WHERE  TotalLoans > 0
GROUP  BY DepartmentName
HAVING COUNT(*) >= 5
ORDER  BY LatePct DESC, DepartmentName;
```

**צילום 6 — תוצאת שאילתה 1.1 (12 שורות)**

<img src="screenshots/06_view1_query1.png" alt="Query 1.1 result" width="100%">

**ממצא:** בכל המחלקות כמחצית מההחזרות באיחור (48.4% עד 52.4%). הפער בין המחלקות קטן, ולכן נכון לטפל בנושא ברמת המכללה כולה ולא במחלקה אחת. הרמה הכללית מושפעת מעדכון גורף בנתוני המקור, כמפורט ב[מגבלות של נתוני המקור](#מגבלות-של-נתוני-המקור).

### שאילתה 1.2 — מנהלי מחסן עם חומרים מסוכנים ללא הדרכת בטיחות

**השאלה:** אילו מנהלים מחזיקים במלאי פריטים מסוכנים, אבל מעולם לא השלימו את הקורס "Laboratory Safety & Hazardous Materials Protocol"? כוח האדם ירשום אותם לקורס. אף אגף לא היה יכול לענות על כך לבדו: המלאי נמצא בלוגיסטיקה וההדרכות בכוח האדם.

```sql
SELECT p.EmployeeID,
       p.EmployeeName,
       p.DepartmentName,
       w.WarehouseName,
       COUNT(*)                AS HazardousItems,
       SUM(ws.CurrentQuantity) AS HazardousUnits
FROM   vw_employee_logistics_profile p
JOIN   Warehouse      w  ON w.ManagerID    = p.EmployeeID
JOIN   WarehouseStock ws ON ws.WarehouseID = w.WarehouseID
JOIN   ConsumableItem ci ON ci.ItemID      = ws.ItemID
WHERE  ci.IsHazardous = 'Y'
  AND  ws.CurrentQuantity > 0
  AND  NOT EXISTS (
           SELECT 1
           FROM   Employee_Training et
           JOIN   TrainingCourse    tc ON tc.CourseID = et.CourseID
           WHERE  et.EmployeeID = p.EmployeeID
             AND  tc.CourseName = 'Laboratory Safety & Hazardous Materials Protocol'
       )
GROUP  BY p.EmployeeID, p.EmployeeName, p.DepartmentName, w.WarehouseName
ORDER  BY HazardousUnits DESC, p.EmployeeID;
```

**צילום 7 — תוצאת שאילתה 1.2 (25 שורות ראשונות מתוך 79)**

<img src="screenshots/07_view1_query2.png" alt="Query 1.2 result" width="100%">

**ממצא:** 79 מנהלים דורשים הדרכה. בראש הרשימה Dennis Diaz, האחראי ל־3 פריטים מסוכנים ול־1,083 יחידות.

---

## 14. מבט 2 — תפעול מחסנים

**שם:** `vw_warehouse_operations`  
**אגף:** לוגיסטיקה ורכש  
**תיאור:** שורה אחת לכל מחסן: מיקום, שם המנהל, דרגתו ומחלקתו, מספר פריטים במלאי, חוסרים, הזמנות פתוחות ועלות ההזמנות.  
**הצורך העסקי:** תמונת מצב תפעולית לכל מחסן, כולל המנהל שאליו פונים. לפני האינטגרציה היה לאגף רק ערך טקסט בשם המנהל.

**איך זה בנוי:** המלאי וההזמנות מסוכמים בנפרד לכל מחסן. `FILTER` סופר רק הזמנות פתוחות (`Pending`, `Approved`) ומוציא הזמנות מבוטלות מהעלות. `GREATEST(…, 0)` מונע ממלאי עודף בפריט אחד לקזז חוסר בפריט אחר.

```sql
CREATE OR REPLACE VIEW vw_warehouse_operations AS
WITH StockStats AS (
    SELECT ws.WarehouseID,
           COUNT(*) AS StockedItems,
           COUNT(*) FILTER (WHERE ws.CurrentQuantity < ci.MinStockThreshold) AS LowStockItems,
           SUM(GREATEST(ci.MinStockThreshold - ws.CurrentQuantity, 0))       AS UnitsMissing
    FROM   WarehouseStock ws
    JOIN   CatalogItem    ci ON ci.ItemID = ws.ItemID
    GROUP  BY ws.WarehouseID
),
OrderStats AS (
    SELECT DestinationWarehouseID AS WarehouseID,
           COUNT(*)       FILTER (WHERE OrderStatus IN ('Pending', 'Approved')) AS OpenOrders,
           SUM(TotalCost) FILTER (WHERE OrderStatus <> 'Cancelled')             AS OrderedCost
    FROM   PurchaseOrder
    GROUP  BY DestinationWarehouseID
)
SELECT w.WarehouseID,
       w.WarehouseName,
       w.BuildingLocation,
       e.FirstName || ' ' || e.LastName AS ManagerName,
       a.ManagementLevel,
       w.PhoneExtension,
       d.DepartmentID                   AS ManagerDepartmentID,
       d.DepartmentName                 AS ManagerDepartment,
       COALESCE(ss.StockedItems, 0)     AS StockedItems,
       COALESCE(ss.LowStockItems, 0)    AS LowStockItems,
       COALESCE(ss.UnitsMissing, 0)     AS UnitsMissing,
       COALESCE(os.OpenOrders, 0)       AS OpenOrders,
       COALESCE(os.OrderedCost, 0)      AS OrderedCost
FROM   Warehouse           w
JOIN   AdministrativeStaff a ON a.EmployeeID   = w.ManagerID
JOIN   Employee            e ON e.EmployeeID   = a.EmployeeID
JOIN   Department          d ON d.DepartmentID = e.DepartmentID
LEFT JOIN StockStats ss ON ss.WarehouseID = w.WarehouseID
LEFT JOIN OrderStats os ON os.WarehouseID = w.WarehouseID;
```

```sql
SELECT *
FROM   vw_warehouse_operations
ORDER  BY WarehouseID
LIMIT  10;
```

**צילום 8 — 10 שורות ראשונות מהמבט (מתוך 500)**

<img src="screenshots/08_view2_sample.png" alt="View 2 sample" width="100%">

### שאילתה 2.1 — מחסנים בחוסר ללא הזמנה בדרך

**השאלה:** אילו מחסנים נמצאים מתחת למלאי המינימום ואין להם אף הזמנה פתוחה? זו רשימת הטיפול היומית של איש הרכש, לפי חומרת החוסר, עם שם המנהל ומספר הטלפון.

```sql
SELECT WarehouseName,
       BuildingLocation,
       ManagerName,
       PhoneExtension,
       LowStockItems,
       UnitsMissing
FROM   vw_warehouse_operations
WHERE  LowStockItems > 0
  AND  OpenOrders = 0
ORDER  BY UnitsMissing DESC, WarehouseName;
```

**צילום 9 — תוצאת שאילתה 2.1 (11 שורות)**

<img src="screenshots/09_view2_query1.png" alt="Query 2.1 result" width="100%">

**ממצא:** 11 מחסנים דורשים הזמנה. החוסר הגדול ביותר הוא ב־Warehouse_326, שבו חסרות 44 יחידות.

### שאילתה 2.2 — רכש שנתי לפי מחלקה מול התקציב

**השאלה:** על כמה רכש בשנה אחראית כל מחלקה, דרך המחסנים שעובדיה מנהלים, וכמה זה ביחס לתקציב השנתי שלה? ההזמנות מכסות שלוש שנים (<span dir="ltr">2023–2025</span>) והתקציב הוא שנתי, ולכן משווים לממוצע שנתי.

```sql
WITH Period AS (
    SELECT COUNT(DISTINCT EXTRACT(YEAR FROM OrderDate)) AS Years
    FROM   PurchaseOrder
)
SELECT v.ManagerDepartment,
       COUNT(*)                                  AS Warehouses,
       SUM(v.OpenOrders)                         AS OpenOrders,
       SUM(v.OrderedCost)                        AS TotalOrderedCost,
       ROUND(SUM(v.OrderedCost) / p.Years, 2)    AS AvgYearlyCost,
       d.Budget                                  AS AnnualBudget,
       ROUND(100.0 * SUM(v.OrderedCost) / p.Years / d.Budget, 2) AS YearlyCostPct
FROM   vw_warehouse_operations v
JOIN   Department d ON d.DepartmentID = v.ManagerDepartmentID
CROSS  JOIN Period p
GROUP  BY v.ManagerDepartment, d.Budget, p.Years
HAVING SUM(v.OrderedCost) > 0
ORDER  BY TotalOrderedCost DESC
LIMIT  10;
```

**צילום 10 — תוצאת שאילתה 2.2 (10 המחלקות הראשונות)**

<img src="screenshots/10_view2_query2.png" alt="Query 2.2 result" width="100%">

**ממצא:** המחלקה Legal & Regulatory Compliance מובילה גם בסכום וגם ביחס לתקציב: 293,352.77 בשנה בממוצע, שהם 18.33% מהתקציב. במחלקות הנדסה עם תקציב גדול היחס נמוך מ־4%.

### מגבלות של נתוני המקור

| נושא | מה מצאנו | המשמעות |
|---|---|---|
| החזרות באיחור ופגומות | ל־4,017 השאלות יש אותו תאריך החזרה, 24.11.2026, וכולן סומנו `Damaged` ומאוחרות. הדבר מתאים לעדכון U3 של הקבוצה, שסגר השאלות פתוחות | אלה 4,017 מתוך 7,715 האיחורים. בלעדיהן שיעור האיחור הוא 32.9% (3,698 מתוך 11,225) ולא כמחצית |
| עלות הזמנה | `PurchaseOrder.TotalCost` אינו שווה לסכום שורות ההזמנה באף אחת מ־1,000 ההזמנות | המבט משתמש ב־`TotalCost` באופן עקבי. לא תיקנו נתון של האגף האחר |

---

## 15. גיבוי ושחזור

הקובץ [`backup3`](backup3) הוא גיבוי של בסיס הנתונים המשולב בפורמט custom של `pg_dump`. הוא כולל סכמה, נתונים, אילוצים, אינדקסים, טריגר ושני מבטים.

**איך בדקנו:** שחזרנו את הקובץ לשרת PostgreSQL חדש וריק. לכל טבלה ומבט השווינו את מספר השורות ואת טביעת האצבע (MD5) של התוכן, לפני הגיבוי ואחרי השחזור:

<div dir="ltr">

```text
backup3 restored into a separate, empty PostgreSQL container
PostgreSQL 18.6 (Debian 18.6-1.pgdg13+2) on x86_64-pc-linux-gnu, compiled by gcc (Debian 14.2.0-19) 14.2.0, 64-bit

object | rows | content in original = content in restored
migration.rowaudit                         18  MATCH
migration.staffmap                        800  MATCH
public.academicstaff                      500  MATCH
public.administrativestaff                500  MATCH
public.attendancerecord                 19465  MATCH
public.campusroom                         600  MATCH
public.catalogitem                       1100  MATCH
public.consumableitem                     550  MATCH
public.department                         500  MATCH
public.employee                          1000  MATCH
public.employee_training                15284  MATCH
public.equipmentloan                    15242  MATCH
public.fixedassetitem                     550  MATCH
public.purchaseorder                     1000  MATCH
public.purchaseorderline                19773  MATCH
public.storagezone                        600  MATCH
public.supplier                           464  MATCH
public.trainingcourse                     500  MATCH
public.vw_employee_logistics_profile      611  MATCH
public.vw_warehouse_operations            500  MATCH
public.warehouse                          500  MATCH
public.warehousestock                     800  MATCH
s1.txt s2.txt differ: char 1701, line 69

Schema definition: compared with pg_dump -s. 3 lines differ in spelling only.
PostgreSQL rewrites  x IN ('a','b')  from  (ARRAY['a','b'])::text[]  to
ARRAY['a'::text,'b'::text]  when a dump is restored. The meaning is the same.
```

</div>

כל צילומי המסך של תוצאות השאילתות בדוח זה צולמו על בסיס הנתונים **המשוחזר**.

---

## 16. הוראות הרצה

כל הפקודות מיועדות ל־PowerShell, מתיקיית השורש של הפרויקט, כשהקונטיינר `PostgreSQL_DB` פועל (`docker compose up -d`). הן יוצרות בסיסי נתונים חדשים ואינן נוגעות בבסיס הנתונים של השלבים הקודמים.

### אפשרות א׳ — שחזור התוצר הסופי

```powershell
docker cp "DBProject_1532_8415\שלב ג\backup3" PostgreSQL_DB:/tmp/backup3
docker exec PostgreSQL_DB sh -c 'createdb -U $POSTGRES_USER college_stage_c'
docker exec PostgreSQL_DB sh -c 'pg_restore -U $POSTGRES_USER -d college_stage_c --no-owner /tmp/backup3'
```

ב־pgAdmin לוחצים לחיצה ימנית על Databases ובוחרים Refresh, ואז פותחים Query Tool על `college_stage_c`.

### אפשרות ב׳ — ביצוע האינטגרציה מהתחלה

נדרש גם קובץ הגיבוי `stage2/backup2.sql` מהמאגר של הקבוצה השנייה ([DBProject_0837_0199](https://github.com/tuduboom/DBProject_0837_0199), מאגר פרטי). הקובץ אינו נכלל במאגר שלנו. יש להניח אותו בתיקיית השורש בשם `logistics_backup2`.

**1. שחזור שני הגיבויים לבסיס נתונים אחד:**

```powershell
docker cp "DBProject_1532_8415\שלב ב\backup2" PostgreSQL_DB:/tmp/hr_backup2
docker cp "logistics_backup2" PostgreSQL_DB:/tmp/logistics_backup2
docker exec PostgreSQL_DB sh -c 'createdb -U $POSTGRES_USER college_integration'
docker exec PostgreSQL_DB sh -c 'pg_restore -U $POSTGRES_USER -d college_integration --no-owner --no-privileges --exit-on-error /tmp/hr_backup2'
docker exec PostgreSQL_DB sh -c 'pg_restore -U $POSTGRES_USER -d college_integration --no-owner --no-privileges --exit-on-error /tmp/logistics_backup2'
```

**2. אינטגרציה ומבטים:**

```powershell
docker cp "DBProject_1532_8415\שלב ג\Integrate.sql" PostgreSQL_DB:/tmp/Integrate.sql
docker cp "DBProject_1532_8415\שלב ג\Views.sql" PostgreSQL_DB:/tmp/Views.sql
docker exec PostgreSQL_DB sh -c 'psql -U $POSTGRES_USER -d college_integration -v ON_ERROR_STOP=1 -f /tmp/Integrate.sql'
docker exec PostgreSQL_DB sh -c 'psql -U $POSTGRES_USER -d college_integration -v ON_ERROR_STOP=1 -f /tmp/Views.sql'
```

**3. בדיקה:**

```powershell
docker cp "DBProject_1532_8415\שלב ג\tests\verify_integration.sql" PostgreSQL_DB:/tmp/verify_integration.sql
docker exec PostgreSQL_DB sh -c 'psql -U $POSTGRES_USER -d college_integration -f /tmp/verify_integration.sql'
```

**4. יצירת גיבוי חדש:**

```powershell
docker exec PostgreSQL_DB sh -c 'pg_dump -U $POSTGRES_USER -Fc -d college_integration -f /tmp/backup3'
docker cp PostgreSQL_DB:/tmp/backup3 backup3_new
```

---

## 17. קובצי השלב

| קובץ | תוכן |
|---|---|
| [`Integrate.sql`](Integrate.sql) | סקריפט האינטגרציה |
| [`Views.sql`](Views.sql) | שני מבטים וארבע שאילתות |
| [`backup3`](backup3) | גיבוי בסיס הנתונים המשולב |
| [`External_DSD.erdplus`](ERD%26DSD/External_DSD.erdplus) | DSD של אגף הלוגיסטיקה |
| [`External_ERD.erdplus`](ERD%26DSD/External_ERD.erdplus) | ERD של אגף הלוגיסטיקה |
| [`Integrated_ERD.erdplus`](ERD%26DSD/Integrated_ERD.erdplus) | ERD משולב |
| [`Integrated_DSD.erdplus`](ERD%26DSD/Integrated_DSD.erdplus) | DSD משולב |
| [`verify_integration.sql`](tests/verify_integration.sql) | 16 בדיקות שלמות |
| [`new_links_test.sql`](tests/new_links_test.sql) | בדיקת המפתחות הזרים החדשים |
| [`external_queries_adapted.sql`](tests/external_queries_adapted.sql) | חמש השאילתות המותאמות של הלוגיסטיקה |
| [`check_diagrams.py`](tests/check_diagrams.py) | השוואת התרשימים לבסיס הנתונים |
| [`tests/results`](tests/results) | פלט אמיתי של הבדיקות |

</div>
