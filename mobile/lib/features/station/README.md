# مجلد station: صفحة المحطة والحجز

شاشة واحدة يفتحها **الجميع** من الخريطة، بالضغط على الدبوس أو على السطر تحت الخريطة. تعرض المحطة ومنصاتها، وحالة كل منصة الآن، ومن متى لمتى كل منصة فاضية، ومنها يتم الحجز.

| من يفتحها | ماذا يرى |
|---|---|
| زائر لم يسجل دخول | معلومات المحطة، المنصات وأسعارها، وزر "Sign in" |
| EV Driver | كل شي: الحالة الآن، الأوقات الفاضية، والحجز |
| Admin أو Station Owner | معلومات المحطة والمنصات وأسعارها، و`DriversOnlyCard`: "Booking is for EV Drivers". ما يحجزون أصلاً |

**الحجز للـ EV Driver بس**، لأن الحجز هو اللي يشغّل المنصة (في Arduino Demo يجي معه رمز الـ Keypad اللي يشغّل اللمبة).
الصفحة تخفي الحجز عن غيره (`SessionUser.isEvDriver`)، والـ API يرفض حجزهم بـ 403 حتى لو جا من Swagger (`BookingService.CreateAsync`).

بعد تسجيل الدخول من هذه الصفحة يرجع المستخدم لنفس المحطة، لا للصفحة الرئيسية.

## قواعد الحجز، وأين تجد كل قاعدة في الكود

| # | القاعدة | أين |
|---|---|---|
| 1 | المحطة فيها عدة منصات شحن | `ChargingBay` في الـ API، و`day.bays` في `core/booking.dart` |
| 2 | السائق يحجز منصة، ويرى المتاحة وغير المتاحة | قسما "Available bays" و"Not available" في `station_details_page.dart` |
| 3 | معلومات المحطة، المنصات، حالة كل منصة الآن، الأوقات المتاحة | `StationInfoCard` و`BayCard` |
| 4 | فترات 15 دقيقة | `BookingPolicy.SlotMinutes = 15` في الـ API |
| 5 | ساعات عمل، والحجز داخلها فقط | `BookingSchedule.BookableRange` في الـ API، و`ChargerService.Validate` تجبر صاحب المحطة على ربع الساعة |
| 6 | يختار: التاريخ، المنصة، المدة، وقت البدء | `DayPicker`، `BayCard`، `DurationPicker`، `StartTimePicker` |
| 7 | حساب أوقات البدء تلقائياً | `ChargerAvailability.startTimes` في `core/booking.dart` |
| 8 | لا تداخل على نفس المنصة | التطبيق لا يعرض إلا وقتاً يسع الحجز كاملاً، والـ API يرفض أي تداخل (`HasOverlapAsync`) |
| 9 | مثال الحجز 10:00 → 11:00 | اختبار "the example" في `test/booking_test.dart` و`test/station_page_test.dart` |
| 10 | ملخص قبل التأكيد | `BookingSummarySheet` |
| 11 | رسالة تأكيد بعد الحجز | My bookings تفتح تلقائياً ورسالة "Booking confirmed" فوق والحجز الجديد أول واحد (`AppNavigator.afterBooking`)، وفي محطة فيها Keypad تطلع `BookingCodeSheet` قبلها |
| 12 | رمز Keypad من 6 أرقام لكل حجز على منصة لها لمبة، يشغّل لمبتها فقط ووقت الحجز فقط | `BookingCodeSheet` و`KeypadCodeBox` في التطبيق، و`KeypadCodeService` في الـ API (انظر القسم الأخير) |

## الملفات، وترتيب قراءتها

اقرأها بهذا الترتيب: من الشاشة الكاملة إلى القطع الصغيرة.

