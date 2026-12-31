# VoltHub Flutter — مرجع كامل للكود

> الهدف: لما تبي تسوي شي جديد، تفتح هذا الملف وتعرف **وش موجود عندك جاهز** (موديلات، دوال API، ويدجتات، دوال تنسيق، ألوان) بدل ما تكتبه من الصفر.
>
> المشروع: `VoltHub/lib` — حوالي 16,412 سطر في 108 ملف: **١٩ صفحة** و**70 ويدجت**. آخر تحديث للتقرير: 2026-12-22 (الجوال يلقى اللابتوب بنفسه، وقبلها التقييم بعد الشحن).
>
> ملف الـ PDF (`VoltHub_Flutter_Code_Reference.pdf`) يطلع من هذا الملف: عدّل هنا ثم شغّل `python tool/build_reference_pdf.py` من مجلد `VoltHub`.

---

## الفهرس

1. [خريطة المجلدات](#1-خريطة-المجلدات)
2. [الإعداد: main.dart و ApiConfig والحزم](#2-الإعداد)
3. [قواعد عامة لازم تعرفها قبل أي شي](#3-قواعد-عامة)
4. [الألوان والثيم](#4-الألوان-والثيم)
5. [الموديلات (core)](#5-الموديلات-core)
   - [charger.dart](#51-corechargerdart) — `Charger`, `ChargingBay`, enums
   - [booking.dart](#52-corebookingdart) — `ChargerAvailability`, `BayAvailability`, `TimeWindow`, `BookingQuote`, `Booking`, `CancelPreview`
   - [charging.dart](#52ب-corechargingdart) — `ChargingSession` (شاشة الشحن المباشرة)
   - [spending.dart](#52ج-corespendingdart) — `DriverSpending`, `DaySpend`, `StationSpend`
   - [owner.dart](#53-coreownerdart) — `OwnerStatus`, `OwnerPlace`, `OwnerBay`, `NextBooking`, `OwnerDashboard`, `PlaceEarnings`
   - [rating.dart](#53ب-coreratingdart) — `Rating`, `RatingSummary`, `OwnerSession` (التقييم بعد الشحن)
   - [wallet.dart](#54-corewalletdart) — `Wallet`, `WalletTransaction`
   - [api_client.dart (موديلات)](#55-موديلات-داخل-api_clientdart) — `Session`, `SessionUser`, `NewBay`, `ApiException`
   - [location_service.dart](#56-corelocation_servicedart) — `LocationResult`, `LocationProblem`
   - [map_config.dart](#57-coremap_configdart) — `MapConfig` (مركز الخريطة الافتراضي)
   - [google_maps.dart](#58-coregoogle_mapsdart) — `googleMapsDirections`, `openGoogleMapsDirections` (الاتجاهات)
6. [الخدمات (Singletons)](#6-الخدمات-singletons)
   - [ApiClient](#61-apiclientinstance) — كل استدعاءات الـ API
   - [WalletStore](#62-walletstoreinstance)
   - [LocationService](#63-locationserviceinstance)
7. [دوال التنسيق الجاهزة](#7-دوال-التنسيق-الجاهزة)
8. [الويدجتات القابلة لإعادة الاستخدام](#8-الويدجتات-القابلة-لإعادة-الاستخدام)
9. [الصفحات — ١٩ صفحة، وين كود كل وحدة](#9-الصفحات)
   - [جدول سريع: كل صفحة وملفها](#91-جدول-سريع-كل-صفحة-ووين-كودها)
   - [الخريطة والمحطات](#92-الخريطة-والمحطات) · [الحساب](#93-الحساب) · [الصفحات الرئيسية](#94-الصفحات-الرئيسية-قالب-واحد-ثلاثة-أدوار)
   - [صفحات السائق](#95-صفحات-السائق) · [صاحب المحطة](#96-صفحات-صاحب-المحطة) · [الأدمن](#97-صفحات-الأدمن) · [المحفظة](#98-المحفظة-صفحة-واحدة-ثلاث-صيغ)
   - [شجرة التنقل: من يفتح من](#99-من-يفتح-من--شجرة-التنقل)
   - [فهرس كل ملفات الويدجتات](#910-فهرس-كل-ملفات-الويدجتات)
10. [التنقل حسب الدور](#10-التنقل-حسب-الدور)
11. [وصفات جاهزة (انسخ وعدّل)](#11-وصفات-جاهزة)
12. [ملاحظات وأشياء تنتبه لها](#12-ملاحظات)

---

## 1. خريطة المجلدات

```
lib/
├─ main.dart                      نقطة البداية: VoltHubApp → MapPage
├─ core/                          البيانات والمنطق (بدون واجهات)
│  ├─ api_config.dart             عنوان الـ API والـ timeout
│  ├─ api_finder.dart             الجوال يلقى اللابتوب في الواي فاي بنفسه (ApiFinder)
│  ├─ api_client.dart             كل طلبات HTTP + Session + NewBay + ApiException
│  ├─ charger.dart                Charger, ChargingBay, ChargerType/Status, ApprovalStatus, ChargingSpeed
│  ├─ booking.dart                التوفر، الحجز، حساب السعر، الإلغاء
│  ├─ charging.dart               جلسة الشحن المباشرة: العدّاد، البطارية، سؤال فصل الشاحن
│  ├─ spending.dart               مصروفات السائق: اليوم/الأسبوع/الشهر + صف لكل يوم
│  ├─ owner.dart                  حالة أماكن صاحب المحطة + لوحة الأرباح
│  ├─ rating.dart                 التقييم بعد الشحن: Rating, RatingSummary, OwnerSession
│  ├─ formats.dart                minutesToClock24 / clockToMinutes / dateTimeToClock / dateOf / money المشتركة
│  ├─ wallet.dart                 Wallet, WalletTransaction
│  ├─ wallet_store.dart           كاش المحفظة (ChangeNotifier)
│  ├─ location_service.dart       موقع الجهاز (geolocator)
│  ├─ google_maps.dart            رابط الاتجاهات وفتح Google Maps (url_launcher)
│  └─ map_config.dart             مركز الخريطة الافتراضي (وسط عمّان) + التقريب
├─ navigation/
│  └─ app_navigator.dart          وين يروح التطبيق بعد كل أكشن (AppNavigator) — شوف القسم 10
├─ theme/
│  ├─ app_colors.dart             AppColors + context.colors
│  └─ app_theme.dart              ThemeData فاتح/داكن + أحجام الخطوط
├─ widgets/                       ويدجتات مشتركة بين كل الميزات
│  ├─ bay_status_dot.dart         ● Available now / In use until ...
│  ├─ section_title.dart          العناوين الرمادية الصغيرة فوق كل قسم
│  ├─ detail_line.dart           سطر: اسم يسار ورقم يمين (فواتير ومبالغ)
│  ├─ keypad_code_box.dart        رمز الـ Keypad من 6 أرقام، مربع لكل رقم
│  ├─ step_transition.dart        حركة الانتقال بين خطوات الصفحة الواحدة
│  └─ volt_mark.dart              شعار VoltHub مرسوم
└─ features/
   ├─ auth/                       تسجيل دخول، إنشاء حساب، نسيت كلمة السر
   │  └─ widgets/                 AuthTextField, PrimaryButton, StatusBanner, PasswordStrength, ...
   │                              + خطوات نسيت كلمة السر: ForgotEmailStep, ResetCodeStep, NewPasswordStep, ResetDoneStep
   ├─ profile/                    My profile لكل الأدوار (ProfilePage)، معلومات الشخص بس
   │  └─ widgets/                 ProfileHeader, ProfileDetails
   ├─ home/home_menu_page.dart    قالب الصفحة الرئيسية لكل الأدوار (HomeMenuPage)
   ├─ ev_driver/                  الصفحة الرئيسية للسائق
   │  └─ spending/                My spending: chart المصروفات — اقرأ spending/README.md
   │     └─ widgets/              PeriodTiles, DailySpendChart, StationSpendList, SpendCard
   ├─ admin/                      الصفحة الرئيسية للأدمن + طلبات المحطات
   │  └─ widgets/                 RequestRow, RequestSheet
   ├─ station_owner/              الصفحة الرئيسية لصاحب المحطة
   │  ├─ owner_formats.dart       تنسيق المبالغ ومدى الأيام
   │  ├─ status/                  My station status + PlaceStatusCard
   │  ├─ sessions/                Rate drivers: صاحب المحطة يقيّم السائقين + OwnerSessionCard
   │  └─ dashboard/               Dashboard + الرسوم البيانية
   ├─ map/                        الخريطة + إضافة محطة
   │  └─ widgets/                 ChargerPin, ChargerRow, QuarterHourPicker,
   │                              KindCard, TimeTile, BayCard, BayDraft, SpeedChip
   ├─ station/                    صفحة المحطة والحجز
   │  ├─ station_formats.dart     تنسيق الأيام والأوقات والمدة
   │  └─ widgets/                 BayCard, DayPicker, DurationPicker, StartTimePicker, BookingCodeSheet, ...
   │                              ⚠️ BayCard هنا غير BayCard في map/widgets — شوف 9.2
   ├─ rating/                     التقييم بعد الشحن (مشترك: السائق وصاحب المحطة) — اقرأ rating/README.md
   │  ├─ rating_sheet.dart        ورقة النجوم + النص (RatingSheet)
   │  ├─ ratings_panel.dart       بلوك يعرض المتوسط وآخر التعليقات (RatingsPanel)
   │  └─ widgets/                 StarPicker, StarRow, RatingTile, MyRatingLine, RateButton
   ├─ booking/my_bookings_page.dart  حجوزاتي
   │  └─ widgets/                 BookingCard
   ├─ charging/                   شاشة الشحن المباشرة (EV Driver) — اقرأ charging/README.md
   │  └─ widgets/                 ChargingHeader, BatteryGauge, MeterTiles, StateLine,
   │                              DisconnectedDialog, BatteryFullDialog, SessionReceipt
   └─ wallet/                     المحفظة لكل الأدوار
      └─ widgets/                 BalanceHeader, TopUpForm, HistoryRow, CardPreview, ...
```

---

## 2. الإعداد

### main.dart
```dart
void main() => runApp(const VoltHubApp());
// MaterialApp: theme: AppTheme.light, darkTheme: AppTheme.dark, themeMode: ThemeMode.system,
// navigatorObservers: [AppNavigator.routeObserver], home: MapPage()
```
حسابات التجربة تنعمل من الـ API أول تشغيل، وكلمات السر تنحط في `appsettings.Development.json` (`Seed:AdminPassword` و `Seed:DemoDriverPassword`).

### ApiConfig (`core/api_config.dart`)

| العضو | النوع | الوصف |
|---|---|---|
| `ApiConfig.overrideBaseUrl` | `String?` (const) | حطه لو تبي عنوان ثابت في الكود نفسه. لو انحط، الجوال ما يدوّر أبداً |
| `ApiConfig.fromBuild` | `String` (const) | العنوان اللي ينعطى وقت البناء: `--dart-define=API_URL=http://172.20.10.2:5285`. فاضي لو ما انعطى. الجوال يجربه أول |
| `ApiConfig.found` | `String?` | العنوان اللي لقاه `ApiFinder` في الواي فاي والتطبيق مفتوح |
| `ApiConfig.port` | `int` | `5285` |
| `ApiConfig.baseUrl` | `String` getter | بالترتيب: `overrideBaseUrl` ← `found` ← `fromBuild` ← ويب/ويندوز: `localhost` ← محاكي أندرويد: `10.0.2.2` |
| `ApiConfig.timeout` | `Duration` | 10 ثواني |

#### تشغيل التطبيق على جوال حقيقي (وايرلس)

الجوال يكلّم الـ API اللي على اللابتوب عن طريق الواي فاي، والـ API يكلّم البورد. فالثلاثة **لازم يكونون على نفس الشبكة**.

**١.** شغّل الـ API من Visual Studio (F5). صار يسمع على كل عناوين اللابتوب (`Kestrel` في `appsettings.Development.json`)، مو `localhost` بس.

**٢.** اعرف عنوان اللابتوب: `ipconfig` ← سطر **IPv4 Address** تحت **Wireless LAN adapter Wi-Fi**. (اختياري: التطبيق يلقاه بنفسه، بس لو أعطيته يجربه أول فيفتح أسرع.)

**٣.** ركّب التطبيق على الجوال (موصول بالكيبل أول مرة بس):

```
flutter run --release --dart-define=API_URL=http://172.20.10.2:5285
```

**٤.** افصل الكيبل. التطبيق يشتغل على الجوال لحاله.

> **العنوان يتغيّر مع الشبكة؟ عادي.** `ApiFinder` يلقى اللابتوب بعنوانه الجديد بنفسه، بدون بناء جديد.
> لو التطبيق قال "Cannot reach ...": تأكد إن الـ API شغّال وإن الجوال واللابتوب على نفس الواي فاي.
>
> **جدار الحماية (Firewall):** فيه قاعدة اسمها `VoltHub API (port 5285)` تسمح للأجهزة اللي على نفس الشبكة بس.
> وقاعدتين **Block** لـ `VoltHubAPI.exe` على الشبكات العامة (Public) انطفت في 2026-12-22، لأن الـ Block يغلب أي Allow.
> لو رجّعتهم (Windows Defender Firewall ← Inbound Rules ← VoltHubAPI) الجوال ما يوصل إلا لو الشبكة Private.
>
> **هوتسبوت الآيفون:** شبكته دائماً `172.20.10.x` (من 1 لين 14 بس)، فالتطبيق يلقى اللابتوب في أول دفعة (أقل من ثانية).
>
> **الآيفون:** خل **Personal Hotspot** شغّال و **Allow Others to Join** مفعّل. الآيفون يطفي الهوتسبوت لو ما فيه أحد متصل فترة.

### ApiFinder (`core/api_finder.dart`) — الجوال يلقى اللابتوب بنفسه

نفس فكرة الـ API لما يلقى البورد: يدق على عنوان صغير ويحفظ اللي يرد.

```
1. GET /api/health  on the address it has (API_URL, or found before)
2. no answer?       GET /api/health  on every address of the phone's Wi-Fi, 32 at a time:
                    the 14 around the phone first, then the rest
3. first "VoltHub"  ->  ApiConfig.found
```

يعني: يجرب العنوان اللي عنده أول. لو ما رد، يدق على كل عناوين الواي فاي، 32 مع بعض، ويبدأ بالـ 14 اللي حول الجوال (هذي شبكة الآيفون كلها). وأول واحد يرد "VoltHub" ينحفظ في `ApiConfig.found`.

| العضو | وش يسوي |
|---|---|
| `ApiFinder.instance` | النسخة اللي يستخدمها التطبيق. التستات تحط مكانها نسخة وهمية |
| `checkAtStart()` | مرة وحدة قبل أول طلب: العنوان اللي عندي هو الـ API؟ لو لا، يدوّر قبل ما تنتظر أول شاشة |
| `look()` | يدوّر ويرجّع العنوان اللي رد أو `null`. لو شاشتين سألوا مع بعض يتشاركون نفس البحث. بعد بحث ما لقى شي، ما يدوّر مرة ثانية قبل 10 ثواني |
| `addressesNear(phone)` | ترتيب العناوين: `172.20.10.3` ← `.1, .2, .4 … .14` بعدين `.15 … .254` |
| `canLook` | `true` بس على جوال (أندرويد أو آيفون). على الويب وويندوز `localhost` دائماً صح |

**وين ينادى:** `ApiClient._send`. قبل أول طلب `checkAtStart()`. ولو طلب ما وصل (`SocketException` أو `ClientException` أو انتهى الوقت)
ينادي `look()`، ولو العنوان **تغيّر** يرسل الطلب مرة ثانية للعنوان الجديد. الطلب الأول ما وصل للـ API أصلاً (ما كان في هذاك العنوان)، فإرساله مرة ثانية آمن حتى لو كان حجز.

**الـ API:** `GET /api/health` (`HealthController`) يرد `"VoltHub"` بدون توكن وبدون قاعدة بيانات.

**التستات:** `test/api_finder_test.dart` — شبكة وهمية فيها لابتوب واحد: ترتيب العناوين، يلقى اللابتوب، يخلي العنوان لو يرد، ما يدوّر على الويب، ولو اللابتوب غيّر عنوانه الطلب يروح للجديد.

### MapConfig (`core/map_config.dart`)

| العضو | النوع | الوصف |
|---|---|---|
| `MapConfig.defaultCentre` | `LatLng` (const) | وسط البلد، عمّان — `31.9515, 35.9239` |
| `MapConfig.defaultZoom` | `double` (const) | `11` — تقريب يوري مدينة كاملة |

> الشاشتان تسألان الجهاز عن موقعه الحقيقي أول شي وتروح له أول ما يرد. هذا المركز
> يظهر فقط وقت التحميل، أو لو المستخدم رفض إذن الموقع، أو الجهاز ما عنده GPS.

### الحزم (pubspec.yaml)

| الحزمة | تستخدم في |
|---|---|
| `http` | `ApiClient` |
| `flutter_map` + `latlong2` | `MapPage`, `AddChargerPage` (`LatLng`, `MapController`) |
| `geolocator` | `LocationService` |
| `url_launcher` | `openGoogleMapsDirections` — يفتح Google Maps برا التطبيق |

---

## 3. قواعد عامة

هذي "لغة" الكود كله، لو فهمتها تفهم أي ملف:

1. **الوقت داخل اليوم = دقائق من منتصف الليل (`int`)**
   `600` = 10:00 ، `390` = 06:30 ، `1440` = 24:00 (نهاية اليوم).
   `opensAtMinutes = 0` و `closesAtMinutes = 1440` يعني **مفتوح طول اليوم**.
   للتحويل: `minutesToClock24(600)` → `"10:00"` و `clockToMinutes("10:00")` → `600` — الاثنتان في `core/formats.dart`،
   ومعهما الثابت `minutesPerDay` (1440) و `openAllDay(...)` و `hoursLabelOf(...)`.

2. **الفلوس تنحسب بالقرش (`int`) مو `double`**
   `qirsh = (amount * 100).round()` ثم ترجع `qirsh / 100`. عشان `0.1 + 0.2` ما يطلع `0.30000000000000004`.
   العملة دائماً `JOD`.

3. **كل موديل عنده `factory X.fromJson(Map<String, dynamic>)`** وكل حقل له قيمة افتراضية لو ناقص (`?? 0`, `?? ''`). ما فيه `toJson` إلا في `NewBay`.

4. **نوعين من دوال ApiClient:**
   - ترجع `Future<String?>` → `null` = نجح، نص = رسالة الخطأ (مثل `login`, `register`, `forgotPassword`, `verifyResetCode`, `resetPassword`, `addCharger`, `reviewCharger`).
   - ترجع موديل `Future<T>` → **ترمي `ApiException`** لو فشل، فلازم `try { } on ApiException catch (e) { e.message }`.

5. **كل الخدمات Singleton**: `ApiClient.instance`, `WalletStore.instance`, `LocationService.instance`.

6. **الأوقات تجي بساعة المحطة** بدون منطقة زمنية. استخدم `serverNow` من الـ API لـ "اليوم" مو `DateTime.now()`.

7. **أي كلاس اسمه يبدأ بـ `_`** (مثل `_Row`, `_Note`, `_Empty`) **خاص بملفه** وما تقدر تستخدمه من ملف ثاني. لو احتجته انقله لـ `widgets/` وشيل الشرطة.

8. **أسماء الأدوار نصوص**: `'Admin'`, `'Station Owner'`, `'EV Driver'` — تجي في `session.user.roles`.

---

## 4. الألوان والثيم

### الاستخدام
```dart
import '../../theme/app_colors.dart';

final c = context.colors;          // يختار light أو dark تلقائياً
Container(color: c.surface, child: Text('Hi', style: TextStyle(color: c.ink)));
```

### `AppColors` — كل الحقول (`Color`)

| الحقل | فاتح | داكن | متى تستخدمه |
|---|---|---|---|
| `background` | `#F1F4F6` | `#0B1216` | خلفية الصفحة (Scaffold) |
| `surface` | `#FFFFFF` | `#141D23` | الكروت |
| `surfaceMuted` | `#F7F9FA` | `#1A252C` | خلفية خفيفة داخل كرت |
| `ink` | `#101820` | `#E6EEF2` | النص الأساسي/العناوين |
| `inkSoft` | `#37474F` | `#BFCED6` | نص عادي |
| `muted` | `#697C86` | `#869BA5` | نص ثانوي رمادي |
| `outline` | `#DCE4E8` | `#243138` | حدود الكروت |
| `outlineStrong` | `#C3CFD5` | `#35464F` | حدود أوضح |
| `primary` | `#B35F0A` | `#E7913C` | لون البراند (نحاسي) |
| `primaryHover` | `#97500A` | `#F2A659` | عند الضغط/التمرير |
| `onPrimary` | `#FFFFFF` | `#231303` | نص فوق primary |
| `primaryWash` | `#FBF0E4` | `#2B1E12` | خلفية فاتحة بلون البراند |
| `danger` | `#B3392B` | `#E8776A` | أخطاء، إلغاء |
| `dangerWash` | `#FBEBE9` | `#2E1A18` | خلفية خطأ |
| `success` | `#167240` | `#4FC085` | نجاح، متاح، فلوس داخلة |
| `brandTop` / `brandBottom` | `#16232C` / `#0A1218` | `#17242E` / `#090F14` | تدرج الهيدر الداكن |
| `chartBar` | `#B35F0A` | `#D07A2A` | أعمدة الرسوم البيانية |

ثابتين جاهزين: `AppColors.light` و `AppColors.dark`.

### `AppTheme` — أحجام الخطوط
استخدمها كذا: `Theme.of(context).textTheme.titleMedium`

| الستايل | الحجم | الوزن | اللون |
|---|---|---|---|
| `displaySmall` | 32 | w700 | ink |
| `titleLarge` | 20 | w600 | ink |
| `titleMedium` | 15 | w600 | ink |
| `bodyLarge` | 15.5 | عادي | inkSoft |
| `bodyMedium` | 14.5 | عادي | inkSoft |
| `bodySmall` | 13 | عادي | muted |
| `labelLarge` | 15 | w600 | ink |
| `labelMedium` | 12.5 | w600 (letterSpacing 0.6) | muted |

والـ SnackBar جاهز بستايل floating (خلفية `ink`، زوايا 10).

---

## 5. الموديلات (core)

### 5.1 `core/charger.dart`

#### Enums
| Enum | القيم | من نص الـ API |
|---|---|---|
| `ChargerType` | `station`, `home` | `Charger.typeFrom('Home')` |
| `ChargerStatus` | `available`, `inUse`, `offline` | `Charger.statusFrom('InUse')` |
| `ApprovalStatus` | `pending`, `approved`, `rejected` | `Charger.approvalFrom('Approved')` |
| `ChargingSpeed` | `slow`, `fast` | (يدوي: `== 'fast'`) |

#### `ChargingBay` — مقبس واحد (بيانات الخريطة)
| الحقل | النوع | الوصف |
|---|---|---|
| `id` | `int` | |
| `label` | `String` | "Bay 1" |
| `speed` | `ChargingSpeed` | |
| `pricePerKWh` | `double` | JOD |
| `powerKw` | `double` | |
| `status` | `ChargerStatus` | |

| Getter | يرجع | مثال |
|---|---|---|
| `isFast` | `bool` | |
| `speedLabel` | `String` | `"Fast"` / `"Slow"` |
| `priceLabel` | `String` | `"0.85 JOD / kWh"` |
| `powerLabel` | `String` | `"7.4 kW"` / `"60 kW"` |

#### `Charger` — محطة أو شاحن منزلي (من `GET /api/chargers`)
```dart
const Charger({
  required this.id, required this.name, required this.address,
  required this.latitude, required this.longitude, required this.type,
  required this.status, required this.bays, required this.ownerName,
  required this.distanceKm, required this.approval, required this.submittedAt,
  this.opensAtMinutes = 0, this.closesAtMinutes = minutesPerDay,
});
```
| الحقل | النوع | الوصف |
|---|---|---|
| `id` | `int` | |
| `name` | `String` | |
| `address` | `String?` | |
| `latitude`, `longitude` | `double` | |
| `type` | `ChargerType` | يحدد شكل الـ pin |
| `status` | `ChargerStatus` | |
| `bays` | `List<ChargingBay>` | البطيء أول |
| `ownerName` | `String` | |
| `distanceKm` | `double?` | فقط لو أرسلت موقعك |
| `approval` | `ApprovalStatus` | |
| `submittedAt` | `DateTime?` | ترتيب طابور الأدمن |
| `opensAtMinutes` | `int` | افتراضي 0 |
| `closesAtMinutes` | `int` | افتراضي `minutesPerDay` (1440) |

| Getter / دالة | يرجع | الوصف |
|---|---|---|
| `isOpenAllDay` | `bool` | |
| `hoursLabel` | `String` | `"Open all day"` أو `"06:00 – 23:00"` |
| `isHome` | `bool` | |
| `hasLocation` | `bool` | `false` لو الـ API ما أرسل إحداثيات (0, 0)، فما يظهر زر الاتجاهات |
| `slowBay` / `fastBay` | `ChargingBay?` | أرخص مقبس بطيء/سريع |
| `countOf(ChargingSpeed)` | `int` | عدد المقابس بهالسرعة |
| `bayCountLabel` | `String` | `"1 bay"` / `"4 bays"` |
| `distanceLabel` | `String` | `"6.4 km"` / `"340 m"` / `""` |
| `static typeFrom(String?)` | `ChargerType` | |
| `static approvalFrom(String?)` | `ApprovalStatus` | |
| `static statusFrom(String?)` | `ChargerStatus` | |

---

### 5.2 `core/booking.dart`

#### `ChargerAvailability` — محطة واحدة في يوم واحد (من `GET /api/bookings/availability`)
| الحقل | النوع | الوصف |
|---|---|---|
| `chargerId` | `int` | |
| `chargerName` | `String` | |
| `date` | `DateTime` | منتصف ليل اليوم المطلوب |
| `opensAtMinutes`, `closesAtMinutes` | `int` | |
| `serverNow` | `DateTime` | ساعة المحطة وقت الرد |
| `slotMinutes` | `int` | 15 (ما يكون صفر أبداً) |
| `minMinutes`, `maxMinutes` | `int` | 15 و 240 |
| `maxDaysAhead` | `int` | كم يوم قدام تقدر تحجز (7) |
| `bookingFee` | `double` | رسوم الحجز |
| `currency` | `String` | `JOD` |
| `bays` | `List<BayAvailability>` | |

| Getter / دالة | يرجع | الوصف |
|---|---|---|
| `isOpenAllDay` | `bool` | |
| `hoursLabel` | `String` | `"Open all day"` / `"Open 06:00 – 23:00"` |
| `today` | `DateTime` | منتصف ليل اليوم حسب `serverNow` |
| `availableBays` | `List<BayAvailability>` | اللي فيها وقت فاضي |
| `unavailableBays` | `List<BayAvailability>` | معطلة أو محجوزة كلها |
| `durationChoices` | `List<int>` | من `[15,30,45,60,90,120,180,240]` المسموح منها |
| `startTimes(bay, minutes)` | `List<int>` | كل أوقات البداية اللي الحجز يركب فيها |
| `fits(bay, start, minutes)` | `bool` | هل الحجز يركب بدون تداخل |
| `quote(bay, minutes)` | `BookingQuote` | حساب السعر |

#### `BayNowStatus` + `bayNowStatusFrom(String?)`
`enum BayNowStatus { available, inUse, closed, offline }` — دالة top-level: `bayNowStatusFrom('InUse')`.

#### `BayAvailability` — مقبس واحد في ذاك اليوم
| الحقل | النوع | الوصف |
|---|---|---|
| `bayId` | `int` | |
| `label` | `String` | |
| `speed` | `ChargingSpeed` | |
| `powerKw` | `double` | |
| `pricePerKWh` | `double` | |
| `nowStatus` | `BayNowStatus` | الحين |
| `busyUntilMinutes` | `int?` | لو مشغول: متى يفضى |
| `free` | `List<TimeWindow>` | الفترات الفاضية |
| `booked` | `List<BookedWindow>` | الفترات المحجوزة |

Getters: `isFast`, `speedLabel`, `isOffline`, `powerLabel`, `isBookable` (فيه وقت فاضي).

#### `TimeWindow` — فترة داخل اليوم
```dart
const TimeWindow(this.from, this.to);   // دقائق
```
| العضو | يرجع | الوصف |
|---|---|---|
| `from`, `to` | `int` | |
| `minutes` | `int` | الطول |
| `label` | `String` | `"08:00 – 10:00"` |
| `contains(start, end)` | `bool` | الفترة داخلها كاملة؟ |
| `startTimes(length, step:)` | `List<int>` | أوقات بداية ممكنة |

#### `BookedWindow extends TimeWindow`
نفس اللي فوق + `mine` (`bool`): هل الحجز حق المستخدم الحالي.

#### `BookingQuote` — حساب السعر
```dart
const BookingQuote({required this.minutes, required this.powerKw, required this.pricePerKWh, required this.bookingFee});
```
| Getter / دالة | يرجع | المعادلة |
|---|---|---|
| `hours` | `double` | `minutes / 60` |
| `energyKWh` | `double` | `powerKw × hours` |
| `estimatedCost` | `double` | `energy × pricePerKWh` |
| `total` | `double` | `cost + bookingFee` |
| `shortfall(walletBalance)` | `double?` | `null` = الرصيد يكفي، وإلا كم ناقص |

#### `Booking` — حجز (من إنشاء/إلغاء/قائمة الحجوزات)
| الحقل | النوع | الوصف |
|---|---|---|
| `id` | `int` | |
| `chargerId`, `chargerName` | `int`, `String` | |
| `bayId`, `bayLabel` | `int`, `String` | |
| `speed` | `ChargingSpeed` | |
| `powerKw`, `pricePerKWh` | `double` | |
| `start`, `end` | `DateTime` | |
| `energyKWh` | `double` | |
| `estimatedCost` | `double` | تكلفة الشحن |
| `bookingFee` | `double` | |
| `totalCharged` | `double` | |
| `currency` | `String` | |
| `status` | `String` | `Pending`/`Confirmed`/`Completed`/`Cancelled` |
| `canCancel` | `bool` | يقرره الـ API |
| `cancelledAt` | `DateTime?` | |
| `usedMinutes` | `int` | عند الإلغاء |
| `usedCost` | `double` | |
| `refundAmount` | `double` | |
| `settledAt` | `DateTime?` | متى وصلت الفلوس لصاحب المحطة |
| `walletBalanceAfter` | `double?` | فقط بعد إنشاء/إلغاء |
| `accessCode` | `String?` | رمز الـ Keypad من 6 أرقام (نص عشان `004217` يحتفظ بالأصفار). فقط في منصة لها لمبة (Arduino Demo)، والـ API يرسله فقط ما دام الحجز ما خلص ولا انلغى |
| `canRate` | `bool` | **التقييم**: `true` بس لو الجلسة خلصت + فعلاً شحن (دقيقة وحدة على الأقل) + السائق ما قيّم المحطة قبل. يقرره الـ API. اختياري في الـ constructor (`= false`) |
| `myRating` | `Rating?` | تقييم السائق للمحطة على هذا الحجز، لو قيّم. الكرت يعرضه بدل الزر |

| Getter / دالة | يرجع | الوصف |
|---|---|---|
| `hasAccessCode` | `bool` | فيه رمز Keypad يتعرض |
| `minutes` | `int` | مدة الحجز |
| `chargingSpent` | `double` | لسه شغّال = `estimatedCost` (محجوز كامل)، خلص = `usedCost` |
| `totalSpent` | `double` | الشحن + الرسوم |
| `isCancelled`, `isCompleted`, `isLive` | `bool` | |
| `stateLabel(now)` | `String` | `Upcoming` / `In progress` / `Finished` / `Completed` / `Cancelled` |
| `cancelPreview()` | `CancelPreview` | وش بيصير لو وقفت الحين — **بدون باراميتر**، تحسب من `chargedSeconds` |

وفيه ثلاث حقول جديدة تجي مع كل حجز، تخص عدّاد الشحن:

| الحقل | النوع | الوصف |
|---|---|---|
| `isMetered` | `bool` | المنصة فيها لمبة على البورد، يعني الشحن ينقاس فعلاً. **محطة بدون هاردوير = false**، وساعتها ينحسب الحجز كامل بالساعة زي قبل، وزر Charging details ما يظهر |
| `isCharging` | `bool` | البورد يقول الكهرباء ماشية الحين |
| `awaitingDecision` | `bool` | الشاحن انفصل والسائق ما جاوب — الكرت يعرض سطر أحمر |
| `chargedSeconds` | `int` | ثواني الشحن الحقيقية. **هي اللي تنحسب فلوس**، مو دقائق الحجز |
| `batteryFull` | `bool` | امتلت البطارية فانتهت الجلسة لحالها. الكرت يعرض سطر أخضر |

#### `CancelPreview`
`usedMinutes` (`int`), `usedCost`, `refund`, `feeKept` (`double`).

---

### 5.2ب `core/charging.dart`

#### `ChargingSession` — جلسة شحن مباشرة (من `GET /api/bookings/{id}/charging`)

> **القاعدة:** على منصة مربوطة بلمبة (`isMetered`)، السائق يدفع على **ثواني الشحن الحقيقية** مو على دقائق
> الحجز: فصل الشاحن يوقف العدّاد، والثواني اللي بعدها ما تنحسب أبداً، وإرجاعه يكمّل من وين وقف.
>
> ⚠️ أما المحطات اللي **ما فيها لمبة** (وهي كل المحطات إلا Arduino Demo)، فما في شي يقدر يحس بالكيبل،
> فتبقى على القاعدة القديمة: الحجز كامل بالساعة. لو ما انتبهنا لهذا، كان كل حجز في كل محطة ثانية
> يرجّع للسائق كل فلوس الشحن ويعطي صاحب المحطة صفر.

| الحقل | النوع | الوصف |
|---|---|---|
| `bookingId`, `chargerName`, `bayLabel` | | |
| `led` | `String?` | اسم اللمبة على البورد، نفس اسم المنصة (`Bay 1`/`Bay 2`/`Bay 3`)، `null` لمنصة بدون هاردوير |
| `powerKw`, `pricePerKWh`, `currency` | | |
| `start`, `end`, `serverNow` | `DateTime` | ساعة المحطة بدون منطقة زمنية |
| `status`, `isLive`, `isRunning` | | `isLive` = لسه ماسك المنصة |
| `isMetered` | `bool` | المنصة مربوطة بلمبة. `false` = ما في شي يحس بالكيبل، فالعدّاد يظل صفر والحجز كامل ينحسب |
| `isCharging` | `bool` | الكهرباء ماشية الحين |
| `chargedSeconds` | `int` | العدّاد |
| `energyKWh`, `spent` | `double` | المربعان: طاقة × ساعات الشحن، ثم × السعر |
| `billableMinutes` | `int` | ثواني الشحن مجبورة لأعلى دقيقة = اللي ينحسب فعلاً |
| `durationMinutes`, `estimatedEnergyKWh`, `estimatedCost`, `bookingFee`, `totalCharged` | | أرقام الحجز نفسه |
| `refundIfEndedNow` | `double` | كم يرجع لو أنهى الحين |
| `awaitingDecision`, `disconnectedAt` | | الشاحن مفصول والسؤال معروض |
| `message` | `String` | سطر الحالة تحت البطارية، جاي جاهز من الـ API |
| `batteryPercent`, `batteryFullSeconds` | `int` | البطارية، و300 ثانية تملاها |
| `boardOnline` | `bool` | البورد ما رد؟ العدّاد واقف وما ينحسب على السائق |
| `batteryFull` | `bool` | السيارة امتلت والجلسة وقفت **لحالها** — ما ضغط أحد شي |
| `endedAt`, `cancelledAt`, `usedMinutes`, `usedCost`, `refundAmount`, `settledAt` | | بعد ما تخلص |
| `walletBalanceAfter` | `double?` | يجي مع `endCharging` بس |
| `canRate`, `myRating` | `bool`, `Rating?` | نفس معناها في `Booking`: تحت الفاتورة يطلع زر **Rate this station** أو التقييم اللي انعطى |

| Getter / دالة | يرجع | الوصف |
|---|---|---|
| `isFinished` | `bool` | `!isLive` — الشاشة تعرض الفاتورة بدل العدّادات |
| `wasEndedByDriver` | `bool` | السائق أنهاها بنفسه (امتلاء البطارية ينهيها كمان، بس مو هو) |
| `chargingPaid`, `totalPaid` | `double` | المدفوع فعلاً + الرسوم |
| `chargingTimeLabel` | `String` | `"2m 14s"` |
| `powerLabel`, `energyLabel`, `slotLabel` | `String` | `"11 kW"`, `"0.333 kWh"`, `"17:00 – 18:00"` |
| `tick(Duration sinceSync)` | `ChargingSession` | نسخة بعد ما مشى الوقت، عشان الأرقام تمشي ناعم بين ردّين. **ما تعمل شي والشاحن مفصول** |
| `ChargingSession.duration(int seconds)` | `String` (static) | `"44s"` / `"2m 14s"` / `"1h 03m"` |

---

### 5.2ج `core/spending.dart`

#### `DriverSpending` — مصروفات السائق (من `GET /api/driver/spending`)

> **القاعدة:** "المصروف" = اللي خرج من المحفظة **وما رجع**: رسوم الحجز (ما ترجع أبداً) + الشحن
> اللي انحسب فعلاً. والحجز ينحسب على يوم **بدايته**.

| الحقل | النوع | الوصف |
|---|---|---|
| `currency` | `String` | `JOD` |
| `today`, `thisWeek`, `thisMonth` | `double` | الأرقام الثلاثة اللي الصفحة موجودة عشانها |
| `weekStart`, `monthStart` | `DateTime` | أول يوم يغطيه كل رقم. **الأسبوع يبدأ السبت** (يتحدد في الـ API) |
| `days` | `List<DaySpend>` | صف لكل يوم، الأقدم أولاً وبدون فجوات: يوم ما فيه شحن يجي صفر |
| `stations` | `List<StationSpend>` | وين راحت فلوس الشهر، الأكثر أولاً |
| `monthCharging`, `monthFees`, `monthRefunded` | `double` | تفصيل الشهر |
| `monthSessions` | `int` | |
| `monthEnergyKWh` | `double` | |

| Getter / دالة | يرجع | الوصف |
|---|---|---|
| `lastDays(int count)` | `List<DaySpend>` | آخر كذا يوم، الأحدث آخراً |
| `isEmpty` | `bool` | ما فيه ولا يوم صُرف فيه شي |
| `averagePerActiveDay(window)` | `double` | متوسط اليوم، **بحساب الأيام اللي فيها شحن فقط** |
| `busiest(window)` | `DaySpend?` | أعلى يوم في الفترة |

`days` تغطي آخر ٣٠ يوم على الأقل ودايماً توصل لأول الشهر، فالأرقام الثلاثة كلها تتجمع منها —
ولهذا التنقل بين المربعات الثلاثة في الصفحة **ما يطلب من الـ API شي جديد**.

#### `DaySpend` — عمود واحد في الـ chart
`date` (`DateTime`)، `spent`، `charging`، `fees` (`double`)، `sessions` (`int`)، `energyKWh` (`double`).
و`label` = `"14 Sep 2026"`، و`initial` = أول حرف من اسم اليوم (`M`, `T`, `W`...).

#### `StationSpend`
`chargerId` (`int`)، `name` (`String`)، `spent` (`double`)، `sessions` (`int`).

---

### 5.3 `core/owner.dart`

#### `OwnerStatus` — من `GET /api/owner/status`
| الحقل | النوع | الوصف |
|---|---|---|
| `serverNow` | `DateTime` | |
| `approvedPlaces` | `int` | عدد الأماكن المعتمدة |
| `dashboardMinPlaces` | `int` | 5 |
| `dashboardUnlocked` | `bool` | يقدر يفتح الداشبورد؟ |
| `places` | `List<OwnerPlace>` | المعتمدة أول |

Getters: `baysInUse` (`int`)، `baysAvailable` (`int`)، `waitingForApproval` (`int`).

#### `OwnerPlace` — مكان واحد كما يشوفه صاحبه
```dart
const OwnerPlace({
  required this.chargerId, required this.name, required this.type,
  required this.address, required this.approval,
  required this.opensAtMinutes, required this.closesAtMinutes,
  required this.bays, required this.bookingsToday, required this.nextBooking,
  this.averageStars, this.ratingCount = 0,
});
```
| الحقل | النوع | الوصف |
|---|---|---|
| `chargerId` | `int` | |
| `name` | `String` | |
| `type` | `ChargerType` | |
| `address` | `String?` | |
| `approval` | `ApprovalStatus` | |
| `opensAtMinutes`, `closesAtMinutes` | `int` | |
| `bays` | `List<OwnerBay>` | |
| `bookingsToday` | `int` | حجوزات اليوم غير الملغية |
| `nextBooking` | `NextBooking?` | الحجز الجاي اليوم |
| `averageStars` | `double?` | متوسط تقييم السائقين لهذا المكان (رقم عشري واحد). `null` لو محد قيّمه |
| `ratingCount` | `int` | كم تقييم |

Getters: `isHome`, `isApproved`, `hoursLabel` (`"Open all day"` / `"Open 06:00 – 23:00"`).

#### `OwnerBay`
| الحقل | النوع | الوصف |
|---|---|---|
| `bayId` | `int` | |
| `label` | `String` | |
| `speed` | `ChargingSpeed` | |
| `powerKw` | `double` | |
| `nowStatus` | `BayNowStatus?` | `null` لو المكان مو معتمد |
| `busyUntilMinutes` | `int?` | |

Getters: `isFast`, `speedAndPower` → `"Fast · 60 kW"`.

#### `NextBooking`
`bayLabel` (`String`)، `fromMinutes`، `toMinutes` (`int`).

#### `OwnerDashboard` — من `GET /api/owner/dashboard`
| الحقل | النوع | الوصف |
|---|---|---|
| `from`, `to` | `DateTime` | أول الشهر → اليوم |
| `currency` | `String` | |
| `totalEarnings` | `double` | |
| `totalBookings` | `int` | |
| `places` | `List<PlaceEarnings>` | الأعلى ربح أول |
| `busyHours` | `List<double>` | **دائماً 24 قيمة** (ساعة 0→23): متوسط عدد المقابس المشغولة |
| `totalBays` | `int` | |

Getters: `stationsEarnings`, `homesEarnings` (`double`).

#### `PlaceEarnings` — عمود واحد في الرسم
`chargerId` (`int`), `name` (`String`), `type` (`ChargerType`), `earnings` (`double`), `bookings` (`int`) + getter `isHome`.

---

### 5.3ب `core/rating.dart`

> **القاعدة:** التقييم **بعد ما تخلص جلسة الشحن وبس**، ولازم يكون فعلاً شحن (`usedMinutes > 0`).
> حجز ما بدا، أو انلغى قبل الشحن، أو محد شبك فيه — ما ينقيّم. الـ API هو اللي يقرر (`canRate`)، والتطبيق يقرأ بس.
> كل طرف يقيّم **مرة وحدة** لكل جلسة: السائق يقيّم المحطة، وصاحب المحطة يقيّم السائق.

#### `Rating` — تقييم واحد
| الحقل | النوع | الوصف |
|---|---|---|
| `id`, `bookingId` | `int` | |
| `aboutStation` | `bool` | `true` = سائق قيّم محطة، `false` = صاحب محطة قيّم سائق (من `target` في الـ JSON) |
| `stars` | `int` | من ١ إلى ٥ |
| `comment` | `String?` | النص، اختياري (حد أقصى 500 حرف) |
| `authorName` | `String` | **الاسم الأول بس** للي كتبه |
| `chargerName` | `String` | المحطة اللي صارت فيها الجلسة |
| `createdAt` | `DateTime?` | بالوقت المحلي |

Getter: `hasComment`. ودالة `static Rating.maybe(json)` ترجع `null` لو ما فيه تقييم.

#### `RatingSummary` — من `GET /api/chargers/{id}/ratings` و `GET /api/driver/ratings`
| الحقل | النوع | الوصف |
|---|---|---|
| `average` | `double?` | `null` لو محد قيّم |
| `count` | `int` | العدد الكلي |
| `latest` | `List<Rating>` | آخر 20، الأحدث أول |

Getter: `isEmpty`.

#### `OwnerSession` — جلسة منتهية في مكان لصاحب المحطة (من `GET /api/owner/sessions`)
| الحقل | النوع | الوصف |
|---|---|---|
| `bookingId`, `chargerId`, `chargerName`, `bayLabel` | | |
| `start`, `end` | `DateTime` | |
| `usedMinutes` | `int` | كم دقيقة شحن فعلاً |
| `earned`, `currency` | `double`, `String` | اللي دخل محفظة صاحب المحطة من هالجلسة |
| `driverId`, `driverName` | | |
| `driverAverage`, `driverRatingCount` | `double?`, `int` | سمعة السائق عند أصحاب المحطات |
| `canRate` | `bool` | |
| `myRating` | `Rating?` | تقييم صاحب المحطة للسائق لو انعطى |

دالة `rated(Rating)` ترجع نسخة بـ `canRate = false` و `myRating` معبّى، عشان الكرت يتغيّر مكانه بدون تحميل من جديد.

دوال top-level: `starsLabel(4.25)` → `"4.3"` · `ratingsCountLabel(12)` → `"12 ratings"`.

---

### 5.4 `core/wallet.dart`

#### `Wallet` — من `GET /api/wallet` و `POST /api/wallet/top-up`
| الحقل | النوع |
|---|---|
| `balance` | `double` |
| `currency` | `String` |
| `transactions` | `List<WalletTransaction>` (الأحدث أول) |

Getter: `balanceQirsh` (`int`).

#### `WalletTransaction` — سطر في السجل
| الحقل | النوع | الوصف |
|---|---|---|
| `id` | `int` | |
| `amount` | `double` | موجب = داخل، سالب = طالع |
| `method` | `String` | `Card`, `Welcome`, `Wallet`, `Refund`, `Commission`, `Payout`, `Withdrawal` |
| `status` | `String` | `Completed`, `Pending`, `Failed`, `Refunded` |
| `cardLast4` | `String?` | |
| `bookingId` | `int?` | |
| `description` | `String` | من الـ API |
| `at` | `DateTime` | بالتوقيت المحلي |

| Getter | الوصف |
|---|---|
| `isCredit` | فلوس داخلة |
| `isWelcome` | رصيد ترحيبي |
| `isRefund` | استرجاع |
| `isCommission` | رسوم الحجز للأدمن |
| `isPayout` | إيراد صاحب المحطة |
| `isWithdrawal` | تحويل أرباح المالك لحسابه البنكي (كل سبت) |
| `isBooking` | دفع حجز |
| `label` | النص الجاهز: `"Booking #12 paid"`, `"Top up · card •••• 4242"`, `"Transferred to your bank"` ... |

---

### 5.5 موديلات داخل `api_client.dart`

#### `Session` — بعد تسجيل الدخول (`ApiClient.instance.session`)
| الحقل | النوع |
|---|---|
| `accessToken` | `String` — ينرسل مع كل طلب، وما ينعرض في أي شاشة |
| `refreshToken` | `String` |
| `user` | `SessionUser` |

#### `SessionUser`
| الحقل | النوع | مثال |
|---|---|---|
| `id` | `int` | |
| `userName` | `String` | `sara` |
| `email` | `String` | |
| `fullName` | `String` | |
| `roles` | `List<String>` | `['Station Owner']` |
| `phoneNumber` | `String?` | من التسجيل، اختياري (named، مو required) |
| `createdAt` | `DateTime?` | تاريخ إنشاء الحساب بتوقيت الجوال — "Member since" (named، مو required) |

| Getter | يرجع | الوصف |
|---|---|---|
| `isEvDriver` | `bool` | الحجز للـ EV Driver بس (صفحة المحطة تخفي الحجز عن غيره، والـ API يرفضه بـ 403) |

```dart
final user = ApiClient.instance.session?.user;
final isOwner = user?.roles.contains('Station Owner') ?? false;
final canBook = user?.isEvDriver ?? false;
```

#### `NewBay` — تستخدمه لما تضيف محطة
```dart
const NewBay({required this.speed, required this.pricePerKWh, required this.powerKw, this.label});
Map<String, dynamic> toJson();   // label اختياري، لو null الـ API يسميها "Bay 1"...
```

#### `ApiException`
```dart
const ApiException(this.message);   // final String message;  toString() => message
```

---

### 5.6 `core/location_service.dart`

#### `LocationProblem` (enum)
`serviceOff`, `denied`, `deniedForever`, `timedOut`, `failed`

#### `LocationResult`
| العضو | النوع | الوصف |
|---|---|---|
| `LocationResult.found(lat, lng)` | constructor | |
| `LocationResult.problem(problem)` | constructor | |
| `latitude`, `longitude` | `double?` | |
| `problem` | `LocationProblem?` | |
| `hasPosition` | `bool` | |
| `message` | `String?` | رسالة جاهزة للمستخدم لكل مشكلة |

---

### 5.7 `core/map_config.dart`

#### `MapConfig`
| العضو | النوع | الوصف |
|---|---|---|
| `MapConfig.defaultCentre` | `LatLng` (const) | `LatLng(31.9515, 35.9239)` — وسط البلد، عمّان |
| `MapConfig.defaultZoom` | `double` (const) | `11` |

**مين يستخدمها:**

| الملف | وين |
|---|---|
| `features/map/map_page.dart` | `initialCenter: _me ?? MapConfig.defaultCentre` و `initialZoom: MapConfig.defaultZoom` |
| `features/map/add_charger_page.dart` | `LatLng _pin = MapConfig.defaultCentre` — مكان الدبوس قبل ما يحركه صاحب المحطة |

> لو نقلت المشروع لمدينة ثانية، غيّر `defaultCentre` هنا وبس. ما فيه إحداثيات مكتوبة
> بأي ملف ثاني في التطبيق.

---

### 5.8 `core/google_maps.dart`

| الدالة | ترجع | الوصف |
|---|---|---|
| `googleMapsDirections(latitude, longitude)` | `Uri` | رابط الطريق بالسيارة إلى المكان |
| `openGoogleMapsDirections(latitude, longitude)` | `Future<bool>` | يفتح تطبيق Google Maps، أو المتصفح لو التطبيق مو موجود. `false` لو ما انفتح شي |

```
https://www.google.com/maps/dir/?api=1&destination=31.9515,35.9239&travelmode=driving
```

> نرسل الوجهة بس، و Google Maps يبدأ الطريق من موقع الجوال. رابط عادي: بدون API key وبدون تكلفة.
> يستخدمها `DirectionsButton` في صفحة المحطة.

---

## 6. الخدمات (Singletons)

### 6.1 `ApiClient.instance`

| العضو | النوع |
|---|---|
| `session` | `Session?` |
| `isSignedIn` | `bool` |

#### المصادقة
| الدالة | الباراميترات | ترجع | Endpoint |
|---|---|---|---|
| `register` | `fullName`, `userName`, `email`, `phoneNumber?`, `password`, `role` | `Future<String?>` | `POST /api/auth/register` |
| `login` | `identifier` (اسم أو إيميل), `password` | `Future<String?>` — يحفظ `session` ويمسح المحفظة | `POST /api/auth/login` |
| `logout` | — | `Future<void>` — يمسح الجلسة والمحفظة | `POST /api/auth/logout` |
| `forgotPassword` | `email` (positional) | `Future<String?>` — يرسل رمز 6 أرقام للإيميل. ينجح حتى لو الإيميل غير مسجل | `POST /api/auth/forgot-password` |
| `verifyResetCode` | `email`, `code` | `Future<String?>` — `null` = الرمز صحيح | `POST /api/auth/verify-reset-code` |
| `resetPassword` | `email`, `code`, `newPassword`, `confirmPassword` | `Future<String?>` — يغيّر كلمة السر ويطلع المستخدم من كل الأجهزة | `POST /api/auth/reset-password` |

#### المحطات
| الدالة | الباراميترات | ترجع | Endpoint | يحتاج دخول؟ |
|---|---|---|---|---|
| `chargers` | `latitude?`, `longitude?`, `radiusKm?` | `Future<List<Charger>>` ⚠️ يرمي | `GET /api/chargers` | لا |
| `addCharger` | `name`, `address?`, `type`, `latitude`, `longitude`, `bays: List<NewBay>`, `opensAt?`, `closesAt?` (نص `"06:00"`) | `Future<String?>` | `POST /api/chargers` | Station Owner |
| `pendingChargers` | — | `Future<List<Charger>>` ⚠️ | `GET /api/chargers/pending` | Admin |
| `reviewCharger` | `id`, `approve: bool` | `Future<String?>` | `POST /api/chargers/{id}/review` | Admin |

#### الحجوزات
| الدالة | الباراميترات | ترجع | Endpoint |
|---|---|---|---|
| `availability` | `chargerId`, `date?` (null = اليوم) | `Future<ChargerAvailability>` ⚠️ | `GET /api/bookings/availability` |
| `createBooking` | `bayId`, `start: DateTime`, `end: DateTime` | `Future<Booking>` ⚠️ (يدفع من المحفظة فوراً) | `POST /api/bookings` |
| `cancelBooking` | `int id` | `Future<Booking>` ⚠️ | `POST /api/bookings/{id}/cancel` |
| `myBookings` | — | `Future<List<Booking>>` ⚠️ | `GET /api/bookings/mine` |

#### الشحن المباشر (EV Driver، على حجزه هو فقط)
| الدالة | الباراميترات | ترجع | Endpoint |
|---|---|---|---|
| `chargingSession` | `int bookingId` | `Future<ChargingSession>` ⚠️ — رخيصة، تنادى كل ثانيتين | `GET /api/bookings/{id}/charging` |
| `continueCharging` | `int bookingId` | `Future<ChargingSession>` ⚠️ — "كمّل": يمسح السؤال بس | `POST /api/bookings/{id}/charging/continue` |
| `endCharging` | `int bookingId` | `Future<ChargingSession>` ⚠️ — يطفي اللمبة ويرجّع الباقي، والرد هو الفاتورة | `POST /api/bookings/{id}/charging/end` |

#### السائق
| الدالة | ترجع | Endpoint |
|---|---|---|
| `driverSpending()` | `Future<DriverSpending>` ⚠️ | `GET /api/driver/spending` |

#### صاحب المحطة
| الدالة | ترجع | Endpoint |
|---|---|---|
| `ownerStatus()` | `Future<OwnerStatus>` ⚠️ | `GET /api/owner/status` |
| `ownerDashboard()` | `Future<OwnerDashboard>` ⚠️ (يرفض لو أقل من 5 أماكن) | `GET /api/owner/dashboard` |

#### التقييم (بعد ما تخلص الجلسة وبس)
| الدالة | الباراميترات | ترجع | Endpoint |
|---|---|---|---|
| `stationRatings` | `int chargerId` | `Future<RatingSummary>` ⚠️ | `GET /api/chargers/{id}/ratings` |
| `rateStation` | `bookingId`, `stars`, `comment?` | `Future<Rating>` ⚠️ | `POST /api/bookings/{id}/rating` |
| `myDriverRatings()` | — | `Future<RatingSummary>` ⚠️ | `GET /api/driver/ratings` |
| `ownerSessions()` | — | `Future<List<OwnerSession>>` ⚠️ (آخر 50) | `GET /api/owner/sessions` |
| `rateDriver` | `bookingId`, `stars`, `comment?` | `Future<Rating>` ⚠️ | `POST /api/owner/sessions/{id}/rating` |

- **لمن:** `stationRatings` للكل حتى بدون دخول. `rateStation` و `myDriverRatings` للـ EV Driver (وحجزه هو بس). `ownerSessions` و `rateDriver` للـ Station Owner (وأماكنه هو بس).
- **أخطاء التقييم:** 400 لو الجلسة ما خلصت أو ما شحن فيها شي، 409 لو قيّم قبل، 404 لو الحجز مو له.

#### المحفظة
| الدالة | الباراميترات | ترجع | Endpoint |
|---|---|---|---|
| `wallet()` | — | `Future<Wallet>` ⚠️ | `GET /api/wallet` |
| `topUp` | `amount`, `cardLast4?` | `Future<Wallet>` ⚠️ | `POST /api/wallet/top-up` |

> ⚠️ = يرمي `ApiException`. الباقي يرجع `String?`.
> الـ API يرد دائماً بـ `{ success, message, data, errors }` والـ `_send` الخاص يفكه — لو بتضيف endpoint جديد انسخ نفس نمط الدوال الموجودة (شوف [الوصفة 11.5](#115-إضافة-endpoint-جديد-في-apiclient)).

### 6.2 `WalletStore.instance`
`extends ChangeNotifier` — كاش للرصيد، والصفحات تستمع له.

| العضو | النوع | الوصف |
|---|---|---|
| `WalletStore.currency` | `const String` | `'JOD'` |
| `WalletStore.maxTopUp` | `const double` | 1000 |
| `WalletStore.maxBalance` | `const double` | 5000 |
| `balanceQirsh` | `ValueNotifier<int?>` | `null` = ما تحمّل بعد |
| `history` | `List<WalletTransaction>` | |
| `isLoaded` | `bool` | |
| `balance` | `double` | |
| `refresh()` | `Future<String?>` | يجيب المحفظة من الـ API |
| `topUp(amount:, cardLast4:)` | `Future<String?>` | يتحقق ثم يشحن |
| `static check(amount, currentBalance:)` | `String?` | قواعد الشحن بدون شبكة |
| `load(Wallet)` | `void` | يستبدل الكاش |
| `setBalance(double)` | `void` | بعد حجز/إلغاء (من `walletBalanceAfter`) |
| `clear()` | `void` | عند تسجيل الخروج |

```dart
ValueListenableBuilder<int?>(
  valueListenable: WalletStore.instance.balanceQirsh,
  builder: (_, qirsh, __) => Text(qirsh == null ? '—' : (qirsh / 100).toStringAsFixed(2)),
);
```

### 6.3 `LocationService.instance`
| الدالة | ترجع |
|---|---|
| `current()` | `Future<LocationResult>` — يطلب الإذن، ولو فشل يرجع آخر موقع معروف |
| `openSettings()` | `Future<void>` — يفتح إعدادات التطبيق |

---

## 7. دوال التنسيق الجاهزة

### `core/formats.dart` (مشتركة لكل الشاشات)
| الدالة | مثال |
|---|---|
| `money(amount, currency)` | `"72.50 JOD"` |
| `dateOf(DateTime)` | `"14 Sep 2026"` |
| `monthName(int month)` | `9` → `"Sep"` |
| `minutesToClock24(int minutes)` | `390` → `"06:30"` ، `1440` → `"24:00"` |
| `clockToMinutes(String?, [int fallback])` | `"06:30"` → `390` — العكس |
| `dateTimeToClock(DateTime)` | `DateTime` بالساعة 13:05 → `"13:05"` |
| `clock24To12(DateTime)` | 15:14 → `"3:14 pm"` |
| `openAllDay(opens, closes)` | `bool` — مفتوح طول اليوم؟ |
| `hoursLabelOf(opens, closes, {prefix = true})` | `"Open all day"` / `"Open 06:00 – 23:00"` |
| `minutesPerDay` (ثابت) | `1440` |

> **انتبه للأسماء:** `minutesToClock24` تعطيك نص من رقم، و`clockToMinutes` رقم من نص، و`dateTimeToClock` نص من `DateTime`. الاتجاه دايماً مكتوب في الاسم.

### `features/station/station_formats.dart` (دوال top-level)
| الدالة | مثال |
|---|---|
| `dayChipLabel(today, offset)` | `"Today"`, `"Tomorrow"`, `"Wed 16"` |
| `dayInSentence(today, offset)` | `"today"`, `"tomorrow"`, `"on Wed 16"` |
| `fullDate(DateTime)` | `"Tue 15 Sep 2026"` |
| `durationLabel(int minutes)` | `"15 min"`, `"1 h"`, `"1 h 30 min"` |

### `features/station_owner/owner_formats.dart`
| الدالة | مثال |
|---|---|
| `amount(double)` | `6707.04` → `"6,707.04"` |
| `dayRange(from, to)` | `"1 – 14 Sep 2026"` |
| `bookingsLabel(int)` | `"1 booking"`, `"50 bookings"` |

### داخل الموديلات
- getters مثل `hoursLabel`, `powerLabel`, `priceLabel`, `distanceLabel`, `speedAndPower`, `label`

> الفلوس والتاريخ وكل كتابة للساعة (من دقائق أو من `DateTime`) كلها في `core/formats.dart` بس. `station_formats.dart` و `owner_formats.dart` فيها اللي يخص شاشاتها فقط.

---

## 8. الويدجتات القابلة لإعادة الاستخدام

### 8.1 مشتركة عامة (`lib/widgets/`)

#### `VoltMark` — الشعار
```dart
VoltMark({double size = 44, required Color color, Color? glowColor})
```

#### `BayStatusDot` — نقطة ملونة + نص
```dart
BayStatusDot({required BayNowStatus status, int? busyUntilMinutes})
// ● Available now (أخضر) | ● In use until 14:30 (براند) | ● Closed now (رمادي) | ● Out of service (أحمر)
```

#### `KeypadCodeBox` — رمز الـ Keypad، مربع لكل رقم
```dart
KeypadCodeBox({required String code, String? note, bool large = false})
// KEYPAD CODE  [4][8][2][9][1][3]  + سطر تحت (note، أو "Type it on the station keypad, then press #.")
// large: true = أرقام أكبر (للـ sheet بعد الحجز). المربعات تصغر لحالها في الجوال الصغير.
```
تستخدمها: `BookingCard` (My bookings) و `BookingCodeSheet`.

#### `DetailLine` — سطر: اسم يسار ورقم يمين
```dart
DetailLine({
  required String label,
  required String value,
  bool bold = false,
  Color? tone,          // يلوّن الرقم: أخضر لفلوس راجعة
})
```
الرقم ينكمش بدل ما يطلع برّا الشاشة (`FittedBox`)، وكل الأرقام `tabularFigures` فتنحاذي فوق بعض.
تستخدمها: `ChargingDetailsPage` و `SessionReceipt` و `BatteryFullDialog` و `SpendingPage`.

#### `SectionTitle` — العنوان الرمادي الصغير فوق قسم
```dart
SectionTitle('AVAILABLE BAYS', note: '2 of 3')   // note اختيارية، تطلع يمين
```
انتقلت من `features/station/widgets/` إلى `lib/widgets/` لما صارت صفحة My spending تستخدمها.

#### `StepTransition` — الحركة بين خطوات صفحة واحدة
```dart
StepTransition(step: _step.index, child: _buildStep())
```
لما يتغير رقم الخطوة، الخطوة الجديدة تظهر بالتدريج وتنزلق شوي: من اليمين لو تقدمت، ومن اليسار لو رجعت.
تستخدمها: `ForgotPasswordPage` و `AddChargerPage`.

#### `BatteryFullDialog` — خبر امتلاء البطارية (`features/charging/widgets/`)
```dart
BatteryFullDialog.show(context, session)   // زر Done بس: خبر لا سؤال
```
الـ API هو اللي ينهي الجلسة لما العدّاد يوصل ٥ دقايق (يطفي اللمبة، يدفع للمالك، يرجّع الباقي).
التطبيق بس يكتشف `batteryFull = true` بالردّ الجاي ويخبر السائق — **مرة وحدة**.

#### `BatteryGauge` — البطارية على شاشة الشحن (`features/charging/widgets/`)
```dart
BatteryGauge({required int percent, required bool charging, bool paused = false})
// تمتلي من تحت، وتتحرك بنعومة (AnimatedFractionallySizedBox).
// charging: أخضر + ⚡   |   paused (الشاحن مفصول): برتقالي + ⏸   |   غير هذا: رمادي
```

#### `MeterTiles` (`features/charging/widgets/meter_tiles.dart`) و `DetailLine` (`lib/widgets/detail_line.dart`)
```dart
MeterTiles({required ChargingSession session})          // مربعا ENERGY و SPENT جنب بعض
DetailLine({required String label, required String value, bool bold = false, Color? tone})
// DetailLine = اسم يسار ورقم يمين. tone يلوّن الرقم (أخضر لفلوس راجعة).
// مشتركة: تستعملها شاشة الشحن والفاتورة وحوارَي الانفصال والامتلاء وكرت الحجز وشاشة المصاريف.
```
⚠️ لا تحط `CrossAxisAlignment.stretch` في `Row` جوّا `ListView`: يطلب ارتفاع لا نهائي ويكسر الصفحة.

### 8.2 Auth (`features/auth/widgets/`) — تنفع لأي فورم

| الويدجت | الـ Constructor | الاستخدام |
|---|---|---|
| `AuthTextField` | `label`, `controller`, `hint`, `icon` (مطلوبة) + `focusNode`, `obscure=false`, `onToggleObscure`, `keyboardType`, `inputFormatters`, `textInputAction=next`, `autofillHints`, `validator`, `onSubmitted`, `enabled=true`, `autofocus=false` | حقل إدخال بستايل التطبيق |
| `PrimaryButton` | `label`, `busyLabel`, `busy`, `onPressed` (مطلوبة) + `icon = Icons.arrow_forward_rounded` | زر رئيسي يعرض "جاري..." |
| `StatusBanner` | `message` + `tone = StatusTone.error` + `onDismiss` | رسالة خطأ/نجاح |
| `StatusTone` | enum: `error`, `success` | |
| `AuthHeader` | `height`, `title` + `subtitle` | هيدر داكن مع زر رجوع |
| `LoginHeader` | `height` | هيدر صفحة الدخول |
| `AuthSheet` | `minHeight`, `child` | الورقة البيضاء تحت الهيدر |
| `FieldLinesPainter` | `CustomPainter(color)` | خطوط زخرفية بالهيدر |
| `PasswordStrength` | `password` | 3 أشرطة Weak / Fair / Strong تحت حقل كلمة سر جديدة. تستخدمها `SignUpPage` و `NewPasswordStep` |
| `BackToSignIn` | `enabled` | زر نصي "Back to sign in" يسوي `maybePop` |

```dart
StatusBanner(message: _error!, onDismiss: () => setState(() => _error = null));
StatusBanner(message: 'Saved', tone: StatusTone.success);

PrimaryButton(label: 'Save', busyLabel: 'Saving…', busy: _busy, onPressed: _save);

// مؤشر القوة يتحدّث مع كل حرف، ويعيد بناء الأشرطة بس مو الصفحة كلها
ValueListenableBuilder<TextEditingValue>(
  valueListenable: _password,
  builder: (context, value, _) => PasswordStrength(password: value.text),
);
```

خطوات نسيت كلمة السر (كلها ترسم فقط، والصفحة `ForgotPasswordPage` هي اللي تستدعي الـ API). ترتيب الخطوات في القسم [9](#9-الصفحات):

| الويدجت | الـ Constructor | الخطوة |
|---|---|---|
| `ForgotEmailStep` | `formKey`, `email`, `busy`, `error`, `onDismissError`, `onSubmit` + `static validateEmail` | 1: كتابة الإيميل |
| `ResetCodeStep` | `formKey`, `email` (String), `code`, `busy`, `error`, `onDismissError`, `onSubmit`, `secondsUntilResend`, `onResend`, `onChangeEmail` + `static validateCode` | 2: كتابة الرمز (أرقام فقط، 6 بالضبط) |
| `NewPasswordStep` | `formKey`, `password`, `confirm`, `busy`, `error`, `onDismissError`, `onSubmit` — StatefulWidget (فيه إظهار/إخفاء فقط) | 3: كلمة السر الجديدة مرتين |
| `ResetDoneStep` | `onBackToSignIn` | النهاية: تم التغيير |

### 8.3 الخريطة (`features/map/widgets/`)

| الويدجت | الـ Constructor | الوصف |
|---|---|---|
| `ChargerPin` | `type: ChargerType` | الدبوس على الخريطة (محطة/بيت) |
| `ChargerRow` | `charger: Charger`, `onTap` | صف محطة في القائمة |
| `QuarterHourPicker` | `title`, `initialMinutes`, `isClosingTime` | عجلة وقت بالربع ساعة |

```dart
final minutes = await QuarterHourPicker.show(context, title: 'Opens at', initialMinutes: 360);
// int? — دقائق، أو null لو سكّر. للإغلاق: isClosingTime: true و 00:00 ترجع 1440
```

### 8.4 صفحة المحطة (`features/station/widgets/`)

| الويدجت | الـ Constructor | الوصف |
|---|---|---|
| `StationInfoCard` | `charger: Charger`, `showBays = false` | الاسم، الساعات، العنوان، المالك، وزر الاتجاهات |
| `DirectionsButton` | `charger: Charger`, `openMaps = openGoogleMapsDirections` | زر "Directions in Google Maps". لو ما انفتح يطلع SnackBar. `openMaps` للاختبارات بس |
| `SignInCard` | `onSignIn` | "سجل دخول عشان تحجز" |
| `DriversOnlyCard` | `role: String` | للـ Admin والـ Station Owner: "Booking is for EV Drivers" بدل قسم الحجز |
| `SectionTitle` | `SectionTitle('DAY', note: '...')` | عنوان قسم رمادي |
| `PickChip` | `label`, `selected`, `onTap` (null = معطل ومشطوب), `tabular = false` | شيب اختيار عام ⭐ |
| `DayPicker` | `today`, `daysAhead`, `selected` (int offset), `onPick: ValueChanged<int>` | صف الأيام |
| `BayCard` | `bay: BayAvailability`, `currency`, `when` (`"today"`), `selected`, `onTap?` | كرت مقبس + الفترات الفاضية |
| `DurationPicker` | `choices: List<int>`, `selected`, `fitsSomewhere: bool Function(int)`, `onPick` | اختيار المدة |
| `StartTimePicker` | `day: ChargerAvailability`, `bay`, `minutes`, `when`, `selected: int?`, `onPick` | أوقات البداية |
| `BookingBar` | `title`, `detail`, `busy`, `onReview?` | الشريط السفلي |
| `BookingSummarySheet` | `station`, `bay`, `date`, `start`, `minutes`, `quote`, `currency` | ملخص + تأكيد |
| `BookingCodeSheet` | `booking: Booking` (فيه `accessCode`) | بعد الحجز في محطة فيها Keypad: Booking confirmed + الرمز + متى يشتغل + زر **Go to my bookings**. تبقى لين السائق يسكرها، وبعدها تفتح My bookings |

```dart
final ok = await BookingSummarySheet.show(context,
  station: day.chargerName, bay: bay, date: date, start: 600, minutes: 60,
  quote: day.quote(bay, 60), currency: day.currency);
if (ok == true) { /* احجز */ }

// بعد createBooking:
if (booking.hasAccessCode) await BookingCodeSheet.show(context, booking: booking);
AppNavigator.afterBooking(context, booking);   // يفتح My bookings
```

### 8.5 المحفظة (`features/wallet/widgets/`)

| الويدجت | الـ Constructor | الوصف |
|---|---|---|
| `BalanceHeader` | `title`, `caption`, `balanceQirsh: ValueListenable<int?>` | الرصيد الكبير |
| `TopUpForm` | `onToppedUp?: VoidCallback` | فورم الشحن كامل (يستخدم WalletStore). `onToppedUp` ينادى بعد نجاح الشحن |
| `CardPreview` | `number`, `name`, `expiry` | رسمة البطاقة |
| `QuickAmountChip` | `amount: int`, `selected`, `onTap?` | زر 3 / 5 / 10 |
| `HistoryRow` | `entry: WalletTransaction` | سطر في السجل |
| `CardNumberFormatter` | `TextInputFormatter` | `4242 4242 4242 4242` |
| `ExpiryFormatter` | `TextInputFormatter` | `08/29` |
| `MoneyFormatter` | `TextInputFormatter` | حتى 6 أرقام + خانتين عشرية |

```dart
AuthTextField(label: 'Price', hint: '0.85', icon: Icons.payments_outlined,
  controller: _price, inputFormatters: [MoneyFormatter()],
  keyboardType: const TextInputType.numberWithOptions(decimal: true));
```

### 8.6 صاحب المحطة

| الويدجت | الملف | الـ Constructor |
|---|---|---|
| `PlaceStatusCard` | `station_owner/status/widgets/place_status_card.dart` | `place: OwnerPlace` — وفيه getter `todayLine`. تحت الاسم ★ متوسط التقييم لو فيه |
| `OwnerSessionCard` | `station_owner/sessions/widgets/owner_session_card.dart` | `session: OwnerSession`, `onRate?` (null = بدون زر). السائق ومتوسطه ("New driver" لو محد قيّمه)، المكان، الوقت، Charged for، You earned، ثم زر **Rate the driver** أو `MyRatingLine` |
| `EarningsBarChart` | `station_owner/dashboard/widgets/earnings_bar_chart.dart` | `places: List<PlaceEarnings>`, `currency` — أعمدة أفقية (`barThickness = 18`) |
| `BusyHoursChart` | `station_owner/dashboard/widgets/busy_hours_chart.dart` | `busyHours: List<double>` (24), `totalBays` — تفاعلي بالضغط |

### 8.7 الحجوزات والقائمة الرئيسية

| الويدجت | الملف | الـ Constructor |
|---|---|---|
| `BookingCard` | `booking/my_bookings_page.dart` | `booking: Booking`, `busy = false`, `isNew = false` (إطار أخضر وكلمة New للحجز اللي توّه انحجز), `onCancel?` (null = بدون زر إلغاء), `onOpenCharging?`, `onRate?` (null = بدون زر تقييم). لو `booking.hasAccessCode` يعرض `KeypadCodeBox` فوق المبالغ. لو `booking.myRating` موجود يعرض `MyRatingLine` بدل زر **Rate this station** |
| `HomeMenuPage` | `home/home_menu_page.dart` | `items: List<HomeMenuItem>`, `sectionLabel = 'Manage'` — صفحة كاملة بهيدر وزر خروج |
| `HomeMenuItem` | نفس الملف (كلاس بيانات، مو ويدجت) | `icon`, `title`, `subtitle`, `onTap` |

### 8.8 My profile (`features/profile/widgets/`)

| الويدجت | الـ Constructor | الوصف |
|---|---|---|
| `ProfileHeader` | `user: SessionUser` | الهيدر المتدرج: سهم رجوع (لو فيه صفحة قبل)، الأحرف الأولى، الاسم، `@اسم المستخدم`، الدور. وفيه `static initialsOf(user)` → `"KZ"` |
| `ProfileDetails` | `user: SessionUser` | كرت المعلومات: Full name, User name, Email, Phone ("Not added" لو فاضي), Role, Member since |

### 8.9 التقييم (`features/rating/`) — مشتركة بين السائق وصاحب المحطة

| الويدجت | الملف | الـ Constructor / الاستخدام |
|---|---|---|
| `RatingSheet` | `rating/rating_sheet.dart` | `RatingSheet.show(context, title:, subtitle:, hint:, send: (stars, comment) => ...)` → `Future<Rating?>`. النجوم إجبارية والنص اختياري. ما تعرف مين تقيّم: الصفحة تعطيها `rateStation` أو `rateDriver`. لو الـ API رفض، الرسالة تطلع داخل الورقة وما تنقفل |
| `RatingsPanel` | `rating/ratings_panel.dart` | `title`, `load: () => Future<RatingSummary>`, `emptyText`, `showStation = false`, `preview = 3`. يحمّل بنفسه: المتوسط الكبير + النجوم + آخر 3 تعليقات + "See more ratings" (ورقة فيها آخر 20) |
| `StarPicker` | `rating/widgets/star_picker.dart` | `value` (0 = ما اختار)، `onChanged`. خمس نجوم كبار وكلمة تحتها: Terrible / Bad / Okay / Good / Excellent. كل نجمة لها `ValueKey('star-N')` للتستات |
| `StarRow` | `rating/widgets/star_row.dart` | `stars: double`, `size = 16`. للعرض بس، تدعم النص نجمة |
| `RatingTile` | `rating/widgets/rating_tile.dart` | `rating`, `showStation = false`. سطر الاسم (أو المحطة) والنجوم، التعليق، التاريخ |
| `MyRatingLine` | `rating/widgets/my_rating_line.dart` | `rating`, `label = 'Your rating'`. التقييم اللي انعطى على كرت خلاص انقيّم |
| `RateButton` | `rating/widgets/rate_button.dart` | `label`, `onPressed`. الزر البرتقالي المحدد بنجمة |

---

## 9. الصفحات

**١٩ صفحة.** كل وحدة هنا: وين ملفها بالضبط، كيف تُنشأ، من يفتحها، وش تنادي من الـ API، وأي ويدجتات تركّبها.

> **القاعدة في المشروع:** الصفحة تمسك الحالة وتنادي الـ API، والويدجتات تحتها ترسم بس. كل صفحة كبيرة انقسمت على مجلد `widgets/` جنبها، وكل ملف ويدجت يبدأ بسطر `// Used by:` يقول من يستخدمه.

### 9.1 جدول سريع: كل صفحة ووين كودها

| # | الصفحة | الملف | أسطر | ويدجتاتها | لمن |
|---|---|---|---|---|---|
| 1 | `MapPage` | `features/map/map_page.dart` | 563 | `map/widgets/` | الجميع |
| 2 | `StationDetailsPage` | `features/station/station_details_page.dart` | 520 | `station/widgets/` (١١ ملف) + `RatingsPanel` | الجميع |
| 3 | `AddChargerPage` | `features/map/add_charger_page.dart` | 633 | `map/widgets/` (٥ ملفات) | Station Owner |
| 4 | `LoginPage` | `features/auth/login_page.dart` | 360 | `auth/widgets/` | الجميع |
| 5 | `SignUpPage` | `features/auth/sign_up_page.dart` | 657 | `auth/widgets/` | الجميع |
| 6 | `ForgotPasswordPage` | `features/auth/forgot_password_page.dart` | 339 | `auth/widgets/` (٤ خطوات) | الجميع |
| 7 | `HomeMenuPage` | `features/home/home_menu_page.dart` | 304 | — | قالب للأدوار الثلاثة |
| 8 | `EvDriverHomePage` | `features/ev_driver/ev_driver_home_page.dart` | 61 | — | EV Driver |
| 9 | `StationOwnerHomePage` | `features/station_owner/station_owner_home_page.dart` | 108 | — | Station Owner |
| 10 | `AdminHomePage` | `features/admin/admin_home_page.dart` | 95 | — | Admin |
| 11 | `ProfilePage` | `features/profile/profile_page.dart` | 97 | `profile/widgets/` + `RatingsPanel` (للسائق) | الجميع |
| 12 | `MyBookingsPage` | `features/booking/my_bookings_page.dart` | 305 | `booking/widgets/` + `RatingSheet` | EV Driver |
| 13 | `ChargingDetailsPage` | `features/charging/charging_details_page.dart` | 460 | `charging/widgets/` (٧ ملفات) + `RatingSheet` | EV Driver |
| 14 | `SpendingPage` | `features/ev_driver/spending/spending_page.dart` | 200 | `spending/widgets/` (٤ ملفات) | EV Driver |
| 15 | `MyStationStatusPage` | `features/station_owner/status/my_station_status_page.dart` | 184 | `status/widgets/` | Station Owner |
| 16 | `DashboardPage` | `features/station_owner/dashboard/dashboard_page.dart` | 229 | `dashboard/widgets/` | Station Owner |
| 17 | `RateDriversPage` | `features/station_owner/sessions/rate_drivers_page.dart` | 195 | `sessions/widgets/` + `RatingSheet` | Station Owner |
| 18 | `StationRequestsPage` | `features/admin/station_requests_page.dart` | 223 | `admin/widgets/` | Admin |
| 19 | `WalletPage` | `features/wallet/wallet_page.dart` | 227 | `wallet/widgets/` (٦ ملفات) | الجميع (بثلاث صيغ) |

---

### 9.2 الخريطة والمحطات

#### 1. `MapPage` — `features/map/map_page.dart`
```dart
const MapPage({super.key})
```
| | |
|---|---|
| **من يفتحها** | `main.dart` (نقطة البداية)، وزر "Search for station" في الصفحة الرئيسية |
| **تنادي** | `chargers(latitude, longitude, radiusKm)` · `LocationService.instance.current` |
| **تفتح** | `StationDetailsPage` (ضغط دبوس أو صف) · `AddChargerPage` (زر + لصاحب المحطة) · زر الحساب: `LoginPage` أو الصفحة الرئيسية للدور |
| **زر الرجوع** | يظهر لو انفتحت من الصفحة الرئيسية (`_canGoBack`). وزر الحساب وقتها يرجع لنفس الرئيسية بدل ما يفتح وحدة ثانية |
| **`didPopNext`** | لما ترجع الخريطة للشاشة ترسم نفسها من جديد، عشان زر الحساب وزر Add يتبعون تسجيل الدخول والخروج |
| **ويدجتاتها** | `map/widgets/charger_pin.dart` · `map/widgets/charger_row.dart` · `lib/widgets/volt_mark.dart` |
| **كلاسات داخلية** | `_MeDot` (نقطة موقعك) · `_VoltHubBadge` (الشعار فوق الخريطة) · `_RoundButton` · `_LocationNote` · `_Empty` |

#### 2. `StationDetailsPage` — `features/station/station_details_page.dart`
```dart
const StationDetailsPage({super.key, required Charger charger})
```
| | |
|---|---|
| **من يفتحها** | `MapPage` |
| **تنادي** | `availability(chargerId, date)` · `createBooking(bayId, start, end)` · `stationRatings(chargerId)` (عن طريق `RatingsPanel`، للكل حتى بدون دخول) |
| **تفتح** | `LoginPage(returnWhenSignedIn: true)` · `MyBookingsPage(justBooked:)` تلقائياً بعد الحجز (`AppNavigator.afterBooking`) |
| **ويدجتاتها** | `station_info_card` · `directions_button` (داخل بطاقة المعلومات، يفتح Google Maps للمحطة أو البيت) · `rating/ratings_panel` ("Driver ratings" تحت معلومات المحطة) · `sign_in_card` · `drivers_only_card` · `day_picker` · `bay_card` · `duration_picker` · `start_time_picker` · `pick_chip` · `booking_bar` · `booking_summary_sheet` · `booking_code_sheet` · `lib/widgets/section_title.dart` |
| **كلاسات داخلية** | `_Note` |
| **التفاصيل** | 📖 `features/station/README.md` — قواعد الحجز الاثنتا عشرة ومن أين تأتي البيانات |

#### 3. `AddChargerPage` — `features/map/add_charger_page.dart`
```dart
const AddChargerPage({super.key})
```
| | |
|---|---|
| **من يفتحها** | زر + في `MapPage`، و"Add station" في صفحة صاحب المحطة |
| **تنادي** | `addCharger(name, address, type, lat, lng, bays, opensAt, closesAt)` |
| **ثلاث خطوات** | نوع المكان ← تحديد الموقع على الخريطة ← التفاصيل والمنصات. زر الرجوع في الجوال يرجع خطوة وحدة (`PopScope`) |
| **بعد الإرسال** | تفتح `MyStationStatusPage(justAdded:)` (`AppNavigator.afterAddingStation`) |
| **ويدجتاتها** | `map/widgets/kind_card` (نوع المكان) · `time_tile` (ساعات العمل) · `bay_card` (منصة واحدة) · `bay_draft` (بيانات المنصة قبل الإرسال) · `quarter_hour_picker` · `auth/widgets/auth_text_field` · `primary_button` · `status_banner` |

> ⚠️ **في `BayCard` اثنتان بنفس الاسم**، كل وحدة في مجلد غير:
> - `map/widgets/bay_card.dart` — منصة **قيد التسجيل**: حقول السرعة والسعر والقدرة (تستخدم `BayDraft` و`SpeedChip`)
> - `station/widgets/bay_card.dart` — منصة **على صفحة المحطة**: حالتها الآن وأوقاتها الفاضية
>
> ما تتعارضان لأن كل وحدة داخل ميزتها، بس انتبه أي وحدة تستورد.

---

### 9.3 الحساب

#### 4. `LoginPage` — `features/auth/login_page.dart`
```dart
const LoginPage({super.key, bool returnWhenSignedIn = false})
```
`returnWhenSignedIn: true` تعني ارجع للصفحة السابقة بعد الدخول بدل ما تروح للصفحة الرئيسية — تستخدمها `StationDetailsPage` عشان السائق يرجع لنفس المحطة.

| | |
|---|---|
| **من يفتحها** | زر الحساب في `MapPage` · `SignInCard` في صفحة المحطة |
| **تنادي** | `login(identifier, password)` |
| **تفتح** | `SignUpPage` · `ForgotPasswordPage` |
| **ويدجتاتها** | `auth_sheet` · `auth_text_field` · `login_header` · `primary_button` · `status_banner` |
| **كلاسات داخلية** | `_RememberMe` |

#### 5. `SignUpPage` — `features/auth/sign_up_page.dart`
```dart
const SignUpPage({super.key, bool returnWhenSignedIn = false})
```
بعد إنشاء الحساب تسجّل الدخول بنفسها وتفتح الصفحة الرئيسية، أو ترجع للمحطة لو كان السائق في نص الحجز. لو الحساب انعمل والدخول فشل، ترجع لـ `LoginPage` واسم المستخدم مكتوب.

| | |
|---|---|
| **من يفتحها** | `LoginPage` |
| **تنادي** | `register(fullName, userName, email, phoneNumber, password, role)` ثم `login(...)` |
| **ويدجتاتها** | `auth_header` · `auth_sheet` · `auth_text_field` · `password_strength` · `primary_button` · `status_banner` |
| **كلاسات داخلية** | `_RoleChoice` (enum بـ `label`/`icon`/`blurb`) · `_RoleCard` · `_RadioDot` · `_TermsCheckbox` |

#### 6. `ForgotPasswordPage` — `features/auth/forgot_password_page.dart`
```dart
const ForgotPasswordPage({super.key})
```
| | |
|---|---|
| **من يفتحها** | `LoginPage` ("Forgot password?") — وترجع لها بالإيميل، فينكتب في خانة الدخول |
| **زر الرجوع** | في نص الخطوات يرجع لخطوة الإيميل، و"Back to sign in" يطلع من الصفحة |
| **تنادي** | `forgotPassword(email)` ← `verifyResetCode(email, code)` ← `resetPassword(...)` |
| **ويدجتاتها** | `auth_header` · `auth_sheet` · `forgot_email_step` · `reset_code_step` · `new_password_step` · `reset_done_step` |

أربع خطوات في **صفحة واحدة**، والـ enum الخاص `_Step` يحدد أي خطوة تنرسم:

```
_Step.email        ForgotEmailStep   Send code ─────────────► forgotPassword(email)
   │ ok
_Step.code         ResetCodeStep     6th digit / Verify ────► verifyResetCode(email, code)
   │ ok                              Send a new code ───────► forgotPassword(email), after 60s
   │                                 Use a different email ─► back to _Step.email
_Step.newPassword  NewPasswordStep   Reset password ────────► resetPassword(email, code, ...)
   │ ok
_Step.done         ResetDoneStep     Back to sign in ───────► maybePop()
```

`ok` يعني الدالة رجعت `null`. لو رجعت نص، الصفحة تبقى في نفس الخطوة وتعرض الرسالة.

الصفحة تمسك كل شي مشترك بين الخطوات:
- الـ controllers: `_email` و `_code` و `_password` و `_confirm`
- `_busy` و `_error`: أي خطأ من الـ API ينعرض في `StatusBanner` داخل الخطوة الحالية
- `_secondsUntilResend`: عداد زر إعادة الإرسال، يمشي بـ `Timer.periodic`
- `_lastCheckedCode`: عشان التحقق التلقائي ما يرسل نفس الرمز الغلط مرتين

---

### 9.4 الصفحات الرئيسية (قالب واحد، ثلاثة أدوار)

#### 7. `HomeMenuPage` — `features/home/home_menu_page.dart`
```dart
const HomeMenuPage({super.key, required String sectionLabel, required List<HomeMenuItem> items})

const HomeMenuItem({
  required IconData icon,
  required String title,
  required String subtitle,
  required VoidCallback onTap,
})
```
القالب اللي تبني عليه الأدوار الثلاثة صفحاتها: الرأس بالشعار واسم المستخدم، وقائمة بطاقات، وزر Sign out.

| | |
|---|---|
| **تنادي** | `logout()` |
| **ويدجتاتها** | `lib/widgets/volt_mark.dart` · `auth/widgets/auth_sheet` · `auth/widgets/field_lines_painter` |
| **كلاسات داخلية** | `_Header` · `_SectionLabel` · `_Row` (بطاقة واحدة) |

#### 8. `EvDriverHomePage` — `features/ev_driver/ev_driver_home_page.dart`
```dart
const EvDriverHomePage({super.key})
```
`HomeMenuPage` بخمس بطاقات: **My profile** · **Search for station** · **My bookings** · **My spending** · **Check my balance**.
ما تنادي الـ API أبداً — بس تركّب القائمة.

#### 9. `StationOwnerHomePage` — `features/station_owner/station_owner_home_page.dart`
```dart
const StationOwnerHomePage({super.key})
```
| | |
|---|---|
| **تنادي** | `ownerStatus()` — عشان تعرف `dashboardUnlocked` |
| **البطاقات** | My profile · Search for station · Add station · My station status · **Rate drivers** · Earnings · Dashboard |
| **الشرط** | بطاقة Dashboard **ما تنرسم أصلاً** إلا لو `_dashboardUnlocked` — يعني ٥ أماكن معتمدة أو أكثر |

#### 10. `AdminHomePage` — `features/admin/admin_home_page.dart`
```dart
const AdminHomePage({super.key})
```
| | |
|---|---|
| **تنادي** | `pendingChargers()` — عشان الرقم على بطاقة الطلبات |
| **البطاقات** | Station requests (مع العدد) · All stations · Platform wallet · My profile |

#### 11. `ProfilePage` — `features/profile/profile_page.dart`
```dart
const ProfilePage({super.key})
```
| | |
|---|---|
| **من يفتحها** | "My profile" في الأدوار الثلاثة، وبعد الدخول لحساب بلا دور |
| **تنادي** | `logout()` · وللـ EV Driver بس: `myDriverRatings()` (عن طريق `RatingsPanel`). باقي البيانات من `session.user` |
| **تعرض** | الاسم، اسم المستخدم، الإيميل، الجوال، الدور، Member since، وللسائق "Your rating from station owners" (متوسطه وش كتبوا عنه)، وزر Sign out |
| **ويدجتاتها** | `profile/widgets/profile_header` · `profile/widgets/profile_details` · `rating/ratings_panel` (`showStation: true`) |
| **⚠️** | **ما تعرض أي توكنات** — بدّلت `SessionPage` القديمة |

---

### 9.5 صفحات السائق

#### 12. `MyBookingsPage` — `features/booking/my_bookings_page.dart`
```dart
const MyBookingsPage({super.key, Booking? justBooked})
```
`justBooked` هو الحجز اللي توّه انحجز: يطلع أول واحد بإطار أخضر، وفوقه رسالة "Booking confirmed".

| | |
|---|---|
| **من يفتحها** | "My bookings" في الصفحة الرئيسية، وتلقائياً بعد تأكيد الحجز |
| **تنادي** | `myBookings()` · `cancelBooking(id)` · `rateStation(...)` (من `RatingSheet`) |
| **تفتح** | `ChargingDetailsPage(bookingId:)` · `RatingSheet` (زر **Rate this station** لو `booking.canRate`) · `MapPage` (زر **Find a station** لو ما فيه حجوزات) |
| **ويدجتاتها** | `booking/widgets/booking_card.dart` · `auth/widgets/status_banner` · `rating/rating_sheet` |
| **مؤقت** | `Timer.periodic(5s)` — بس لما يكون فيه حجز شغّال ومربوط بلمبة |

الكرت نفسه في ملف مستقل:

```dart
// features/booking/widgets/booking_card.dart
const BookingCard({
  super.key,
  required Booking booking,
  bool busy = false,
  bool isNew = false,
  VoidCallback? onCancel,
  VoidCallback? onOpenCharging,
  VoidCallback? onRate,
})
```
يعرض: اسم المحطة، التاريخ والوقت، رمز الـ Keypad (لو الحجز ما خلص)، سطر أحمر لو انفصل الشاحن، سطر أخضر لو امتلت البطارية، المبالغ الثلاثة، وزرّي **Charging details** و**Cancel booking**.
وبعد ما تخلص الجلسة وتكون فعلاً شحنت: زر **Rate this station**، أو `MyRatingLine` ("Your rating ★★★★☆") لو قيّمت.

#### 13. `ChargingDetailsPage` — `features/charging/charging_details_page.dart`
```dart
const ChargingDetailsPage({super.key, required int bookingId})
```
| | |
|---|---|
| **من يفتحها** | زر **Charging details** في `MyBookingsPage` (للحجز المربوط بلمبة فقط) |
| **تنادي** | `chargingSession(id)` كل ثانيتين · `continueCharging(id)` · `endCharging(id)` · `rateStation(...)` بعد الفاتورة |
| **ويدجتاتها** | `charging_header` · `state_line` · `battery_gauge` · `meter_tiles` · `disconnected_dialog` · `battery_full_dialog` · `session_receipt` · `lib/widgets/detail_line.dart` · `rating/rating_sheet` · `rating/widgets/rate_button` · `rating/widgets/my_rating_line` |
| **التقييم** | تحت الفاتورة زر **Rate this station** لو `session.canRate`. الصفحة توقف السؤال بعد ما تخلص الجلسة، فتحفظ التقييم اللي انعطى في `_rated` وتعرضه بدل الزر |
| **زر الختام** | تحت الفاتورة **Back to my bookings** |
| **مؤقتان** | `2s` تسأل الـ API · `200ms` تكمل العدّ محلياً عشان الأرقام تمشي ناعم |
| **بعد الإنهاء** | أي رد من `chargingSession` يوصل بعد ما تنعرض الفاتورة ينهمل، لأنه طالع قبل الإنهاء وقراءته أقدم منها. انكتشف على البورد في 2026-12-20 لما أخذ الإنهاء 10 ثواني، وعليه تست `a late poll does not take the receipt away` |
| **التفاصيل** | 📖 `features/charging/README.md` |

ويدجتات المجلد:

| الملف | الكلاس | وش يرسم |
|---|---|---|
| `charging_header.dart` | `ChargingHeader` | اسم المحطة والمنصة والوقت والقدرة، أعلى الصفحة |
| `state_line.dart` | `StateLine` | السطر الملوّن تحت البطارية: يشحن / موقوف / خلص |
| `battery_gauge.dart` | `BatteryGauge` | البطارية اللي تمتلي خلال ٥ دقايق شحن |
| `meter_tiles.dart` | `MeterTiles` | مربعا ENERGY و SPENT |
| `disconnected_dialog.dart` | `DisconnectedDialog` | السؤال لما ينفصل الشاحن |
| `battery_full_dialog.dart` | `BatteryFullDialog` | خبر امتلاء البطارية (مو سؤال) |
| `session_receipt.dart` | `SessionReceipt` | الفاتورة النهائية |

#### 14. `SpendingPage` — `features/ev_driver/spending/spending_page.dart`
```dart
const SpendingPage({super.key})
```
| | |
|---|---|
| **من يفتحها** | "My spending" في الصفحة الرئيسية |
| **تنادي** | `driverSpending()` — **طلب واحد فقط**، والفترات الثلاث تتقطّع منه محلياً |
| **ويدجتاتها** | `period_tiles` (+ `enum SpendPeriod`) · `daily_spend_chart` · `station_spend_list` · `spend_card` · `lib/widgets/detail_line.dart` |
| **التفاصيل** | 📖 `features/ev_driver/spending/README.md` |

| الملف | الكلاس | وش يرسم |
|---|---|---|
| `period_tiles.dart` | `PeriodTiles` + `enum SpendPeriod` | المربعات الثلاثة: اليوم / الأسبوع / الشهر |
| `daily_spend_chart.dart` | `DailySpendChart` | عمود لكل يوم، تضغط عليه يقرأ لك اليوم |
| `station_spend_list.dart` | `StationSpendList` | أعمدة أفقية: وين راحت الفلوس |
| `spend_card.dart` | `SpendCard` | الصندوق الأبيض بعنوان رمادي، يتكرر ثلاث مرات |

---

### 9.6 صفحات صاحب المحطة

#### 15. `MyStationStatusPage` — `features/station_owner/status/my_station_status_page.dart`
```dart
const MyStationStatusPage({super.key, String? justAdded})
```
`justAdded` اسم المكان اللي توّه انرسل طلبه: تطلع فوق رسالة إن الطلب وصل للأدمن.

| | |
|---|---|
| **تنادي** | `ownerStatus()` — **يحدّث كل دقيقة** بـ `Timer.periodic` |
| **ويدجتاتها** | `status/widgets/place_status_card` · `auth/widgets/status_banner` |
| **كلاسات داخلية** | `_SummaryTop` |
| **⚠️** | للعرض فقط — ما فيها أي تعديل |

#### 16. `DashboardPage` — `features/station_owner/dashboard/dashboard_page.dart`
```dart
const DashboardPage({super.key})
```
| | |
|---|---|
| **تنادي** | `ownerDashboard()` — الـ API يرفضها بـ 400 لو أقل من ٥ أماكن معتمدة |
| **ويدجتاتها** | `dashboard/widgets/earnings_bar_chart` (أعمدة أفقية لكل مكان) · `busy_hours_chart` (٢٤ عمود، ساعة لكل عمود) |
| **كلاسات داخلية** | `_Total` |

#### 17. `RateDriversPage` — `features/station_owner/sessions/rate_drivers_page.dart`
```dart
const RateDriversPage({super.key})
```
| | |
|---|---|
| **من يفتحها** | "Rate drivers" في `StationOwnerHomePage` |
| **تنادي** | `ownerSessions()` · `rateDriver(bookingId, stars, comment)` (من `RatingSheet`) |
| **تعرض** | الجلسات اللي **خلصت وفعلاً شحنت** في أماكنه، الأحدث أول (آخر 50). فوقها فلتر: **To rate** (الافتراضي) و **All** |
| **ويدجتاتها** | `sessions/widgets/owner_session_card` · `rating/rating_sheet` · `auth/widgets/status_banner` |
| **بعد التقييم** | الكرت يتبدّل مكانه بـ `session.rated(rating)`، ويظل ظاهر تحت To rate لين التحميل الجاي (`_ratedNow`) عشان يشوف النجوم اللي عطاها |
| **التفاصيل** | 📖 `features/rating/README.md` |

---

### 9.7 صفحات الأدمن

#### 18. `StationRequestsPage` — `features/admin/station_requests_page.dart`
```dart
const StationRequestsPage({super.key})
```
| | |
|---|---|
| **تنادي** | `pendingChargers()` · `reviewCharger(id, approve: bool)` |
| **ويدجتاتها** | `admin/widgets/request_row.dart` (`RequestRow`) · `admin/widgets/request_sheet.dart` (`RequestSheet`) |
| **⚠️** | **بدون سبب** — موافقة أو رفض فقط، لا حقل ملاحظات |

`RequestRow` صف الطلب في القائمة، و`RequestSheet` الورقة اللي تطلع من تحت: تفاصيل المكان ومنصاته وزرّا الموافقة والرفض.

---

### 9.8 المحفظة (صفحة واحدة، ثلاث صيغ)

#### 19. `WalletPage` — `features/wallet/wallet_page.dart`
```dart
const WalletPage({
  super.key,
  String title = 'My balance',
  String caption = 'Available to spend',
  bool canTopUp = true,
  bool returnAfterTopUp = false,   // من ملخص الحجز: تتسكر بعد الشحن وترجع للملخص
})
```
| | |
|---|---|
| **تنادي** | `WalletStore.instance.refresh()` — ما تكلّم `ApiClient` مباشرة |
| **ويدجتاتها** | `balance_header` · `top_up_form` · `history_row` · `card_preview` · `card_input_formatters` · `quick_amount_chip` |
| **كلاسات داخلية** | `_NothingYet` |

نفس الصفحة للأدوار الثلاثة، يتغير بس النص والسماح بالشحن:

| الدور | title | caption | canTopUp |
|---|---|---|---|
| EV Driver | `My balance` | `Available to spend` | `true` |
| Station Owner | `Earnings` | `Charging revenue from your stations` | `false` |
| Admin | `Platform wallet` | `Booking fees collected` | `false` |

> **ليش رصيد صاحب المحطة صغير؟** الحجز يدخّل فلوس لمحفظته ولا يطلّع منها شي، فالـ API
> يحوّل الرصيد كامل لحسابه البنكي **كل سبت** ويسجّله صف `Withdrawal` (سالب، أيقونة بنك،
> نص `Transferred to your bank`). يعني `Earnings` = أرباحه من آخر تحويل، مو من يوم ما سجّل.

---

### 9.9 من يفتح من — شجرة التنقل

```
main.dart
└── MapPage ──────────────────► StationDetailsPage ──► LoginPage (returnWhenSignedIn)
      │                               └──────────────► MyBookingsPage (تلقائياً بعد الحجز)
      │                               └──────────────► Google Maps (برا التطبيق، من DirectionsButton)
      ├──────────────────────► AddChargerPage        (صاحب المحطة)
      └──────────────────────► LoginPage ──► SignUpPage
                                       └──► ForgotPasswordPage

بعد تسجيل الدخول، حسب الدور:

EvDriverHomePage ──► ProfilePage · MapPage · MyBookingsPage ──► ChargingDetailsPage ──► RatingSheet
                 │                                         └──► RatingSheet (Rate this station)
                 └─► SpendingPage · WalletPage

StationOwnerHomePage ──► ProfilePage · MapPage · AddChargerPage · MyStationStatusPage
                     └─► RateDriversPage ──► RatingSheet
                     └─► DashboardPage · WalletPage(Earnings)

AdminHomePage ──► StationRequestsPage · MapPage · WalletPage(Platform) · ProfilePage
```

---

### 9.10 فهرس كل ملفات الويدجتات

كل ملف في `widgets/` بالمشروع، بكلاسه ومن يستخدمه. مأخوذ من سطر `// Used by:` داخل كل ملف.

**مشتركة بين كل الميزات** — `lib/widgets/`

| الملف | الكلاس | من يستخدمه |
|---|---|---|
| `bay_status_dot.dart` | `BayStatusDot` | — |
| `detail_line.dart` | `DetailLine` | ChargingDetailsPage, SessionReceipt, BatteryFullDialog, |
| `keypad_code_box.dart` | `KeypadCodeBox` | BookingCard (My bookings) and BookingCodeSheet (right after booking) |
| `section_title.dart` | `SectionTitle` | StationDetailsPage, SpendingPage and RatingsPanel |
| `step_transition.dart` | `StepTransition` | ForgotPasswordPage and AddChargerPage |
| `volt_mark.dart` | `VoltMark` | — |

**auth — تنفع لأي فورم** — `lib/features/auth/widgets/`

| الملف | الكلاس | من يستخدمه |
|---|---|---|
| `auth_header.dart` | `AuthHeader` | — |
| `auth_sheet.dart` | `AuthSheet` | — |
| `auth_text_field.dart` | `AuthTextField` | — |
| `back_to_sign_in.dart` | `BackToSignIn` | ForgotEmailStep, ResetCodeStep and NewPasswordStep |
| `field_lines_painter.dart` | `FieldLinesPainter` | — |
| `forgot_email_step.dart` | `ForgotEmailStep` | ForgotPasswordPage |
| `login_header.dart` | `LoginHeader` | — |
| `new_password_step.dart` | `NewPasswordStep` | ForgotPasswordPage |
| `password_strength.dart` | `PasswordStrength` | SignUpPage and NewPasswordStep (forgot password) |
| `primary_button.dart` | `PrimaryButton` | — |
| `reset_code_step.dart` | `ResetCodeStep` | ForgotPasswordPage |
| `reset_done_step.dart` | `ResetDoneStep` | ForgotPasswordPage |
| `status_banner.dart` | `StatusTone`, `StatusBanner` | — |

**map — الخريطة وإضافة محطة** — `lib/features/map/widgets/`

| الملف | الكلاس | من يستخدمه |
|---|---|---|
| `bay_card.dart` | `BayCard` | AddChargerPage |
| `bay_draft.dart` | `BayDraft` | AddChargerPage and BayCard |
| `charger_pin.dart` | `ChargerPin` | — |
| `charger_row.dart` | `ChargerRow` | — |
| `kind_card.dart` | `KindCard` | AddChargerPage |
| `quarter_hour_picker.dart` | `QuarterHourPicker` | AddChargerPage, for "Opens" and "Closes" |
| `speed_chip.dart` | `SpeedChip` | BayCard |
| `time_tile.dart` | `TimeTile` | AddChargerPage |

**station — صفحة المحطة والحجز** — `lib/features/station/widgets/`

| الملف | الكلاس | من يستخدمه |
|---|---|---|
| `bay_card.dart` | `BayCard` | StationDetailsPage, once for every bay |
| `booking_bar.dart` | `BookingBar` | StationDetailsPage |
| `booking_code_sheet.dart` | `BookingCodeSheet` | StationDetailsPage |
| `booking_summary_sheet.dart` | `BookingSummarySheet` | StationDetailsPage |
| `day_picker.dart` | `DayPicker` | StationDetailsPage |
| `directions_button.dart` | `DirectionsButton` | StationInfoCard |
| `drivers_only_card.dart` | `DriversOnlyCard` | StationDetailsPage |
| `duration_picker.dart` | `DurationPicker` | StationDetailsPage |
| `pick_chip.dart` | `PickChip` | DayPicker, DurationPicker and StartTimePicker |
| `sign_in_card.dart` | `SignInCard` | StationDetailsPage |
| `start_time_picker.dart` | `StartTimePicker` | StationDetailsPage |
| `station_info_card.dart` | `StationInfoCard` | StationDetailsPage |

**booking — حجوزاتي** — `lib/features/booking/widgets/`

| الملف | الكلاس | من يستخدمه |
|---|---|---|
| `booking_card.dart` | `BookingCard` | MyBookingsPage |

**rating — التقييم بعد الشحن** — `lib/features/rating/`

| الملف | الكلاس | من يستخدمه |
|---|---|---|
| `rating_sheet.dart` | `RatingSheet` | MyBookingsPage, ChargingDetailsPage, RateDriversPage |
| `ratings_panel.dart` | `RatingsPanel` | StationDetailsPage, ProfilePage |
| `widgets/star_picker.dart` | `StarPicker` | RatingSheet |
| `widgets/star_row.dart` | `StarRow` | RatingTile, MyRatingLine, RatingsPanel, PlaceStatusCard, OwnerSessionCard |
| `widgets/rating_tile.dart` | `RatingTile` | RatingsPanel, and the "See all" sheet it opens |
| `widgets/my_rating_line.dart` | `MyRatingLine` | BookingCard, ChargingDetailsPage (under the receipt), OwnerSessionCard |
| `widgets/rate_button.dart` | `RateButton` | BookingCard, ChargingDetailsPage (under the receipt), OwnerSessionCard |

**charging — شاشة الشحن** — `lib/features/charging/widgets/`

| الملف | الكلاس | من يستخدمه |
|---|---|---|
| `battery_full_dialog.dart` | `BatteryFullDialog` | ChargingDetailsPage |
| `battery_gauge.dart` | `BatteryGauge` | ChargingDetailsPage |
| `charging_header.dart` | `ChargingHeader` | ChargingDetailsPage |
| `disconnected_dialog.dart` | `DisconnectedDialog` | ChargingDetailsPage |
| `meter_tiles.dart` | `MeterTiles` | ChargingDetailsPage |
| `session_receipt.dart` | `SessionReceipt` | ChargingDetailsPage |
| `state_line.dart` | `StateLine` | ChargingDetailsPage |

**spending — مصروفاتي** — `lib/features/ev_driver/spending/widgets/`

| الملف | الكلاس | من يستخدمه |
|---|---|---|
| `daily_spend_chart.dart` | `DailySpendChart` | SpendingPage |
| `period_tiles.dart` | `SpendPeriod`, `PeriodTiles` | SpendingPage |
| `spend_card.dart` | `SpendCard` | SpendingPage |
| `station_spend_list.dart` | `StationSpendList` | SpendingPage |

**station_owner — الحالة واللوحة** — `lib/features/station_owner/`

| الملف | الكلاس | من يستخدمه |
|---|---|---|
| `dashboard/dashboard_page.dart` | `DashboardPage` | — |
| `dashboard/widgets/busy_hours_chart.dart` | `BusyHoursChart` | DashboardPage |
| `dashboard/widgets/earnings_bar_chart.dart` | `EarningsBarChart` | DashboardPage |
| `owner_formats.dart` | `amount`, `dayRange` | PlaceStatusCard, DashboardPage and EarningsBarChart |
| `sessions/rate_drivers_page.dart` | `RateDriversPage` | — |
| `sessions/widgets/owner_session_card.dart` | `OwnerSessionCard` | RateDriversPage |
| `station_owner_home_page.dart` | `StationOwnerHomePage` | — |
| `status/my_station_status_page.dart` | `MyStationStatusPage` | — |
| `status/widgets/place_status_card.dart` | `PlaceStatusCard` | — |

**admin — طلبات المحطات** — `lib/features/admin/widgets/`

| الملف | الكلاس | من يستخدمه |
|---|---|---|
| `request_row.dart` | `RequestRow` | StationRequestsPage |
| `request_sheet.dart` | `RequestSheet` | StationRequestsPage |

**profile — الملف الشخصي** — `lib/features/profile/widgets/`

| الملف | الكلاس | من يستخدمه |
|---|---|---|
| `profile_details.dart` | `ProfileDetails` | ProfilePage |
| `profile_header.dart` | `ProfileHeader` | ProfilePage |

**wallet — المحفظة** — `lib/features/wallet/widgets/`

| الملف | الكلاس | من يستخدمه |
|---|---|---|
| `balance_header.dart` | `BalanceHeader` | WalletPage, for every role |
| `card_input_formatters.dart` | `CardNumberFormatter`, `ExpiryFormatter`, `MoneyFormatter` | TopUpForm. They are not widgets; they are handed to a text field |
| `card_preview.dart` | `CardPreview` | TopUpForm, above the card fields. It only draws; it holds no state |
| `history_row.dart` | `HistoryRow` | WalletPage, for every role. The same row shows a driver's top up, |
| `quick_amount_chip.dart` | `QuickAmountChip` | TopUpForm |
| `top_up_form.dart` | `TopUpForm` | WalletPage, for EV Drivers only (canTopUp: true) |

---
### 9.11 الصفحات اللي لها README خاص

الصفحات الكبيرة لها ملف شرح بالعربي جنب كودها — اقرأه قبل ما تعدّل فيها:

| المجلد | README |
|---|---|
| `features/station/` | قواعد الحجز، حساب أوقات البدء، رمز الـ Keypad |
| `features/charging/` | العدّاد، فصل الشاحن، امتلاء البطارية، المحطات بلا لمبة |
| `features/rating/` | التقييم بعد الشحن: متى يطلع الزر، الطرفين، وين تطلع التقييمات |
| `features/ev_driver/spending/` | معنى "صرفت"، الطلب الواحد، بداية الأسبوع |
| `features/profile/` | ليش ما فيها توكنات |
| `features/wallet/` | الصيغ الثلاث و`WalletStore` |
| `features/station_owner/` | الحالة واللوحة وشرط الخمس أماكن، و Rate drivers |

---

## 10. التنقل حسب الدور

```
MapPage (البداية)
├─ زر الحساب:
│   ├─ مو مسجل ─────────► LoginPage ─► (SignUpPage | ForgotPasswordPage)
│   ├─ Admin ───────────► AdminHomePage
│   ├─ Station Owner ───► StationOwnerHomePage
│   └─ EV Driver ───────► EvDriverHomePage
├─ زر + (Station Owner فقط) ─► AddChargerPage
└─ pin / صف ─► StationDetailsPage ─► BookingSummarySheet   (الحجز للـ EV Driver بس)
                   └─ مو مسجل ─► LoginPage(returnWhenSignedIn: true)
                   └─ Admin / Station Owner ─► DriversOnlyCard (بدون حجز)
                   └─ رصيد ناقص ─► WalletPage(returnAfterTopUp: true) ─► يرجع للملخص
                   └─ تأكيد ─► (BookingCodeSheet لو فيه رمز) ─► MyBookingsPage

My profile (كل الأدوار) ─► ProfilePage

EvDriverHomePage       : My profile, Search for station, My bookings, Check my balance
AdminHomePage          : Station requests, All stations, Platform wallet, My profile
StationOwnerHomePage   : My profile, Search for station, Add station, My station status,
                         Rate drivers, Earnings, Dashboard (لو dashboardUnlocked)

تسجيل الخروج (HomeMenuPage / ProfilePage): ApiClient.logout() ثم popUntil(isFirst)
```

### `AppNavigator` (`navigation/app_navigator.dart`) — وين نروح بعد كل أكشن

| الأكشن اللي خلص | الدالة | يفتح | والرجوع بعدها |
|---|---|---|---|
| تأكيد حجز | `afterBooking(context, booking)` | `MyBookingsPage(justBooked:)` | الرئيسية، أو الخريطة |
| إرسال طلب محطة | `afterAddingStation(context, name)` | `MyStationStatusPage(justAdded:)` | الرئيسية، أو الخريطة |
| تسجيل دخول أو إنشاء حساب | `afterSignIn(context, roles:, returnToPage:)` | رئيسية الدور، أو نفس المحطة لو كان في نص الحجز | الخريطة |
| زر الحساب في خريطة مفتوحة من الرئيسية | `backToHome(context)` | نفس الرئيسية المفتوحة | الخريطة |

القاعدة: زر الرجوع ما يرجّع أبداً لفورم انرسل. الدوال تستخدم `pushAndRemoveUntil`، فتنشال صفحات الأكشن اللي خلص.
الصفحة الرئيسية وصفحات الدخول لها أسماء (`homeRoute`، `authRoute`) عشان الدوال تعرفها. الاختبارات في `test/navigation_test.dart`.

---

## 11. وصفات جاهزة

### 11.1 صفحة جديدة تجيب بيانات من الـ API (النمط المستخدم في كل الصفحات)
```dart
import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/owner.dart';
import '../../theme/app_colors.dart';
import '../auth/widgets/status_banner.dart';

class MyNewPage extends StatefulWidget {
  const MyNewPage({super.key});

  @override
  State<MyNewPage> createState() => _MyNewPageState();
}

class _MyNewPageState extends State<MyNewPage> {
  OwnerStatus? _status;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final status = await ApiClient.instance.ownerStatus();
      if (!mounted) return;
      setState(() { _status = status; _loading = false; });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() { _error = e.message; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(title: const Text('My page')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_loading) const Center(child: CircularProgressIndicator()),
            if (_error != null) StatusBanner(message: _error!),
            for (final place in _status?.places ?? const <OwnerPlace>[])
              Text('${place.name} · ${place.hoursLabel}'),
          ],
        ),
      ),
    );
  }
}
```

### 11.2 إضافة زر في الصفحة الرئيسية لدور معيّن
في `station_owner_home_page.dart` (أو admin / ev_driver) داخل `items:`:
```dart
HomeMenuItem(
  icon: Icons.star_outline_rounded,
  title: 'My new page',
  subtitle: 'What it does',
  onTap: () => _open(const MyNewPage()),   // في EvDriver: Navigator.of(context).push(MaterialPageRoute(...))
),
```

### 11.3 فتح صفحة وتحديث البيانات بعد الرجوع
```dart
await Navigator.of(context).push(
  MaterialPageRoute<void>(builder: (_) => ChargingDetailsPage(bookingId: booking.id)),
);
if (mounted) _load();
```

### 11.4 دوال ترجع `String?` (بدون try)
```dart
final error = await ApiClient.instance.reviewCharger(id: charger.id, approve: true);
if (!mounted) return;
setState(() => error == null ? _done = 'Approved' : _error = error);
```

### 11.5 إضافة endpoint جديد في ApiClient
انسخ نفس النمط داخل كلاس `ApiClient`:
```dart
/// وش يسوي.
Future<MyModel> myThing({required int id}) async {
  final body = await _send('GET', '/api/my-thing', query: {'id': '$id'});
  if (!body.success) throw ApiException(body.fieldErrors ?? body.message);
  return MyModel.fromJson(body.data as Map<String, dynamic>);
}
```
وللـ POST: `_send('POST', '/api/...', body: {'key': value})`.

### 11.6 موديل جديد بنفس الأسلوب
```dart
class MyModel {
  const MyModel({required this.id, required this.name, required this.startsAtMinutes});

  final int id;
  final String name;
  final int startsAtMinutes;

  String get startsLabel => minutesToClock24(startsAtMinutes);   // import 'formats.dart';

  factory MyModel.fromJson(Map<String, dynamic> json) => MyModel(
        id: json['id'] as int? ?? 0,
        name: json['name'] as String? ?? '',
        startsAtMinutes: clockToMinutes(json['startsAt'] as String?),
      );
}
```

### 11.7 التحقق من الدور
```dart
final roles = ApiClient.instance.session?.user.roles ?? const <String>[];
if (roles.contains('Admin')) { ... }
```

### 11.8 عرض حالة مقابس مكان لصاحبه
```dart
for (final bay in place.bays)
  Row(children: [
    Text('${bay.label} · ${bay.speedAndPower}'),
    const Spacer(),
    if (bay.nowStatus != null)
      BayStatusDot(status: bay.nowStatus!, busyUntilMinutes: bay.busyUntilMinutes),
  ]),
```

### 11.9 صف شيبس اختيار (أي شي)
```dart
Wrap(spacing: 8, runSpacing: 8, children: [
  for (final m in day.durationChoices)
    PickChip(label: durationLabel(m), selected: m == _minutes,
             onTap: () => setState(() => _minutes = m)),
]);
```

### 11.10 حساب سعر وهل الرصيد يكفي
```dart
final quote = day.quote(bay, 60);
final missing = quote.shortfall(WalletStore.instance.balance);
Text(missing == null ? money(quote.total, day.currency) : 'Need ${money(missing, day.currency)} more');
```

---

## 12. ملاحظات

- **الكلاسات الخاصة (`_Something`)** ما تنستخدم برا ملفها. أبرزها اللي ممكن تحتاجها: `_Empty` و `_RoundButton` و `_LocationNote` (map_page)، `_Note` (station_details)، `_TimeTile`, `_KindCard`, `_SpeedChip` (add_charger)، `_RequestRow`, `_RequestSheet` (station_requests)، `_Total` (dashboard)، `_SummaryTop` (my_station_status)، `_NothingYet` (wallet_page). لو احتجت واحد، انقله لمجلد `widgets/` وشيل الشرطة.
- **نسيت كلمة السر**:
    - رمز من 6 أرقام يوصل على الإيميل، يشتغل 15 دقيقة، مرة وحدة، و5 محاولات خاطئة تلغيه. طلب رمز جديد يلغي القديم، وما ينرسل رمز ثاني قبل 60 ثانية.
    - إيميل Gmail وكلمة سر التطبيق (App Password) تنحط في **User Secrets** تبع الـ API، مو في `appsettings.json`. تفتحها من Visual Studio: كليك يمين على مشروع `VoltHubAPI` ثم **Manage User Secrets**. ولو فاضية، الرمز ينطبع في Console الـ API بدل الإيميل.
    - بعد ما تعدّل User Secrets **أعد تشغيل الـ API**، لأن الإعدادات تنقرأ مرة وحدة عند التشغيل.
    - عشان تجربها من التطبيق لازم حساب **بإيميل حقيقي**: كل الحسابات التجريبية `@volthub.local` وما يوصلها إيميل. سوّ حساب جديد بإيميلك.
    - انجربت كاملة بإيميل Gmail حقيقي في 2026-09-17 (وصول الإيميل، التحقق، تغيير كلمة السر، الدخول). و `test/forgot_password_flow_test.dart` يجرب الصفحة كاملة بـ API وهمي.
- **بطاقة الشحن وهمية** — فقط آخر 4 أرقام تنرسل للـ API.
- **التوكن ما ينعرض في التطبيق أبداً** (كانت `SessionPage` تعرضه وانحذفت). اللي يجرب الـ API من Swagger يسجل دخول من Swagger نفسه: `POST /api/auth/login` ثم Authorize.
- **`POST /api/device/leds`** (التشغيل اليدوي من Swagger) باقي في الـ API عن قصد، لكن التطبيق ما يستخدمه. اللمبات تشتغل برمز الحجز بس.
- **الحجز للـ EV Driver بس**: الـ Admin والـ Station Owner ما يحجزون أصلاً، لأن الحجز هو اللي يشغّل اللمبة. التطبيق يخفي عنهم قسم الحجز (`DriversOnlyCard`)، والـ API يرفض حجزهم بـ 403 "Only EV Driver accounts can book a bay." حتى لو من Swagger.
- **رمز الـ Keypad (محطة Arduino Demo)**:
    - اللمبات صارت جدول `Leds` في قاعدة البيانات بدل الـ enum، وكل لمبة اسمها نفس اسم منصتها: `Bay 1`، `Bay 2`، `Bay 3`.
    - الحجز على منصة لها لمبة ياخذ رمز عشوائي من 6 أرقام (`Booking.accessCode`). باقي المحطات بدون رمز.
    - الـ API يرسل للبورد كل 5 ثواني رمز الحجز الشغّال الآن على كل لمبة. فالرمز يشتغل **وقت الحجز بس**، على **لمبة الحجز بس**، ولما يخلص الحجز اللمبة تطفي لحالها.
    - التطبيق ما يتكلم مع البورد أبداً. هو بس يعرض الرمز في `BookingCodeSheet` و `BookingCard`، والسائق يكتبه على الـ Keypad ثم `#`.
    - التفاصيل وشكل الطلبات في `features/station/README.md` (القسم الأخير).
- **زر الاتجاهات** (2026-12-23): `DirectionsButton` في صفحة المحطة يفتح Google Maps للمحطة أو البيت. الاختبارات في `test/directions_button_test.dart`.
    - السطر `kotlin.incremental=false` في `android/gradle.properties` لا تشيله: المشروع على `D:` والحزم على `C:`، وبدونه يفشل بناء Android مع `url_launcher`.
- **الحجز على شبكة 15 دقيقة** من 15 دقيقة إلى 4 ساعات، والساعات تكون على الربع.
- **الفلوس**: رسوم الحجز تروح لمحفظة الأدمن وقت الحجز، وتكلفة الشحن تروح لصاحب المحطة عند انتهاء الحجز أو الإلغاء.
- **مراجعة الأدمن** نعم/لا فقط — بدون سبب رفض.
- **التقييم بعد الشحن** (2026-12-21): السائق يقيّم المحطة وصاحب المحطة يقيّم السائق، نجوم ١–٥ ونص اختياري، مرة وحدة لكل طرف لكل جلسة.
    - ما ينقيّم إلا حجز **خلص** و**فعلاً شحن** (`usedMinutes > 0`). القاعدة في الـ API (`Booking.CanBeRated`)، والتطبيق يعرض الزر بس لما `canRate = true`.
    - في المحطات اللي بدون لمبة ما في شي يحس بالكيبل، فالحجز اللي خلص وقته ينحسب "شحن" (نفس قاعدة الفلوس)، فينقيّم.
    - ما يحتاج صلاحية جديدة: السائق يستخدم `Bookings.View` وصاحب المحطة `Chargers.View`، عشان التوكنات اللي عند الناس الحين تشتغل بدون ما يسجلون دخول من جديد.
    - البيانات التجريبية (`Seed:DemoData`) تعطي تقريباً ثلثين الجلسات القديمة تقييم، وتخلي جلسات اليوم ومحطة Arduino Demo بدون تقييم عشان تجرّبها بنفسك.
- `ChargingSpeed` يتحوّل من نص يدوياً في 4 أماكن (`ChargingBay`, `BayAvailability`, `OwnerBay`, `Booking`) — لو تبي تنظفها سوّ دالة `speedFrom` زي `Charger.statusFrom`.
- قبل ما تكتب دالة تنسيق جديدة، دوّر في القسم [7](#7-دوال-التنسيق-الجاهزة). لو بتستخدمها أكثر من شاشة حطها في `core/formats.dart`.
