# مجلد rating: التقييم بعد الشحن

بعد ما تخلص جلسة الشحن، كل طرف يقيّم الثاني بالنجوم (من ١ إلى ٥) ونص اختياري:

| مين يقيّم | مين/وش يتقيّم | من وين | الـ API |
|---|---|---|---|
| **EV Driver** | المحطة | زر **Rate this station** في My bookings، أو تحت الفاتورة في شاشة الشحن | `POST /api/bookings/{id}/rating` |
| **Station Owner** | السائق | صفحة **Rate drivers** في الرئيسية | `POST /api/owner/sessions/{id}/rating` |

## القاعدة المهمة: ما تقدر تقيّم وأنت ما شحنت

الزر ما يطلع إلا إذا الـ API قال `canRate = true`، والـ API يقولها بس إذا:

1. **الجلسة خلصت** (الحجز انتهى وقته، أو السائق أنهاه، أو امتلت البطارية، أو انلغى بعد ما شحن).
2. **وفعلاً شحن** — على الأقل دقيقة وحدة محسوبة (`UsedMinutes > 0`).
3. **وما قيّم قبل** — كل طرف يقيّم مرة وحدة بس لكل جلسة.

القاعدة مكتوبة في مكان واحد بالـ API: `Booking.CanBeRated` و `Booking.Rate(...)` في
`VoltHub.Domain/Entities/Booking.cs`. التطبيق ما يحسب شي بنفسه، يقرأ `canRate` بس.
حتى لو أحد أرسل الطلب من Swagger على حجز ما خلص، الـ API يرفضه بـ 400:
"You can rate this once the charging session is over."

## وين تطلع التقييمات

| الشاشة | وش تعرض |
|---|---|
| صفحة المحطة (`StationDetailsPage`) | متوسط النجوم وعدد التقييمات وآخر التعليقات — للكل حتى بدون تسجيل دخول |
| My profile للسائق | "Your rating from station owners": متوسطه وش كتبوا عنه أصحاب المحطات |
| My station status لصاحب المحطة | متوسط كل مكان تحت اسمه |
| Rate drivers | جنب اسم كل سائق: متوسطه من أصحاب المحطات الثانيين، عشان تعرف مين جاي لك |

## الملفات، وترتيب قراءتها

```
rating/
├── rating_sheet.dart            ١. الورقة اللي تطلع من تحت: نجوم + نص + زر Send rating
├── ratings_panel.dart           ٢. بلوك يحمّل التقييمات ويعرضها (صفحة المحطة والبروفايل)
└── widgets/
    ├── star_picker.dart         ٣. خمس نجوم كبار تضغط عليها، وكلمة تحتها (Bad, Good...)
    ├── star_row.dart            ٤. نجوم للعرض بس، تدعم النص نجمة (4.5)
    ├── rating_tile.dart         ٥. تقييم واحد في القائمة: الاسم، النجوم، التعليق، التاريخ
    ├── my_rating_line.dart      ٦. "Your rating ★★★★☆" على كرت انقيّم خلاص
    └── rate_button.dart         ٧. زر "Rate this station" / "Rate the driver"
```

وقطع خارج المجلد:

| الملف | وش فيه |
|---|---|
| `lib/core/rating.dart` | الموديلات: `Rating`, `RatingSummary`, `OwnerSession` |
| `lib/core/api_client.dart` | `stationRatings`, `rateStation`, `myDriverRatings`, `ownerSessions`, `rateDriver` |
| `station_owner/sessions/rate_drivers_page.dart` | صفحة Rate drivers لصاحب المحطة |
| `station_owner/sessions/widgets/owner_session_card.dart` | كرت جلسة وحدة في Rate drivers |

## ليش `RatingSheet` ما تعرف مين تقيّم؟

نفس الورقة تخدم الطرفين. الصفحة اللي تفتحها تعطيها دالة `send`:

```dart
RatingSheet.show(
  context,
  title: 'Rate Abdali Hub',
  subtitle: '...',
  hint: '...',
  send: (stars, comment) => _api.rateStation(bookingId: id, stars: stars, comment: comment),
);
```

صاحب المحطة يعطيها `_api.rateDriver(...)` بدالها. الورقة ترجع الـ `Rating` اللي انحفظ،
أو `null` لو انقفلت بدون إرسال. لو الـ API رفض (مثلاً قيّمت قبل) الرسالة تطلع داخل الورقة وما تنقفل.

## من وين تجي البيانات

```
POST /api/bookings/{id}/rating           (السائق)
POST /api/owner/sessions/{id}/rating     (صاحب المحطة)
        ▼
RatingsController ─► RatingService ─► Booking.Rate(...)  (القاعدة)
        ▼
جدول Ratings في SQL Server  (BookingId, Target = Station/Driver, AuthorId, Stars, Comment)
```