```
station/
├── station_details_page.dart        ١. الصفحة: تحمّل اليوم، تحفظ الاختيارات، ترسل الحجز
├── station_formats.dart             ٢. كتابة الأيام والمدد: Today، Wed 16، 1 h 30 min
└── widgets/
    ├── station_info_card.dart       ٣. أعلى الصفحة: الاسم، الساعات، العنوان، المالك
    ├── directions_button.dart       ٣ب. زر "Directions in Google Maps" داخل بطاقة المعلومات
    ├── sign_in_card.dart            ٤. لمن لم يسجل دخول
    ├── drivers_only_card.dart       ٤ب. للـ Admin والـ Station Owner: الحجز للـ EV Driver بس
    ├── day_picker.dart              ٥. Today، Tomorrow، Wed 16 ...
    ├── bay_card.dart                ٦. منصة واحدة: حالتها الآن، ومن متى لمتى فاضية
    ├── duration_picker.dart         ٧. المدة: من 15 دقيقة إلى 4 ساعات
    ├── start_time_picker.dart       ٨. أوقات البدء، صف لكل ساعة
    ├── pick_chip.dart               ٩. الزر الصغير الذي تستخدمه القطع ٥ و٧ و٨
    ├── booking_bar.dart             ١١. الشريط الثابت أسفل الصفحة وزر Review
    ├── booking_summary_sheet.dart   ١٢. ملخص الحجز وزر Confirm booking
    └── booking_code_sheet.dart      ١٣. بعد الحجز في محطة فيها Keypad: الرمز
```

والمربعات الستة للرمز نفسها في `lib/widgets/keypad_code_box.dart`، لأن صفحة My bookings تستخدمها أيضاً.
والعناوين الرمادية الصغيرة في `lib/widgets/section_title.dart`، لأن صفحة My spending تستخدمها أيضاً.

| الملف | مسؤول عن | من يستخدمه |
|---|---|---|
| `station_details_page.dart` | طلب اليوم من الـ API، الاختيارات الأربعة، فتح الملخص، إرسال الحجز، ثم الانتقال إلى My bookings | الخريطة `map_page.dart` |
| `station_formats.dart` | الأيام والمدة (الساعة والمبلغ والتاريخ العادي في `lib/core/formats.dart`) | الصفحة وكل القطع |
| `directions_button.dart` | يفتح Google Maps والطريق جاهز للمحطة أو البيت، للجميع حتى بدون تسجيل دخول. الرابط نفسه في `lib/core/google_maps.dart` | `StationInfoCard`، إذا المكان له إحداثيات |
| `bay_card.dart` | النقطة الملونة (Available now / In use until 11:00 / Closed now / Out of service) وسطر "Free" | الصفحة، مرة لكل منصة |
| `start_time_picker.dart` | أزرار أوقات البدء، صف لكل ساعة. الوقت غير الموجود يعني أنه محجوز | الصفحة |
| `booking_summary_sheet.dart` | المحطة، المنصة، التاريخ، البداية، النهاية، المدة، والمبلغ، وزر Top up إذا الرصيد لا يكفي | الصفحة |
| `booking_code_sheet.dart` | "Booking confirmed" مع رمز الـ Keypad ومتى يشتغل، وزر Go to my bookings. تبقى حتى يغلقها السائق | الصفحة، فقط إذا الحجز رجع ومعه `accessCode` |

## من أين تأتي البيانات

الصفحة لا تحسب الفترات الفاضية بنفسها. الـ API يحسبها، والصفحة تعرضها:

```
station_details_page.dart
      │  _api.availability(...)   ·   _api.createBooking(...)
      ▼
core/api_client.dart         GET /api/bookings/availability   ·   POST /api/bookings
      ▼
VoltHub API: BookingService ──► BookingSchedule.cs (يحسب الفترات الفاضية) ──► SQL Server (جدول Bookings)
```

شكل الرد لمنصة واحدة، وفيها حجز من 10:00 إلى 11:00:

```json
{
  "label": "Bay 1",
  "nowStatus": "InUse",
  "busyUntil": "11:00",
  "free":   [ { "from": "06:00", "to": "10:00" }, { "from": "11:00", "to": "23:00" } ],
  "booked": [ { "from": "10:00", "to": "11:00", "mine": false } ]
}
```

## كيف تُحسب أوقات البدء (القاعدة ٧)

داخل كل فترة فاضية، التطبيق يمشي كل 15 دقيقة، ويأخذ الوقت فقط إذا الحجز **كامل** ينتهي قبل نهاية الفترة:

