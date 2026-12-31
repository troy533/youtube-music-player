# YouTube Music Player

אפליקציית אייפון פשוטה שמנגנת את YouTube Music הרשמי בתוך האפליקציה, עם התחברות לחשבון Google.

האפליקציה לא מורידה שירים. היא משתמשת בנגן הרשמי של YouTube Music, ולכן צריך חיבור לאינטרנט וחשבון YouTube Music (חינמי או Premium).

## איך מקבלים את קובץ ה-IPA

1. עבור ללשונית **Actions** בריפו: https://github.com/troy533/youtube-music-player/actions
2. בחר את **Build IPA** ולחץ **Run workflow** (או פשוט דחוף קוד ל-`main`).
3. המתן כ-5 דקות. ה-Workflow רץ על מחשב מק עם Xcode ובונה את האפליקציה.
4. בסוף הריצה, הורד את הקובץ **YouTubeMusicPlayer-ipa** מתוך עמוד הריצה (חלק בשם Artifacts).
5. פתח את קובץ ה-ZIP שהורדת, ובתוכו יש `YouTubeMusicPlayer.ipa`.

## איך מתקינים על האייפון

האפליקציה נבנית בלי חתימה של Apple (אין חשבון מפתח). לכן מתקינים אותה בכלי sideload, לדוגמה:

- **AltStore** (Windows/Mac) – מומלץ
- **Sideloadly** (Windows/Mac)
- **TrollStore** (בגרסאות iOS מסוימות)

הערה: אפליקציה לא חתומה פגה אחרי 7 ימים, ואז צריך להתקין אותה שוב. זו מגבלה של אפל, לא של האפליקציה.

## מה יש באפליקציה

- מסך מלא של `music.youtube.com` עם התחברות לחשבון Google.
- נגינה ברקע ובמסך נעול (כשמפעילים שיר).
- כפתור "נסה שוב" אם אין חיבור לאינטרנט.
- קישורים חיצוניים נפתחים ב-Safari.

## מבנה הפרויקט

- `Sources/` – קוד האפליקציה (SwiftUI + WKWebView)
- `App/Info.plist` – הגדרות האפליקציה, כולל נגינה ברקע
- `project.yml` – הגדרות XcodeGen שיוצרות את פרויקט ה-Xcode
- `.github/workflows/build-ipa.yml` – ה-Workflow שבונה את ה-IPA על macOS
