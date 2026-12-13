# מדריך העלאה ל-Google Play Console — בדיקה סגורה (Closed Testing 14 ימים)

> **מטרה:** לפתוח היום בדיקה סגורה למשפחה וחברים קרובים כדי להפעיל את **שעון 14 הימים הרצופים** של גוגל ולאסוף פידבק אמיתי ממתפללים.

---

## קבצים מוכנים להפצה
- **קובץ ההתקנה (App Bundle):** `siddur_app/build/app/outputs/bundle/release/app-release.aab` (גרסה `1.0.0+5`)
- **אייקון לחנות (`512×512`):** `play_store_assets/icon_512.png`
- **תמונת כותרת (`1024×500` Feature Graphic):** `play_store_assets/feature_graphic_1024x500.png`
- **צילומי מסך לטלפון:** `play_store_assets/screenshots/*.png`

---

## שלב 1: הפעלת כתובת מדיניות פרטיות (פעם אחת, חצי דקה)
קובץ מדיניות הפרטיות כבר קיים בריפוזיטורי בתיקייה `docs/privacy-policy.html`.
באתר GitHub:
1. היכנס ל-`https://github.com/bnq9705-creator/siddur/settings/pages`
2. תחת **Build and deployment** בחר **Source: Deploy from a branch**.
3. בחר Branch: `shortcuts-test` (או `main` אם מיזגת) ותיקייה: `/docs`, ולחץ **Save**.
4. תוך דקה כתובת המדיניות תהיה פעילה ב-URL:
   `https://bnq9705-creator.github.io/siddur/privacy-policy.html`

---

## שלב 2: טקסטים מוכנים להדבקה ב-Store Listing (עברית)

* **App name (שם האפליקציה — עד 30 תווים):**
  `תהלת ה׳ — סידור חב״ד`

* **Short description (תיאור קצר — עד 80 תווים):**
  `סידור תהלת ה׳ לחול ומועדים, תניא יומי, תהילים, זמני היום ומצפן לפי מנהג חב״ד`

* **Full description (תיאור מלא):**
```text
סידור "תהלת ה׳" בנוסח האריז״ל (מנהג חב״ד ליובאוויטש) — מותאם במיוחד לימי חול ולמועדים בצורה נקייה, נוחה ומדויקת לפי לוח כולל חב״ד.

מה כולל הסידור?
• תפילות יומיות מותאמות ליום ולשעה: שחרית, מנחה, ערבית, קריאת שמע על המיטה וברכת המזון — כולל דילוגים אוטומטיים לפי היום (תחנון/אין תחנון, והוא רחום, אבינו מלכנו, יעלה ויבוא, על הנסים, משיב הרוח / טל ומטר, הלל, סליחות לתעניות, קריאת התורה לשני וחמישי/ר״ח/חוה״מ/חנוכה/פורים, הושענות, מוסף, לדוד ה׳ אורי וספירת העומר).
• תניא יומי (חת״ת): מכוון ללוח השנה החסידי מי״ט כסלו (שנה פשוטה ומעוברת) עם סימון החלק היומי במדויק.
• תהילים יומי ומקונן: חלוקה חודשית (כולל צירוף יום ל׳ בחודש חסר), חלוקה שבועית, סידור לפי פרקים וה׳ ספרים, אלול–תשרי בעונתו, פרק הרבי שליט״א מה״מ ופרקי יום הולדת אישיים הניתנים לסידור וגרירה.
• זמני היום לפי שיטת אדמו״ר הזקן (בעל התניא) בהתאם למיקום וגובה.
• מצפן תפילה מדויק לכיוון ירושלים (בית המקדש) ול-770.
• מפתח הסידור המלא: גישה מיידית לחנוכה, פורים, הגדה של פסח, קידוש לבנה, ברכת הנהנין, שבע ברכות, סליחות ותפילת הדרך.
• גלילה רציפה או דפדוף עמוד-אחר-עמוד עם זום ותזכורות חכמות (קריאת שמע, עומר, תניא ונרות שבת).

האפליקציה אינה מציגה פרסומות ואינה מיועדת לשימוש בשבת וביום טוב.
תשורה לכבוד חתונת מנחם מענדל ורבקה נמירובסקי • י״ט טבת תשפ״ז — בניין עדי עד!
```

