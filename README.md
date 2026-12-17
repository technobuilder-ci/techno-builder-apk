> ⚠️ **مستودع تجريبي (ديمو) — مش تطبيق حقيقي.**
> ده ناتج مولّد من «تكنو بيلدر» للاختبار بس: مشروع متجر تجريبي باسم وهمي، والـAPK اللي بيتبنى منه للعرض.
> البايبلاين الحقيقي بتاع كل مستخدم لسه ما اتعملش، وهيكون خاص ومعزول.

# متجر تكنو التجريبي

تطبيق متجر مبني بـ Flutter، مولَّد من **تكنو بيلدر**.
معرّف الحزمة: `com.technodeveloper.mtjr_tknw_altjryby`

## اللي جوّاه
- **الرئيسية**: منتجاتك من `assets/config.json`.
- **السلة**: كميات وإجمالي، وتأكيد الطلب.
- **طلباتي**: الطلبات اللي اتأكدت في الجلسة.
- **الإعدادات**: اسم التطبيق، الإصدار، وبطاقة Techno Developer.

> الطلبات بتتحفظ في ذاكرة التطبيق بس. مفيش سيرفر ولا دفع ولا إشعارات في النسخة دي.

## البناء على جهاز فيه Flutter
```bash
flutter --version          # 3.50.3 (المختبر) أو أحدث، مع Java 17
flutter create . --project-name mtjr_tknw_altjryby --org com.technodeveloper --platforms=android
flutter pub get
flutter build apk --release
```
الملف الناتج: `build/app/outputs/flutter-apk/app-release.apk`

## البناء على GitHub Actions (من غير جهاز)
1. اعمل ريبو جديد على GitHub وارفع الملفات دي كلها.
2. افتح تبويب **Actions** → **Build APK** → **Run workflow**.
3. لما يخلص، نزّل الـAPK من **Artifacts**.

السكربت موجود في `.github/workflows/build-apk.yml` وبيشتغل مجانًا على الريبو العام.

## تغيير الاسم أو الألوان أو المنتجات
كل حاجة في `assets/config.json`. لو غيّرت المنتجات، غيّر معاها ملفات `assets/products/p1.png` ... إلخ (أو سيب `image` فاضي).

---
Techno Developer — tikno.pi.pi@gmail.com