```
الفترة الفاضية 06:00 – 10:00، والمدة ساعة:

06:00 ✅   06:15 ✅   ...   09:00 ✅
09:15 ❌  (ينتهي 10:15، بعد بداية الحجز التالي)
10:00 ❌   10:30 ❌  (داخل الحجز، فصف الساعة 10 لا يظهر أصلاً)
11:00 ✅   11:30 ✅
```

ولهذا لا يتداخل حجزان: التطبيق لا يعرض وقتاً متداخلاً، والـ API يرفض التداخل حتى لو جاء الطلب من Swagger.

## ماذا يحدث عند الضغط على "Confirm booking"

1. `BookingSummarySheet` تُغلق وترجع `true`.
2. `_book` ترسل `POST /api/bookings` بالمنصة ووقت البداية والنهاية.
3. الـ API يتحقق مرة ثانية: ربع ساعة، بين 15 دقيقة و4 ساعات، داخل ساعات العمل، ليس في الماضي، لا تداخل، والرصيد يكفي.
4. الـ API يخصم المبلغ من المحفظة ويحفظ الحجز في SQL Server، في SaveChanges واحد.
5. إذا الحجز رجع ومعه `accessCode` (محطة فيها Keypad) تظهر `BookingCodeSheet` أولاً، لأن الرمز لازم يبقى على الشاشة.
6. التطبيق ينتقل إلى My bookings: رسالة "Booking confirmed" فوق، والحجز الجديد أول واحد بإطار أخضر. زر الرجوع من هناك يفتح الصفحة الرئيسية (أو الخريطة)، ولا يرجع لصفحة المحطة.

## رمز الـ Keypad (محطة Arduino Demo)

كل لمبة على بورد الـ ESP32 تمثّل منصة في محطة Arduino Demo واسمها نفس اسم المنصة، والربط محفوظ في جدول `Leds` في قاعدة البيانات:
`Bay 1`، `Bay 2`، `Bay 3`. باقي المحطات ما لها لمبات، فحجوزاتها بدون رمز.

```
السائق يحجز Bay 1 من 16:00 إلى 17:00
      ▼
الـ API: BookingService يولّد رمز عشوائي من 6 أرقام ويحفظه في Bookings.AccessCode
      ▼
التطبيق: BookingCodeSheet تعرض الرمز، وMy bookings تعرضه إلى أن ينتهي الحجز
      ▼
الـ API كل 5 ثواني: KeypadCodeWorker يرسل للبورد رمز الحجز الشغّال الآن على كل لمبة
      POST /codes   Bay+1=482913&Bay+2=&Bay+3=     (قبل 16:00 وبعد 17:00 يكون Bay 1 فاضي)
      ▼
البورد: السائق يكتب الرمز على الـ Keypad ويضغط #  ──►  لمبة Bay 1 تشتغل
      ▼
17:00: الرمز يتمسح من البورد  ──►  اللمبة تطفي لحالها
```

- الرمز يشتغل على لمبة حجزه فقط، ومن بداية الحجز لنهايته فقط. قبلها أو بعدها الشاشة تقول "Wrong Code".
- الـ API يرسل الرمز للتطبيق ما دام الحجز شغّال أو جاي. بعد النهاية أو الإلغاء يرجع `accessCode` فاضي.

## ملاحظات تساعدك وأنت تقرأ

- **الوقت كرقم دقائق:** 600 تعني 10:00، و1440 تعني نهاية اليوم "24:00". الجمع والطرح عليها أسهل من DateTime.
- **"اليوم" من ساعة السيرفر:** أول طلب لا يرسل تاريخاً، فيجاوب الـ API عن اليوم حسب ساعته هو، لا حسب ساعة الجوال.
- **الحالة الآن غير اليوم المختار:** النقطة الملونة في `BayCard` دائماً عن هذه اللحظة، أما سطر "Free" فعن اليوم المختار.
- **الوقت المشطوب:** يعني أن الحجز من هذا الوقت يتداخل مع حجز، أو يتجاوز وقت الإغلاق، أو أن الوقت فات.
- **المنصة الوحيدة تُختار تلقائياً:** إذا منصة واحدة فقط فيها وقت فاضي، لا داعي أن يضغط عليها السائق.