* **Default language:** `Hebrew (he-IL)`
* **Category (קטגוריה):** `Books & Reference` (ספרים ומקורות עזר) או `Lifestyle`
* **Email:** `siddurth770@gmail.com` (גם חשבון ההעלאה ל-Google Play Console)

---

## שלב 3: הצהרות פרטיות, תוכן והגדרות (App Content)

1. **Privacy Policy:** הדבק את הכתובת `https://bnq9705-creator.github.io/siddur/privacy-policy.html`
2. **App access (גישה לאפליקציה):** `All functionality is available without special access` (כל התכונות זמינות ללא התחברות).
3. **Ads (פרסומות):** `No, my app does not contain ads`.
4. **Content rating (דירוג גילאים):** בחר קטגוריית `Reference, News or Educational` -> ענה `No` לכל שאלות אלימות/הימורים/מין/תוכן גס -> תקבל דירוג `PEGI 3 / Everyone`.
5. **Target audience:** סמן `13–15, 16–17, 18 and over` (שלא יסומן כ"מיועד לילדים מתחת ל-13", כדי לא לדרוש דרישות "Designed for Families" מיותרות, או `18+` / `13+`).
6. **Data safety (בטיחות מידע):**
   * Does your app collect or share any of the required user data types? -> **Yes** (עקב שימוש במיקום וב-Firebase Analytics).
   * Is all of the user data collected by your app encrypted in transit? -> **Yes**.
   * Do you provide a way for users to request that their data is deleted? -> **Yes** (לשלוח מייל ל-`siddurth770@gmail.com`, או דרך קישור מדיניות הפרטיות).
   * סוגי מידע לסמן כ-**Collected** (לא Shared):
     * `Location -> Approximate location` ו-`Precise location` (`Collected` = Yes, `Optional` = Yes, `Purpose` = App functionality — זמני היום ומצפן).
     * `Personal info -> Email address` / `User IDs` (`Optional` — רק למי שבוחר להתחבר).
     * `App activity / Diagnostics` (`Firebase Analytics`).

---

## שלב 4: בדיקה סגורה (Closed Testing) והרצת שעון ה-14 ימים
1. בתפריט הצד של Play Console היכנס ל-**Testing -> Closed testing**.
2. לחץ **Manage track** (על המסלול הקיים `Alpha` או צור מסלול סגור חדש).
3. בלשונית **Countries/regions**: הוסף את **Israel** (ומומלץ גם **United States** וכל המדינות אם יש משפחה בחו״ל).
4. בלשונית **Testers**:
   * צור רשימת אימיילים (`Email list`) והוסף לפחות **15–20 כתובות Gmail** של משפחה וחברים קרובים (צריך לפחות 12 בודקים שבאמת מאשרים הצטרפות, ולכן תמיד עדיף להכניס 15–20!).
   * שמור והעתק את ה-**Join on Android / Join on the web link**.
5. בלשונית **Releases**: לחץ **Create new release**, בחר ב-App signing של גוגל (`Use Google-generated key` או הקיים), העלה את:
   `siddur_app/build/app/outputs/bundle/release/app-release.aab`
   תן הערות גרסה קצרות (למשל `גרסת בדיקה ראשונה לחתונה — תפילות חול ומועדים, תניא ותהילים`) ושלח לסקירה (**Publishing overview -> Send changes for review**).
6. **חשוב ל-14 ימים:** ברגע שגוגל מאשרת את הבדיקה הסגורה (בדרך כלל 24–72 שעות), שלח את הקישור למשפחה ולחברים שילחצו **Become a tester** ויתקינו מהחנות. שעון ה-14 ימים מתחיל מרגע שלפחות 12 בודקים הצטרפו בפועל והתקינו!
