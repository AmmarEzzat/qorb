# خطة تغيير اسم التطبيق إلى "قُرب" (qorb)

تتضمن هذه الخطة تعديل اسم التطبيق الظاهري للمستخدمين في كافة المنصات (أندرويد، آيفون، والويب) إلى الاسم الجديد **qorb** (قُرب).

## خيارات التعديل (مراجعة المستخدم مطلوبة)

> [!IMPORTANT]
> هناك مستويان لتغيير الاسم:
> 1. **الاسم الظاهري للتطبيق (App Display Name)**: وهو الاسم الذي يظهر تحت أيقونة التطبيق في الهاتف وفي شريط المتصفح (وهذا آمن تماماً وسريع وموصى به).
> 2. **اسم الحزمة البرمجية الداخلي (Package Name)**: وهو تغيير `name: shafy` في كود فلاتر، ومما يتطلب تعديل أكثر من 512 ملف استيراد داخلي.
>
> **المقترح**: سنقوم بتغيير الاسم الظاهري للتطبيق في كل المنصات ليكون **qorb** (قُرب) لضمان استقرار الكود بشكل كامل.

## التغييرات المقترحة (الاسم الظاهري)

### [1] منصة أندرويد (Android)
تعديل تسمية التطبيق في ملف المانيفست ليظهر بالاسم الجديد تحت الأيقونة.

#### [MODIFY] [AndroidManifest.xml](file:///D:/projects/shafy/android/app/src/main/AndroidManifest.xml)
- تغيير `android:label="shafy"` إلى `android:label="qorb"`.

---

### [2] منصة آي أو إس (iOS)
تعديل تسمية التطبيق المعروضة في شاشة الآيفون.

#### [MODIFY] [Info.plist](file:///D:/projects/shafy/ios/Runner/Info.plist)
- تغيير قيمة `CFBundleDisplayName` إلى `qorb`.
- تغيير قيمة `CFBundleName` إلى `qorb`.

---

### [3] منصة الويب (Web)
تعديل عنوان الصفحة والبيانات التعريفية لتطبيقات الويب التقدمية (PWA).

#### [MODIFY] [index.html](file:///D:/projects/shafy/web/index.html)
- تغيير `<title>شافي - shafy</title>` إلى `<title>قُرب - qorb</title>`.
- تغيير `<meta name="apple-mobile-web-app-title" content="shafy">` إلى `content="qorb"`.

#### [MODIFY] [manifest.json](file:///D:/projects/shafy/web/manifest.json)
- تغيير `"name": "shafy - شافي"` إلى `"name": "qorb - قرب"`.
- تغيير `"short_name": "shafy"` إلى `"short_name": "qorb"`.

## خطة التحقق (Verification Plan)
1. **بناء نسخة الويب**: عمل `flutter build web` للتأكد من تغيير العنوان بنجاح في المتصفح.
2. **الرفع لـ Firebase**: رفع التحديث الجديد لـ Firebase Hosting ليكون متاحاً بالاسم الجديد فوراً.
