# مجلد station_owner: شاشات صاحب المحطة

كل ما يراه **Station Owner** بعد تسجيل الدخول: الصفحة الرئيسية، وصفحة حالة محطاته، وتقييم السائقين، ولوحة الأرباح.

| الشاشة | من أين تُفتح | ماذا تعرض |
|---|---|---|
| الصفحة الرئيسية | بعد تسجيل الدخول | القائمة: My profile، Search for station، Add station، My station status، Rate drivers، Earnings، Dashboard |
| My station status | "My station status" في الرئيسية | كل مكان سجّله: حالة الاعتماد، متوسط تقييم السائقين له، حالة كل منصة الآن، وحجوزات اليوم |
| Rate drivers | "Rate drivers" في الرئيسية | جلسات الشحن اللي **خلصت وفعلاً شحنت** في أماكنه، ويقيّم كل سائق بالنجوم ونص — اقرأ `features/rating/README.md` |
| Dashboard | "Dashboard" تحت "Earnings" | أرباح كل محطة وبيت **هذا الشهر** على شكل Bar Chart، وأوقات الذروة |

## متى يظهر زر Dashboard

يظهر فقط إذا كان عند صاحب المحطة **5 أماكن معتمدة أو أكثر** (المحطات والبيوت معاً).

- القاعدة مكتوبة في الـ API مرة واحدة: `StationOwnerPolicy.DashboardMinPlaces = 5`.
- الرئيسية تسأل `GET /api/owner/status` وتقرأ `dashboardUnlocked`، ولا تحسب شيئاً بنفسها.
- حتى لو فتح أحد الرابط مباشرة، الـ API يرفض `GET /api/owner/dashboard` برسالة واضحة إذا عنده أقل من 5.

## الملفات، وترتيب قراءتها

```
station_owner/
├── station_owner_home_page.dart          ١. الرئيسية: تسأل الـ API هل يظهر Dashboard
├── owner_formats.dart                    ٢. كتابة المبالغ والأيام: 6,707.04 و "1 – 14 Sep 2026"
├── status/
│   ├── my_station_status_page.dart       ٣. صفحة الحالة: الملخص فوق، ثم بطاقة لكل مكان
│   └── widgets/
│       └── place_status_card.dart        ٤. مكان واحد: متوسط النجوم، المنصات الآن وحجوزات اليوم
├── sessions/
│   ├── rate_drivers_page.dart            ٤ب. Rate drivers: الجلسات المنتهية، To rate / All
│   └── widgets/
│       └── owner_session_card.dart       ٤ج. جلسة وحدة: السائق ومتوسطه، المكان، الوقت، اللي كسبته، وزر التقييم
└── dashboard/
    ├── dashboard_page.dart               ٥. لوحة الأرباح: المجموع، ثم الرسمان
    └── widgets/
        ├── earnings_bar_chart.dart       ٦. أرباح كل مكان: أعمدة أفقية
        └── busy_hours_chart.dart         ٧. أوقات الذروة: عمود لكل ساعة
```

وقطعتان مشتركتان خارج المجلد:

| الملف | ماذا يفعل | من يستخدمه |
|---|---|---|
| `lib/core/owner.dart` | شكل البيانات: `OwnerStatus` و `OwnerDashboard` | الصفحتان والرئيسية |
| `lib/widgets/bay_status_dot.dart` | النقطة الملونة: Available now / In use until / Closed now / Out of service | هذه الصفحة، وبطاقة المنصة في صفحة الحجز |

## من أين تأتي البيانات

```
my_station_status_page.dart  ──►  ApiClient.ownerStatus()     ──►  GET /api/owner/status
dashboard_page.dart          ──►  ApiClient.ownerDashboard()  ──►  GET /api/owner/dashboard
rate_drivers_page.dart       ──►  ApiClient.ownerSessions()   ──►  GET /api/owner/sessions
                             ──►  ApiClient.rateDriver()      ──►  POST /api/owner/sessions/{id}/rating
                                                                        │
                                                        OwnerService (الـ API) ──► SQL Server
```

- **الحالة الآن** تُحسب بنفس الكود الذي يستخدمه الحجز (`BookingSchedule.NowStatus`)، فالسائق وصاحب المحطة يريان نفس الشيء.
- صفحة الحالة **تُحدَّث وحدها كل دقيقة** وهي مفتوحة، وبالسحب للأسفل.
- **الأرباح** = مبلغ الشحن الذي يدخل محفظة صاحب المحطة عند انتهاء الحجز، أو الجزء المستخدم إذا ألغى السائق. رسوم الحجز (0.50) للمنصة ولا تُحسب.
- "هذا الشهر" من أول الشهر إلى الآن، حسب **وقت استلام المبلغ** (`SettledAt`)، لذلك المجموع يطابق محفظة Earnings.

## الـ Bar Chart

- الأعمدة **أفقية** حتى تبقى أسماء الأماكن الطويلة مقروءة على الجوال.
- الأعلى ربحاً في الأعلى، وقيمة كل عمود مكتوبة عند طرفه، فلا حاجة لمحور أرقام.
- أيقونة المحطة ⚡ أو البيت ⌂ بجانب كل اسم تفرّق بين النوعين بدون الاعتماد على اللون.
- طول أطول عمود محسوب بحيث تبقى قيمته ظاهرة بجانبه، فلا يُقص أي رقم على الشاشات الضيقة.
- لون الأعمدة `chartBar` في `theme/app_colors.dart`، وتم فحصه بأداة التحقق من الألوان للوضعين الفاتح والداكن.

## أوقات الذروة (Busy hours)

عمود لكل ساعة من 00 إلى 23، طوله = عدد المنصات المشغولة في تلك الساعة **في يوم عادي من هذا الشهر**.

- الحساب في الـ API: `OwnerService.BusyHours`. مثال: منصتان مشغولتان من 09:00 إلى 10:00 في يوم واحد من 10 أيام = 0.2 للساعة 9.
- تُحسب فقط الساعات التي **انتهت فعلاً**، حتى لا ينخفض المتوسط بسبب ساعات اليوم التي لم تأتِ بعد.
- الحجز الملغي يُحسب فقط للوقت الذي شغل فيه المنصة قبل الإلغاء.
- فوق الرسم سطر يقول أكثر ساعة ازدحاماً. اضغط على أي عمود (أو اسحب إصبعك على الرسم) لتقرأ ساعته، وتبهت باقي الأعمدة. اضغط نفس العمود مرة ثانية للرجوع.
- تم التحقق من الأرقام بحساب مستقل من جدول Bookings مباشرة، وتطابقت الساعات الـ 24 كلها.

## البيانات التجريبية

حتى يظهر الرسم بوضوح، الـ API يضيف بيانات تجريبية عند التشغيل إذا كان `Seed:DemoData` = `true` في `appsettings.Development.json`:

- 5 سائقين تجريبيين (`demo.omar` و `demo.lina` و `demo.yousef` و `demo.rania` و `demo.faisal`)، كلمة المرور من `Seed:DemoDriverPassword`.
- حجوزات على كل مكان معتمد لكل يوم من هذا الشهر لم يُعبّأ بعد، والفلوس تتحرك مثل الحجز الحقيقي تماماً: السائق يدفع، الرسوم للأدمن، والأرباح لصاحب المحطة.
- الكود في `API Code/VoltHubAPI/VoltHub.Infrastructure/Persistence/Seed/DemoDataSeeder.cs`.
- لإيقافه: غيّر `DemoData` إلى `false`. ما أُضيف يبقى.
