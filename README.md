# سمَّعلي (Samma3ly)

منصّة موبايل مفتوحة المصدر لتحفيظ القرآن الكريم **للمعلّم والطالب** — تجمع بين
**التسميع الصوتي الأونلاين غير المتزامن** (مهام تسميع، تسجيلات صوتية، تقييم
وملاحظات زمنية، إشعارات فورية، وحسابات بجوجل) وبين **إدارة الحلقات والطلاب
والتقارير محلياً** (تتبّع الحفظ بالجزء والربع، الأهداف، التقويم الأسبوعي،
والنسخ الاحتياطي).

Built with Flutter, Supabase, and Drift — an open-source Quran memorization
platform supporting **Teacher & Student dual-role workflows**: asynchronous
online audio recitation submissions with timestamped feedback, 4-mode Quran
portion selection (surah/ayah, full surah, Mushaf pages, juz/quarters),
auto-synced local teacher records, offline individual & group (حلقات)
sessions, 4-criteria evaluation, goals, weekly calendar, reports, and local
JSON backup/restore.

## تحميل التطبيق

آخر إصدارات APK متاحة دايماً من [صفحة الإصدارات (Releases)](https://github.com/Abd-Alrahman-Saed/Samma3ly/releases) — نزّل ملف `.apk` وثبّته مباشرة على جهاز أندرويد.

## المزايا

### 1. التسميع الصوتي الأونلاين (للمعلّم والطالب)
- **حساب سحابي بحساب جوجل (Google Sign-In)** مع دعم وضع **المعلّم** ووضع **الطالب** (وإمكانية التبديل بين الدورين Dual-Role) وملف شخصي قابل للتعديل (الاسم ورقم الهاتف).
- **ربط آمن بين المعلّم والطالب** عبر كود دعوة (8 رموز) مع موافقة المعلّم وربط 1-إلى-1 بملف الطالب المحلي.
- **مهام تسميع بـ 4 أنماط قرآنية:** سورة وآيات، سورة كاملة، صفحات المصحف (1–604)، أو جزء وأرباع (30 جزءاً × 8 أرباع) مع أسماء السور العربية الكاملة.
- **مسجّل صوتي للطالب مع مسودات محلية:** معاينة التسجيل، إضافة ملاحظات للمعلّم، حفظ كمسودة وإعادة فتحها وتعديلها في أي وقت، ورفع صوتي قابل للاستئناف (Direct PUT / TUS).
- **مساحة تقييم متكاملة للمعلّم:** تشغيل الصوت المخزَّن مؤقتاً (مع التحكم بالسرعة `0.75×`–`1.5×` و±5 ثوانٍ)، **ملاحظات زمنية** مرتبطة بلحظة التلاوة مع إيقاف مؤقت تلقائي أثناء الكتابة، تقييم بالـ **Sliders من 0 إلى 10** لـ 4 معايير (الحفظ، التجويد، الطلاقة، الدقة)، قرار **اجتاز / يُعاد**، وعرض ملاحظات التسميع السابق تلقائياً عند الإعادة.
- **عرض منظَّم لتفاصيل التقييم عند الطالب:** الدرجة النهائية والتقدير، 4 بطاقات مستقلّة بأشرطة تقدّم لكل معيار، الانتقال الزمني المباشر للملاحظات، وحفظ نسخة محلية من التلاوة.
- **مزامنة تلقائية مع السجل المحلي للمعلّم:** كل تقييم أونلاين منشور يتزامن تلقائياً في سجل جلسات المعلّم وتقاريره مع شارة `أونلاين`.
- **إشعارات وتحديثات لحظية (Realtime & Push)** مع سياسة حذف تلقائي للصوت لحماية الخصوصية وسعة التخزين.

### 2. إدارة الحلقات والطلاب والتقارير (أوفلاين / محلي)
- إدارة الطلاب والحلقات (المجموعات) وتسجيل جلسات حضورية (أوفلاين) فردية وجماعية.
- تتبّع الحفظ بالجزء والربع مع أهداف قابلة للمتابعة.
- جدول أسبوعي متكرر للحلقات، وتقويم أسبوعي موحَّد لكل الجلسات.
- تذكيرات محلية قابلة للتخصيص لمواعيد المراجعة والحلقات.
- تقارير عامة وتقرير مفصَّل لكل طالب قابل للمشاركة.
- نسخ احتياطي واستعادة محلية (JSON).
- عربي بالكامل (RTL)، خط Cairo، وتصميم مخصَّص (راجع `docs/DESIGN_SPEC.md`).

## لقطات من التطبيق

<table>
<tr>
<td align="center" width="25%"><img src="Screenshots/Dashboard.jpeg" width="200"/><br/>الرئيسية</td>
<td align="center" width="25%"><img src="Screenshots/%D8%A7%D9%84%D8%AC%D9%84%D8%B3%D8%A7%D8%AA.jpeg" width="200"/><br/>الجلسات</td>
<td align="center" width="25%"><img src="Screenshots/%D8%B4%D8%A7%D8%B4%D8%A9%20%D8%A7%D9%84%D8%AC%D9%84%D8%B3%D8%A9.jpeg" width="200"/><br/>شاشة الجلسة</td>
<td align="center" width="25%"><img src="Screenshots/%D8%B4%D8%A7%D8%B4%D8%A9%20%D8%A7%D9%84%D8%AC%D9%84%D8%B3%D8%A9%202.jpeg" width="200"/><br/>شاشة الجلسة (تقييم)</td>
</tr>
<tr>
<td align="center"><img src="Screenshots/%D8%A7%D9%84%D8%AD%D9%84%D9%82%D8%A7%D8%AA.jpeg" width="200"/><br/>الحلقات</td>
<td align="center"><img src="Screenshots/%D9%85%D8%B9%D9%84%D9%88%D9%85%D8%A7%D8%AA%20%D8%A7%D9%84%D8%AD%D9%84%D9%82%D8%A9.jpeg" width="200"/><br/>معلومات الحلقة</td>
<td align="center"><img src="Screenshots/%D9%85%D9%88%D8%A7%D8%B9%D9%8A%D8%AF%20%D8%A7%D9%84%D8%AD%D9%84%D9%82%D8%A7%D8%AA.jpeg" width="200"/><br/>مواعيد الحلقات</td>
<td align="center"><img src="Screenshots/%D8%A7%D9%84%D8%B7%D9%84%D8%A7%D8%A8.jpeg" width="200"/><br/>الطلاب</td>
</tr>
<tr>
<td align="center"><img src="Screenshots/%D8%B5%D9%81%D8%AD%D8%A9%20%D8%A7%D9%84%D8%B7%D8%A7%D9%84%D8%A8.jpeg" width="200"/><br/>صفحة الطالب</td>
<td align="center"><img src="Screenshots/%D8%A7%D9%84%D9%85%D8%AD%D9%81%D9%88%D8%B8%20%D9%85%D9%86%20%D8%A7%D9%84%D9%82%D8%B1%D8%A2%D9%86.jpeg" width="200"/><br/>المحفوظ من القرآن</td>
<td align="center"><img src="Screenshots/%D8%B4%D8%A7%D8%B4%D8%A9%20%D8%A7%D9%84%D9%87%D8%AF%D9%81.jpeg" width="200"/><br/>شاشة الهدف</td>
<td align="center"><img src="Screenshots/%D8%A7%D9%84%D8%AA%D9%82%D9%88%D9%8A%D9%85%20%D8%A7%D9%84%D8%A7%D8%B3%D8%A8%D9%88%D8%B9%D9%8A.jpeg" width="200"/><br/>التقويم الأسبوعي</td>
</tr>
<tr>
<td align="center"><img src="Screenshots/%D8%A7%D9%84%D8%AA%D9%82%D8%A7%D8%B1%D9%8A%D8%B1.jpeg" width="200"/><br/>التقارير</td>
<td></td>
<td></td>
<td></td>
</tr>
</table>

## التقنيات

- [Flutter](https://flutter.dev) + [Riverpod](https://riverpod.dev) لإدارة الحالة و[`go_router`](https://pub.dev/packages/go_router) للتنقّل.
- [Supabase](https://supabase.com) (PostgreSQL مع Forced RLS، Auth عبر Google OAuth، Storage، Edge Functions بـ Deno، وRealtime).
- [Drift](https://drift.simonbinder.eu) (SQLite) للتخزين المحلي، مع نظام ترقية schema صارم (`v1`–`v11`).
- [Firebase Cloud Messaging (FCM)](https://firebase.google.com/docs/cloud-messaging) + `flutter_local_notifications` للإشعارات والتذكيرات.
- `record` و`just_audio` لتسجيل وتشغيل التلاوات الصوتية (AAC-LC / M4A) مع LRU Cache محلي.

## التشغيل والبناء محلياً

```bash
flutter pub get
dart run build_runner build
# تشغيل محلي بدون إعدادات سحابية (وضع التطوير/الأوفلاين):
flutter run

# أو تشغيل / بناء نسخة الأونلاين باستخدام ملف .env.prod (راجع .env.example):
flutter build apk --release --dart-define-from-file=.env.prod
```

## الاختبارات

```bash
flutter analyze --no-pub
flutter test --no-pub
```

راجع `docs/IMPLEMENTATION_PLAN.md` و`docs/online-recitation/` لتفاصيل المعمارية والقرارات التنفيذية، و`docs/DESIGN_SPEC.md` لنظام التصميم الكامل.

## تحديثات مستقبلية (Roadmap)

أفكار مطروحة للتطوير القادم — مرحِّبين بالمساهمة في أي منها:

- مزامنة الجلسات الحضورية (الأوفلاين) لتظهر تلقائياً في حساب الطالب الأونلاين.
- نسخة مخصَّصة لولي الأمر مع متابعة دورية للتقارير والتقدّم.
- نظام مراجعة ذكي مخصَّص لكل طالب.
- تسميع مباشر (Live audio sessions) بجانب التسميع الصوتي غير المتزامن.
- إمكانية ارتباط الطالب بأكثر من معلّم.
- نظام اختبارات ومجالس شرح متون وفقه وعقيدة للطالب.

## المساهمة

المشروع مفتوح المصدر ومرحِّب بالمساهمات — Issues وPull Requests مرحَّب
بيهم. لو بتضيف تعديلاً على الـschema (Drift أو Supabase)، التزم بانضباط
الترقية الموثَّق في `docs/IMPLEMENTATION_PLAN.md` و`supabase/migrations/`.

## الترخيص

[MIT](LICENSE)
