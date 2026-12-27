# VoltHub API — شرح الطبقات الأربع ملف ملف

> هذا الملف يشرح لك الـ API طبقة طبقة: وش وظيفة كل طبقة، وش يجي فيها ووش ما يجي، وكل ملف فيها وش يسوي، وإذا بغيت شي كيف تلقاه بسرعة.
>
> المشروع: `API VoltHub/API Code/VoltHubAPI` — ٤ مشاريع (طبقات)، 216 ملف كود + 39 ملف migrations. آخر تحديث: 2026-12-22 (`/api/health` عشان الجوال يلقى اللابتوب، وقبلها التقييم بعد الشحن).
>
> ملف الـ PDF يطلع من هذا الملف: عدّل هنا ثم شغّل `python tool/build_api_pdf.py`.

---

## الفهرس

**الجزء الأول — الفكرة**

- **1** · [وش هو الـ API أصلاً](#1-وش-هو-الـ-api-أصلاً)
- **2** · [فكرة VoltHub في صفحة واحدة](#2-فكرة-volthub)
- **3** · [الطبقات الأربع — الصورة الكبيرة](#3-الطبقات-الأربع)
- **4** · [سر السرعة: سلسلة الأسماء](#4-سلسلة-الأسماء)

**الجزء الثاني — الطبقات ملف ملف**

- **5** · [طبقة Domain — القواعد](#5-طبقة-domain)
- **6** · [طبقة Application — الخطوات](#6-طبقة-application)
- **7** · [طبقة Infrastructure — التنفيذ الفعلي](#7-طبقة-infrastructure)
- **8** · [طبقة VoltHubAPI — الباب](#8-طبقة-volthubapi)

**الجزء الثالث — كيف تمشي فيه**

- **9** · [رحلة طلب واحد عبر الطبقات الأربع](#9-رحلة-طلب-واحد)
- **10** · [كيف تلقى أي شي بسرعة](#10-كيف-تلقى-أي-شي-بسرعة)

**الجزء الرابع — مواضيع بالتفصيل**

- **11** · [المصادقة والصلاحيات](#11-المصادقة-والصلاحيات)
- **12** · [قاعدة البيانات](#12-قاعدة-البيانات)
- **13** · [كل الـ Endpoints](#13-كل-الـ-endpoints)
- **14** · [التدفقات الكاملة](#14-التدفقات-الكاملة)
- **15** · [العمال الثلاثة في الخلفية](#15-العمال-الثلاثة)
- **16** · [تشغيل المشروع](#16-تشغيل-المشروع)
- **17** · [أسئلة متوقعة وإجاباتها](#17-أسئلة-متوقعة)

> **إذا وقتك قليل:** اقرأ القسم 3 و 4 أول شي. بعدها أي طبقة تبغاها (5 إلى 8)، وخل القسم 10 مفتوح جنبك وأنت تدوّر في الكود.

---

## 1. وش هو الـ API أصلاً

تخيل مطعم:

| في المطعم | في مشروعك |
|---|---|
| الزبون | تطبيق Flutter |
| النادل | الـ **Controller** |
| الطباخ | الـ **Service** |
| المخزن | قاعدة البيانات **SQL Server** |
| قائمة الطعام | الـ **Endpoints** (الروابط اللي يقدر التطبيق يطلبها) |

الزبون ما يدخل المطبخ. يقول للنادل "أبغى حجز"، والنادل ياخذ الطلب ويعطيه للطباخ، والطباخ يجهّزه ويرجّعه.

**الـ API هو كل اللي ورا الكواليس.** تطبيق Flutter ما يعرف ولا شي عن قاعدة البيانات: هو بس يرسل طلب HTTP ويستلم JSON.

```
تطبيق Flutter  ──HTTP──►  VoltHub API  ──SQL──►  قاعدة البيانات
                              │
                              └──HTTP──►  بورد ESP32
```

**ليش ما يكلم التطبيق قاعدة البيانات مباشرة؟**

1. **الأمان** — لو التطبيق يعرف كلمة سر قاعدة البيانات، أي شخص يفك التطبيق يقدر يمسح كل شي.
2. **القواعد في مكان واحد** — "ما تقدر تحجز منفذ محجوز" لازم تكون قاعدة واحدة، مو مكررة في كل تطبيق.
3. **التغيير** — لو غيّرت SQL Server لشي ثاني، التطبيق ما يحس.

---

## 2. فكرة VoltHub

منصة حجز شواحن سيارات كهربائية، فيها **ثلاثة أدوار**:

| الدور | وش يسوي |
|---|---|
| **EV Driver** | يدوّر محطة، يحجز منفذ (bay)، يشحن سيارته، يشوف مصروفاته |
| **Station Owner** | يسجّل محطته أو بيته، يشوف حالتها، يستلم أرباحه |
| **Admin** | يوافق على المحطات الجديدة، يدير المستخدمين، يستلم رسوم الحجز |

فيه **بورد ESP32 حقيقي** مربوط بالنظام. ثلاث لمبات عليه تمثّل ثلاث منافذ شحن في محطة "Arduino Demo":

```
💡 Bay 1 = منفذ Bay 1
💡 Bay 2 = منفذ Bay 2
💡 Bay 3 = منفذ Bay 3
```

الدورة باختصار:

```
السائق يحجز من التطبيق
      ▼
الـ API يولّد رمز 6 أرقام ويحفظه مع الحجز
      ▼
الـ API يرسل الرموز للبورد كل 5 ثواني
      ▼
السائق يكتب الرمز على Keypad البورد
      ▼
اللمبة تشتغل  →  الحساس يقرأ إن فيه كهرباء  →  الـ API يحسب ثواني الشحن
      ▼
انتهى الوقت أو امتلت البطارية  →  اللمبة تطفي والفلوس تتوزع
```

> **القاعدة الذهبية:** السائق يدفع على الثواني اللي كانت الكهرباء فيها فعلاً داخل السيارة، مو على دقائق الحجز. فصل الشاحن يوقف العدّاد.

---

## 3. الطبقات الأربع

افتح `VoltHubAPI.sln` في Visual Studio بتلقى **أربعة مشاريع**. كل مشروع = طبقة. كل طبقة لها **وظيفة واحدة**، وكل ملف في المشروع ينتمي لطبقة وحدة بس.

### 3.1 كل طبقة بتشبيه المطعم

| الطبقة (المشروع) | في المطعم | وظيفتها بجملة |
|---|---|---|
| `VoltHub.Domain` | **دفتر قوانين المطعم** — كم سعر الطبق، وش ممنوع | القواعد والبيانات الأساسية. ما تعرف شي عن قاعدة بيانات ولا إنترنت |
| `VoltHub.Application` | **رئيس الطباخين** — ينفّذ الطلب خطوة خطوة | خطوات كل عملية (حجز، دخول، شحن…). يقول "أبغى أحفظ" بدون ما يعرف كيف |
| `VoltHub.Infrastructure` | **عامل المخزن والموردين** — يجيب الأغراض فعلاً | التنفيذ الفعلي: SQL Server، التوكن، الإيميل، البورد |
| `VoltHubAPI` | **النادل والباب** — ياخذ الطلب ويرجّع الطبق | يستقبل طلبات HTTP، يتأكد مين أنت، ويرجّع JSON |

### 3.2 كل طبقة تجاوب على سؤال واحد

هذا أهم جدول في الملف. لما تبغى تعرف شي، اسأل نفسك **وش نوع سؤالي؟** وروح للطبقة:

| سؤالك من نوع… | روح لـ | مثال |
|---|---|---|
| **"وش القاعدة؟ وش الأرقام؟"** | `Domain` | كم رسوم الحجز؟ متى يقدر السائق يلغي؟ كيف ينحسب السعر؟ |
| **"وش الخطوات؟"** | `Application` | وش يصير بالترتيب لما السائق يحجز؟ وش يرجع للتطبيق؟ |
| **"كيف ينحفظ / ينرسل فعلياً؟"** | `Infrastructure` | كيف يجيب الحجوزات من SQL؟ كيف يرسل الإيميل؟ كيف يكلم البورد؟ |
| **"أي رابط؟ أي صلاحية؟ أي رقم رد؟"** | `VoltHubAPI` | وش رابط الحجز؟ يحتاج صلاحية؟ ليش رجع 403؟ |

### 3.3 وش يجي في كل طبقة ووش ما يجي

| الطبقة | ✅ يجي فيها | ❌ ممنوع فيها |
|---|---|---|
| `Domain` | الكيانات (Entities)، الـ enums، الثوابت (الأرقام)، قواعد الكيان | أي `using` لـ EF Core أو ASP.NET أو HTTP |
| `Application` | الخدمات (Services)، الـ DTOs، **الواجهات** (Interfaces) للأشياء الخارجية، الأخطاء | أي كود SQL أو EF، أي `HttpContext` |
| `Infrastructure` | `DbContext`، المستودعات (Repositories)، إعدادات الجداول، الـ migrations، JWT، الإيميل، البورد | قواعد العمل (مثل حساب السعر) |
| `VoltHubAPI` | الـ Controllers، `Program.cs`، الصلاحيات، الـ Middleware، العمال في الخلفية، Swagger | حسابات أو قواعد — المتحكم ينادي الخدمة بس |

### 3.4 قاعدة الاتجاه — مين يعرف مين

```
VoltHubAPI  ──────►  Application  ──────►  Domain
     │                     ▲
     └──►  Infrastructure ─┘
```

السهم معناه "يعرف" (يقدر يستخدم ملفاته):

| المشروع | يعرف | ما يعرف |
|---|---|---|
| `Domain` | **ولا أحد** — صفر مكتبات خارجية | كل الباقين |
| `Application` | `Domain` | `Infrastructure`، `VoltHubAPI` |
| `Infrastructure` | `Application` (ومن خلاله `Domain`) | `VoltHubAPI` |
| `VoltHubAPI` | الكل | — |

**ليش؟** عشان القواعد المهمة (الفلوس، الحجز) تكون معزولة في الداخل. لو غيّرت قاعدة البيانات أو طريقة إرسال الإيميل، تغيّر `Infrastructure` بس، والقواعد ما تنلمس.

### 3.5 الحيلة اللي تخلي القاعدة تشتغل: الواجهة هنا والتنفيذ هناك

`Application` يبغى يحفظ في قاعدة البيانات، بس **ما يقدر** يعرف EF Core. الحل: **واجهة (Interface)**.

```
Application يكتب العقد (وش أبغى):         Infrastructure ينفّذ العقد (كيف):
IBookingRepository                   ◄──   BookingRepository
IEmailSender                         ◄──   SmtpEmailSender
IDeviceClient                        ◄──   Esp32DeviceClient
ITokenService                        ◄──   JwtTokenService
IPasswordHasher                      ◄──   Pbkdf2PasswordHasher
IDateTimeProvider                    ◄──   DateTimeProvider
IUnitOfWork                          ◄──   UnitOfWork
ICurrentUserService                  ◄──   CurrentUserService  (هذا في VoltHubAPI)
```

```csharp
// VoltHub.Application/Common/Interfaces/Persistence/IBookingRepository.cs
// العقد: "أبغى حجوزات هذا السائق"
Task<IReadOnlyList<Booking>> GetByUserAsync(int userId, CancellationToken ct = default);

// VoltHub.Infrastructure/Persistence/Repositories/BookingRepository.cs
// التنفيذ: "خذ، هذا استعلام EF"
public async Task<IReadOnlyList<Booking>> GetByUserAsync(int userId, CancellationToken ct = default) =>
    await _context.Bookings.Where(b => b.UserId == userId).ToListAsync(ct);
```

مين يربطهم ببعض؟ ملفين اسمهم `DependencyInjection.cs` (واحد في Application وواحد في Infrastructure) يقولون: "لما أحد يطلب `IBookingRepository`، أعطه `BookingRepository`".

> **مهم وأنت تقرأ الكود:** لو ضغطت **F12** على `IBookingRepository` بيوديك للواجهة (العقد). عشان تروح للتنفيذ الحقيقي اضغط **Ctrl+F12** (Go To Implementation).

### 3.6 كيف تعرف أي ملف في أي طبقة؟

من **أول كلمة في المسار** أو من سطر `namespace` أول الملف:

| المسار يبدأ بـ | الطبقة |
|---|---|
| `VoltHub.Domain/...` | Domain |
| `VoltHub.Application/...` | Application |
| `VoltHub.Infrastructure/...` | Infrastructure |
| `VoltHubAPI/...` | API |

### 3.7 الحجم

| المشروع | ملفات الكود | المجلدات الرئيسية |
|---|---|---|
| `VoltHub.Domain` | 36 | `Common` · `Constants` · `Entities` · `Enums` · `Exceptions` |
| `VoltHub.Application` | 115 | `Common` · `Features` |
| `VoltHub.Infrastructure` | 40 (+39 migrations) | `Devices` · `Identity` · `Persistence` · `Services` |
| `VoltHubAPI` | 25 | `Authorization` · `Controllers` · `Middleware` · `Services` · `Swagger` |

---

## 4. سلسلة الأسماء

هذا **سر السرعة** في المشروع كله. كل ميزة لها نفس سلسلة الأسماء عبر الطبقات الأربع. لو عرفت اسم الميزة، تعرف أسماء كل ملفاتها بدون ما تدوّر.

### 4.1 السلسلة لميزة الحجز

الطلب ينزل من فوق لتحت:

| الترتيب | الطبقة | الملف | وظيفته |
|---|---|---|---|
| 1 | VoltHubAPI | `Controllers/BookingsController.cs` | الرابط `/api/bookings` — ينادي الخدمة |
| 2 | Application | `Features/Bookings/IBookingService.cs` | وش تقدم الخدمة (العقد) |
| 3 | Application | `Features/Bookings/BookingService.cs` | الخطوات نفسها |
| 4 | Application | `Features/Bookings/Dtos/` | شكل البيانات الداخلة والطالعة |
| 5 | Application | `Features/Bookings/BookingMappings.cs` | يحوّل الكيان إلى DTO |
| 6 | Application | `Common/Interfaces/Persistence/IBookingRepository.cs` | وش البيانات اللي تبغاها الخدمة (العقد) |
| 7 | Infrastructure | `Persistence/Repositories/BookingRepository.cs` | استعلام SQL الفعلي |
| 8 | Infrastructure | `Persistence/Configurations/BookingConfiguration.cs` | شكل جدول `Bookings` |
| 9 | Domain | `Entities/Booking.cs` | الحجز نفسه وقواعده |

### 4.2 النمط العام

```
{X}Controller  →  I{X}Service / {X}Service  →  I{X}Repository / {X}Repository  →  {X} (الكيان)
```

### 4.3 الجدول الكامل — كل ميزة وملفاتها في كل طبقة

**الجزء العلوي — VoltHubAPI و Application:**

| الميزة | المتحكم (VoltHubAPI) | الخدمة (Application/Features) |
|---|---|---|
| الدخول والحساب | `AuthController` | `Auth/AuthService` · `Auth/PasswordResetService` |
| المستخدمين (أدمن) | `UsersController` | `Users/UserService` |
| الأدوار | `RolesController` | `Roles/RoleService` |
| الصلاحيات | `PermissionsController` | `Permissions/PermissionService` |
| المحطات والخريطة | `ChargersController` | `Chargers/ChargerService` |
| الحجز | `BookingsController` | `Bookings/BookingService` |
| جلسة الشحن | `BookingsController` (روابط `/charging`) | `Charging/ChargingService` · `Charging/ChargingMeterService` |
| البورد | `DeviceController` | `Device/DeviceService` · `Device/KeypadCodeService` |
| المحفظة | `WalletController` | `Wallets/WalletService` |
| شاشات المالك | `OwnerController` | `Owners/OwnerService` |
| شاشات السائق | `DriverController` | `Drivers/DriverService` |
| التقييم بعد الشحن | `RatingsController` | `Ratings/RatingService` |

**الجزء السفلي — Infrastructure و Domain:**

| الميزة | المستودع (Infrastructure) | الكيان (Domain/Entities) |
|---|---|---|
| الدخول والحساب | `UserRepository` · `RefreshTokenRepository` · `PasswordResetCodeRepository` | `User` · `RefreshToken` · `PasswordResetCode` |
| المستخدمين (أدمن) | `UserRepository` | `User` · `UserRole` |
| الأدوار | `RoleRepository` | `Role` · `RolePermission` |
| الصلاحيات | `PermissionRepository` | `Permission` |
| المحطات والخريطة | `ChargerRepository` | `Charger` · `ChargingStation` · `HomeCharger` · `ChargingBay` |
| الحجز | `BookingRepository` | `Booking` |
| جلسة الشحن | `BookingRepository` · `LedRepository` | `Booking` |
| البورد | `LedRepository` | `Led` |
| المحفظة | `WalletRepository` | `Wallet` · `Payment` |
| شاشات المالك | `ChargerRepository` · `BookingRepository` | `Charger` · `Booking` |
| شاشات السائق | `BookingRepository` · `WalletRepository` | `Booking` · `Payment` |
| التقييم بعد الشحن | `RatingRepository` · `BookingRepository` | `Rating` · `Booking` |

> **كيف تستخدم الجدول:** أبغى أفهم المحفظة؟ ← `WalletController` (الرابط) ← `WalletService` (الخطوات) ← `Wallet.cs` (القواعد). ثلاث ملفات وفهمت الميزة.

---

## 5. طبقة Domain

### 5.1 وظيفتها

**القواعد.** هنا تنكتب "وش هو الحجز؟ وش هي المحفظة؟ وش القواعد اللي ما تنكسر؟". هذي الطبقة **ما تعرف ولا شي** عن قاعدة البيانات ولا الإنترنت ولا Flutter — كلاسات C# عادية بس. لو حذفت كل المشاريع الثانية، هذا يبقى يشتغل.

**افتحها لما تسأل:** كم الرسوم؟ كم أقصى مدة للحجز؟ كيف ينحسب السعر؟ متى ينلغى الحجز؟ وش الصلاحيات الموجودة؟

### 5.2 شكلها

```
VoltHub.Domain/
├── Common/        الأساس اللي ترث منه كل الكيانات
├── Constants/     الأرقام والأسماء الثابتة (رسوم، مدد، صلاحيات، أدوار)
├── Entities/      الكيانات — كل كيان = جدول في قاعدة البيانات
├── Enums/         القوائم الثابتة (حالة الحجز، نوع الشاحن…)
└── Exceptions/    خطأ "انكسرت قاعدة"
```

### 5.3 `Common/` — الأساس

| الملف | وظيفته |
|---|---|
| `BaseEntity.cs` | يعطي كل جدول عمود `Id` رقم يزيد تلقائياً. كل الكيانات ترث منه |
| `AuditableEntity.cs` | يضيف `CreatedAt` ومتى انعدّل، و`IsDeleted` للحذف الناعم (الصف يبقى بس يختفي من الاستعلامات). الـ `DbContext` يعبيها لحاله وقت الحفظ |

### 5.4 `Constants/` — الأرقام في مكان واحد

| الملف | وظيفته |
|---|---|
| `BookingPolicy.cs` | قواعد الحجز: العملة `JOD`، رسوم الحجز `0.50`، كل شي على ربع ساعة، أقل مدة 15 دقيقة وأكثر مدة 4 ساعات، الحجز لين 7 أيام قدام |
| `ChargingPolicy.cs` | أرقام شاشة الشحن: البطارية تمتلي بعد 5 دقائق شحن، والعدّاد يسأل البورد كل ثانيتين |
| `StationOwnerPolicy.cs` | لوحة أرباح المالك (Dashboard) تظهر لما يكون عنده 5 أماكن معتمدة أو أكثر |
| `RatingPolicy.cs` | التقييم: النجوم من 1 إلى 5، التعليق 500 حرف بالأكثر، آخر 20 تقييم تطلع في الصفحة، وآخر 50 جلسة في صفحة Rate drivers |
| `PaymentMethods.cs` | أنواع حركات الفلوس: `Wallet` (دفع حجز)، `Card` (شحن رصيد)، `Welcome` (رصيد ترحيبي)، `Refund` (استرجاع)، `Commission` (رسوم الأدمن)، `Payout` (أرباح المالك)، `Withdrawal` (تحويل أرباح المالك لبنكه) |
| `PayoutPolicy.cs` | متى تطلع أرباح المالك من VoltHub لحسابه البنكي: **كل سبت الساعة 2 الفجر** (`Day` و `Hour`). وفيه `TransferOfWeek` و `TransfersBetween` يحسبون مواعيد التحويل |
| `Permissions.cs` | **كل الصلاحيات** بصيغة `Group.Action` مثل `Bookings.Create`. تضيف سطر هنا ← تطلع صلاحية جديدة في قاعدة البيانات لحالها |
| `RoleNames.cs` | أسماء الأدوار الثلاثة: `Admin`، `Station Owner`، `EV Driver`. وفيه `SelfServiceable` = الأدوار اللي يقدر الشخص يسجّل فيها بنفسه (مو Admin) |

> **غيّر رقم هنا يتغير في كل مكان** — حتى في التطبيق، لأن الـ API يرسل هذي الأرقام للتطبيق في الرد.

### 5.5 `Entities/` — الكيانات

كل كيان = جدول في قاعدة البيانات. بعضها فيه **منطق** (دوال) مو بس حقول.

| الملف | يمثّل | فيه منطق؟ |
|---|---|---|
| `User.cs` | الحساب: الاسم، الإيميل، كلمة السر (مشفّرة)، هل هو مفعّل | لا |
| `Role.cs` | دور (Admin / Station Owner / EV Driver). الأدوار الأساسية ما تنحذف ولا يتغيّر اسمها | لا |
| `Permission.cs` | صلاحية وحدة مثل `Users.Create` | لا |
| `UserRole.cs` | جدول ربط: أي مستخدم عنده أي دور | لا |
| `RolePermission.cs` | جدول ربط: أي دور عنده أي صلاحية | لا |
| `RefreshToken.cs` | توكن طويل العمر يجدّد فيه التطبيق الدخول بدون ما يطلب كلمة السر كل ساعة | لا |
| `PasswordResetCode.cs` | رمز "نسيت كلمة السر" (6 أرقام، 15 دقيقة، مرة وحدة، محاولات محدودة) | قليل |
| `Charger.cs` | **مكان شحن** (أب مجرّد). فيه الموقع، المالك، ساعات العمل، حالة الموافقة | نعم: `IsOpenBetween()` هل المكان مفتوح بهالوقت |
| `ChargingStation.cs` | محطة عامة (ترث من `Charger`) — فيها أكثر من منفذ | لا |
| `HomeCharger.cs` | شاحن بيت (يرث من `Charger`) — منفذ واحد بالضبط | لا |
| `ChargingBay.cs` | **منفذ** واحد: قدرته بالكيلوواط وسعره | نعم: `Quote()` يحسب السعر |
| `Led.cs` | لمبة على البورد اسمها نفس اسم منفذها (Bay 1/Bay 2/Bay 3) ومربوطة فيه | لا |
| `Booking.cs` | **الحجز — أهم وأكبر ملف** (274 سطر) | نعم، كثير (شوف تحت). ومنها قاعدة التقييم: `CanBeRated` و `Rate()` |
| `BookingQueries.cs` | نفس قواعد الحجز بس بصيغة تفهمها قاعدة البيانات (شوف تحت) | نعم |
| `Wallet.cs` | المحفظة بالدينار — كل مستخدم له وحدة | نعم: `Open` · `TopUp` · `Pay` · `Refund` · `Receive` · `Withdraw` |
| `Payment.cs` | حركة فلوس وحدة في المحفظة (داخل أو طالع) | لا |
| `Rating.cs` | **تقييم واحد بعد جلسة شحن**: الحجز، مين قيّم (`AuthorId`)، عن مين (`Target`)، النجوم، والتعليق | لا — القاعدة في `Booking.Rate()` |

### 5.6 `Enums/` — القوائم الثابتة

| الملف | القيم | يُستخدم في |
|---|---|---|
| `BookingStatus.cs` | `Confirmed` · `Cancelled` · `Completed` | حالة الحجز |
| `ApprovalStatus.cs` | `Pending` · `Approved` · `Rejected` | موافقة الأدمن على المحطة |
| `ChargerType.cs` | `Station` · `Home` | نوع المكان (شكل الدبوس على الخريطة) |
| `ChargingSpeed.cs` | `Slow` · `Fast` | سرعة المنفذ (لكل وحدة سعر) |
| `BayNowStatus.cs` | `Available` · `InUse` · `Closed` · `Offline` | وش يسوي المنفذ الحين (تنحسب، ما تنحفظ) |
| `ChargerStatus.cs` | `Available` · `InUse` · `Offline` | حالة الشاحن |
| `PaymentStatus.cs` | `Pending` · `Completed` · `Failed` · `Refunded` | حالة حركة الفلوس |
| `RatingTarget.cs` | `Station` · `Driver` | التقييم عن مين: السائق قيّم المحطة، أو المالك قيّم السائق |

### 5.7 `Exceptions/`

| الملف | وظيفته |
|---|---|
| `DomainException.cs` | يُرمى لما تنكسر قاعدة (مثلاً تلغي حجز خلص). يتحوّل تلقائياً لرد **400** |

### 5.8 أهم شي تفهمه في هذي الطبقة

#### `Booking.cs` — المنطق داخل الكيان

```csharp
// القواعد كـ خصائص
public bool HoldsTheBay => Status is BookingStatus.Confirmed;     // هل الحجز ماسك المنفذ؟
public bool CanCancel(DateTime now) => HoldsTheBay && now < EndAt;
public bool AcceptsCodeAt(DateTime now);                          // هل الرمز شغّال الحين؟

// العدّاد
public void ChargingStarted(DateTime now);                        // الكهرباء بدأت
public void ChargingStopped(DateTime now, bool cablePulled);      // الكهرباء وقفت
public int  ChargedSecondsAt(DateTime now);                       // كم ثانية شحن لين الحين
public bool BatteryIsFullAt(DateTime now);                        // امتلت؟

// الإنهاء — كل وحدة ترجّع المبلغ اللي يرجع للسائق
public decimal Cancel(DateTime now);                              // إلغاء
public decimal EndEarly(DateTime now, bool batteryFull);          // إنهاء مبكر
public decimal Complete(DateTime now);                            // خلص وقته

// التقييم — بعد ما تخلص الجلسة وبس
public bool    CanBeRated => IsSettled && UsedMinutes > 0;        // خلصت + فعلاً شحن
public Rating? RatingOf(RatingTarget target);                     // التقييم اللي انعطى لهالطرف
public Rating  Rate(RatingTarget target, int authorId, int stars, string? comment);
```

`Rate()` يرمي `DomainException` (يعني 400) لو الجلسة ما خلصت، أو ما شحن فيها شي، أو انقيّمت قبل، أو النجوم برا 1–5.
فحتى لو أحد أرسل الطلب من Swagger، **ما يقدر يقيّم وهو ما شحن**.

> **ليش المنطق داخل الكيان؟** عشان ما يقدر أحد يغيّر الحجز لحالة غلط. لو كان المنطق في الخدمة، ممكن خدمة ثانية تنساه.

#### معادلة السعر — `ChargingBay.Quote(minutes)`

```
hours  = minutes / 60
energy = PowerKw × hours             الطاقة (kWh)
cost   = energy × PricePerKWh        التكلفة
total  = cost + BookingPolicy.Fee    + رسوم الحجز
```

مثال: منفذ 11 kW بسعر 0.85 لمدة ساعة ← `11 × 0.85 = 9.35` + `0.50` = **9.85 JOD**

#### `BookingQueries.cs` — نفس القاعدة لقاعدة البيانات

`HoldsTheBay` خاصية C#، وقاعدة البيانات ما تفهمها. فـ `BookingQueries` يكتب نفس القاعدة بصيغة (Expression) يقدر EF يحوّلها لـ SQL:

```csharp
.Where(BookingQueries.RunningAt(now))   // الحجوزات الشغّالة الحين — قاعدة وحدة في مكانين
```

---

## 6. طبقة Application

### 6.1 وظيفتها

**الخطوات.** كل عملية في النظام (تسجيل، حجز، شحن رصيد…) مكتوبة هنا خطوة خطوة. هذي الطبقة تستخدم قواعد `Domain`، وتطلب البيانات عن طريق **واجهات**، بدون ما تعرف وين البيانات محفوظة فعلاً.

**افتحها لما تسأل:** وش يصير بالترتيب لما السائق يحجز؟ وش الفحوصات قبل الحفظ؟ وش شكل الـ JSON اللي يرجع للتطبيق؟ ليش رجع هذا الخطأ؟

### 6.2 شكلها

```
VoltHub.Application/
├── DependencyInjection.cs   يسجّل كل خدمات هذي الطبقة
├── Common/                  أشياء مشتركة بين كل الميزات
│   ├── Interfaces/          العقود للأشياء الخارجية (ساعة، إيميل، بورد، توكن…)
│   │   └── Persistence/     العقود لقاعدة البيانات (المستودعات)
│   ├── Exceptions/          الأخطاء اللي تتحوّل لأرقام HTTP
│   ├── Models/              أشكال مشتركة (ApiResponse، الصفحات)
│   └── Security/            أسماء الـ claims في التوكن
└── Features/                ميزة = مجلد (12 ميزة)
```

### 6.3 شكل كل ميزة — نفس النمط دائماً

```
Features/Bookings/
├── IBookingService.cs      الواجهة — وش تقدم الخدمة (اقرأها أول، قصيرة)
├── BookingService.cs       التنفيذ — الخطوات نفسها
├── BookingMappings.cs      يحوّل الكيان إلى DTO
└── Dtos/                   أشكال البيانات
    ├── CreateBookingRequest.cs   اللي يرسله التطبيق (Request = داخل)
    └── BookingDto.cs             اللي يرجع للتطبيق (Dto = طالع)
```

> **نصيحة:** دائماً اقرأ `I…Service.cs` أول. هي قائمة قصيرة بكل اللي تقدر الميزة تسويه، وكل دالة عليها تعليق. بعدها روح للتنفيذ.

**ليش DTO ومو الكيان مباشرة؟**

| السبب | مثال |
|---|---|
| **الأمان** | `User` فيه `PasswordHash` — ما يصير يطلع للتطبيق |
| **الشكل** | التطبيق يبغى `bayLabel` نص، مو كائن `Bay` كامل |
| **الاستقرار** | تغيّر الكيان بدون ما تكسر التطبيق |

### 6.4 الملفات المشتركة

#### الجذر

| الملف | وظيفته |
|---|---|
| `DependencyInjection.cs` | فيه `AddApplication()` — يسجّل كل الخدمات (`IBookingService` ← `BookingService` …). `Program.cs` ينادي هذي الدالة بس |

#### `Common/Interfaces/` — العقود للعالم الخارجي

| الملف | العقد | مين ينفّذه |
|---|---|---|
| `ICurrentUserService.cs` | مين المستخدم اللي يطلب الحين (رقمه، أدواره) | `VoltHubAPI/Services/CurrentUserService` |
| `CurrentUserExtensions.cs` | `RequireUserId()` — يجيب رقم المستخدم أو يرمي 401. سطر واحد بدل ما يتكرر في كل خدمة | — |
| `IDateTimeProvider.cs` | الساعة: `UtcNow` و `LocalNow` (ساعة المحطة) | `Infrastructure/Services/DateTimeProvider` |
| `IDeviceClient.cs` | البورد: تشغيل/إطفاء لمبة، حالتها، الإشعارات، إرسال الرموز | `Infrastructure/Devices/Esp32DeviceClient` |
| `IEmailSender.cs` | إرسال إيميل واحد | `Infrastructure/Services/SmtpEmailSender` |
| `IPasswordHasher.cs` | `Hash()` تشفير كلمة السر، `Verify()` التحقق منها | `Infrastructure/Identity/Pbkdf2PasswordHasher` |
| `ITokenService.cs` | بناء الـ JWT مع الأدوار والصلاحيات | `Infrastructure/Identity/JwtTokenService` |

#### `Common/Interfaces/Persistence/` — العقود لقاعدة البيانات

كل ملف هنا له توأم في `Infrastructure/Persistence/Repositories/` بنفس الاسم بدون `I`.

| الملف | وش يقدر يجيب / يحفظ |
|---|---|
| `IUnitOfWork.cs` | **الباب الوحيد لقاعدة البيانات**: فيه كل المستودعات + `SaveChangesAsync()` واحد يحفظ كل شي مرة وحدة |
| `IUserRepository.cs` | المستخدمين: البحث للدخول (اسم أو إيميل)، القائمة مع الفلاتر، فحص التكرار |
| `IRoleRepository.cs` | الأدوار وصلاحيات كل دور |
| `IPermissionRepository.cs` | يحوّل أسماء الصلاحيات لصفوف من الجدول |
| `IRefreshTokenRepository.cs` | توكنات التجديد مع صاحبها |
| `IPasswordResetCodeRepository.cs` | آخر رمز "نسيت كلمة السر" للمستخدم |
| `IChargerRepository.cs` | المحطات: الخريطة مع الفلاتر، محطات مالك معيّن، اللي تنتظر الموافقة، منفذ برقمه |
| `IBookingRepository.cs` | الحجوزات: التداخل، حجوزاتي، الشغّالة على منافذ معيّنة، اللي خلص وقتها، الرموز الشغّالة… |
| `IWalletRepository.cs` | محفظة المستخدم مع حركاتها |
| `ILedRepository.cs` | اللمبات مع منفذ ومحطة كل وحدة |
| `IRatingRepository.cs` | آخر تقييمات محطة، آخر تقييمات سائق، ومتوسط النجوم وعددها لمجموعة محطات أو سائقين مرة وحدة |

#### `Common/Exceptions/` — الأخطاء

الخدمة **ما تعرف شي عن HTTP**. ترمي الخطأ المناسب، و`ExceptionHandlingMiddleware` (في VoltHubAPI) يحوّله لرقم:

| الملف | رقم HTTP | متى |
|---|---|---|
| `AppValidationException.cs` | **400** | بيانات غلط — مع رسالة لكل حقل |
| `UnauthorizedException.cs` | **401** | كلمة سر غلط، توكن منتهي |
| `ForbiddenException.cs` | **403** | مسجّل دخول بس دورك ما يسمح (مثلاً مالك يحاول يحجز) |
| `NotFoundException.cs` | **404** | الشي مو موجود |
| `ConflictException.cs` | **409** | تعارض: اسم مستخدم مأخوذ، منفذ محجوز |

```csharp
throw new ConflictException("Bay 1 is already booked for part of that time.");
// يصير تلقائياً:  HTTP 409  { "success": false, "message": "Bay 1 is already booked..." }
```

#### `Common/Models/` · `Common/Security/` · `Common/GeoDistance.cs`

| الملف | وظيفته |
|---|---|
| `Models/ApiResponse.cs` | **الغلاف الموحّد** لكل رد: `success` · `message` · `data` · `errors` |
| `Models/PagedRequest.cs` | أساس كل فلتر قائمة: رقم الصفحة، حجمها (له حد أعلى)، بحث، ترتيب |
| `Models/PagedResult.cs` | صفحة وحدة من النتائج + العدد الكلي |
| `Security/AccessToken.cs` | التوكن + وقت انتهائه |
| `Security/VoltHubClaims.cs` | أسماء الـ claims داخل التوكن (مثل `permission`) — نفس الاسم للي يكتب واللي يقرأ |
| `GeoDistance.cs` | المسافة بالكيلومتر بين نقطتين على الأرض — لترتيب المحطات من الأقرب |

### 6.5 `Features/` — الميزات واحدة واحدة

#### `Auth/` — الحساب والدخول

| الملف | وظيفته |
|---|---|
| `IAuthService.cs` | العقد: تسجيل، دخول، تجديد التوكن، خروج، "أنا مين"، تغيير كلمة السر |
| `AuthService.cs` | التنفيذ — **المكان الوحيد** اللي يحوّل كلمة السر لتوكن. التسجيل يرفض دور Admin، ويفتح محفظة برصيد ترحيبي للسائق |
| `IPasswordResetService.cs` | العقد: "نسيت كلمة السر" بثلاث خطوات (كلها بدون دخول) |
| `PasswordResetService.cs` | التنفيذ: يرسل رمز 6 أرقام بالإيميل ← يتحقق منه ← يغيّر كلمة السر |
| `Dtos/RegisterRequest.cs` | بيانات التسجيل (الاسم، اليوزر، الإيميل، كلمة السر، الدور) |
| `Dtos/LoginRequest.cs` | اليوزر أو الإيميل + كلمة السر |
| `Dtos/AuthResponse.cs` | اللي يحفظه التطبيق بعد الدخول: التوكن، توكن التجديد، وقت الانتهاء |
| `Dtos/RefreshTokenRequest.cs` | توكن التجديد عشان ياخذ توكن جديد |
| `Dtos/CurrentUserDto.cs` | المستخدم الحالي + كل صلاحياته (التطبيق يخفي/يظهر الأزرار منها) |
| `Dtos/ChangePasswordRequest.cs` | كلمة السر القديمة والجديدة |
| `Dtos/ForgotPasswordRequest.cs` | خطوة 1: الإيميل |
| `Dtos/VerifyResetCodeRequest.cs` | خطوة 2: الإيميل + الرمز |
| `Dtos/ForgotPasswordResetRequest.cs` | خطوة 3: الرمز + كلمة السر الجديدة |

#### `Users/` — إدارة المستخدمين (أدمن)

| الملف | وظيفته |
|---|---|
| `IUserService.cs` | العقد: القائمة، واحد برقمه، إنشاء، تعديل، حذف، تغيير الأدوار، تغيير كلمة السر |
| `UserService.cs` | التنفيذ + قواعد الحماية (مثل: ما تقدر تحذف نفسك) |
| `UserMappings.cs` | `User` ← `UserDto` (مكتوب باليد، بدون AutoMapper) |
| `Dtos/UserDto.cs` | المستخدم كما يظهر في شاشة الأدمن (بدون كلمة السر) |
| `Dtos/UserFilter.cs` | فلتر القائمة: بحث بالاسم/الإيميل، ترتيب |
| `Dtos/CreateUserRequest.cs` · `UpdateUserRequest.cs` | بيانات الإنشاء والتعديل |
| `Dtos/AssignRolesRequest.cs` | قائمة الأدوار الجديدة (تستبدل القديمة) |
| `Dtos/ResetPasswordRequest.cs` | الأدمن يحط كلمة سر جديدة لشخص |

#### `Roles/` و `Permissions/` — الأدوار والصلاحيات

| الملف | وظيفته |
|---|---|
| `Roles/IRoleService.cs` · `RoleService.cs` | عرض/إنشاء/تعديل/حذف الأدوار وتغيير صلاحياتها. الأدوار الأساسية ما تنحذف |
| `Roles/RoleMappings.cs` | `Role` ← `RoleDto` |
| `Roles/Dtos/RoleDto.cs` · `RoleFilter.cs` | شكل الدور، وفلتر القائمة |
| `Roles/Dtos/CreateRoleRequest.cs` · `UpdateRoleRequest.cs` · `AssignPermissionsRequest.cs` | بيانات الإنشاء والتعديل وتغيير الصلاحيات |
| `Permissions/IPermissionService.cs` · `PermissionService.cs` | قراءة فقط: قائمة الصلاحيات، ومجمّعة حسب المجموعة (لشاشة الصح والخطأ) |
| `Permissions/PermissionMappings.cs` | `Permission` ← `PermissionDto` |
| `Permissions/Dtos/PermissionDto.cs` | الصلاحية، والمجموعة |

#### `Chargers/` — المحطات والخريطة

| الملف | وظيفته |
|---|---|
| `IChargerService.cs` | العقد: الخريطة، تفاصيل محطة، محطاتي، المنتظرة، الموافقة، إضافة محطة |
| `ChargerService.cs` | التنفيذ: يرتّب من الأقرب، يتحقق من بيانات المحطة الجديدة، الأدمن يوافق أو يرفض |
| `ChargerMappings.cs` | `Charger` ← `ChargerDto` (مع منافذه) |
| `Dtos/ChargerDto.cs` | دبوس على الخريطة / سطر في القائمة |
| `Dtos/ChargerBayDto.cs` | منفذ واحد في صفحة التفاصيل |
| `Dtos/ChargerFilter.cs` | فلتر الخريطة: الاسم، النوع، موقعك (كله اختياري) |
| `Dtos/CreateChargerRequest.cs` | بيانات محطة جديدة + منافذها |
| `Dtos/ReviewChargerRequest.cs` | قرار الأدمن: موافق أو لا |

#### `Bookings/` — الحجز

| الملف | وظيفته |
|---|---|
| `IBookingService.cs` | العقد: الأوقات الفاضية، احجز، ألغِ، حجوزاتي، التسوية |
| `BookingService.cs` | **أهم خدمة** (393 سطر): الفحوصات، التداخل، السعر، الخصم من المحفظة، رسوم الأدمن، توليد الرمز، الحفظ |
| `BookingSchedule.cs` | يحسب الأوقات الفاضية لكل منفذ في يوم (بالدقائق من نص الليل، على ربع ساعة) |
| `BookingMappings.cs` | `Booking` ← `BookingDto` (الرمز يطلع بس وهو صالح، و `CanRate` / `MyRating` للتقييم) |
| `Dtos/CreateBookingRequest.cs` | المنفذ + البداية + النهاية (السعر ما ينرسل — الـ API يحسبه) |
| `Dtos/BookingDto.cs` | الحجز كما يشوفه السائق + المبالغ |
| `Dtos/AvailabilityDto.cs` | صفحة المحطة ليوم: ساعات العمل، حالة كل منفذ، الأوقات الفاضية والمحجوزة |

#### `Charging/` — جلسة الشحن المباشرة

| الملف | وظيفته |
|---|---|
| `IChargingService.cs` · `ChargingService.cs` | **جهة السائق**: قراءة العدّاد، "كمّل الشحن"، "أنهِ الجلسة". ما يكلم البورد أبداً — يقرأ المحفوظ |
| `IChargingMeterService.cs` · `ChargingMeterService.cs` | **العدّاد**: كل ثانيتين يسأل البورد وش يمشي في كل لمبة، ويكتبه على الحجز. يكشف فصل الكيبل وامتلاء البطارية |
| `ChargingBoardState.cs` | هل ردّ البورد آخر مرة؟ (نسخة وحدة للـ API كله) |
| `Dtos/ChargingSessionDto.cs` | اللي تقراه شاشة الشحن: الثواني، التكلفة لين الحين، هل فيه سؤال للسائق |
| `Dtos/MeterPassResult.cs` | وش تغيّر في دورة العدّاد (عشان اللوق يكتب التغيير بس) |

#### `Device/` — البورد

| الملف | وظيفته |
|---|---|
| `IDeviceService.cs` · `DeviceService.cs` | بين المتحكم والبورد: يتأكد اللمبة موجودة، ويحوّل "البورد مطفي" لرد عادي مو خطأ |
| `IKeypadCodeService.cs` · `KeypadCodeService.cs` | كل 5 ثواني: يحسب رمز كل لمبة (من الحجز الشغّال عليها) ويرسلها للبورد |
| `Dtos/LedDto.cs` | لمبة + منفذها |
| `Dtos/ChangeLedRequest.cs` | اسم اللمبة + تشغيل/إطفاء |
| `Dtos/DeviceReplyDto.cs` | رد البورد كما هو |
| `Dtos/ChargingNotificationsDto.cs` | إشعارات الشحن من البورد بشكل مرتب |
| `Dtos/KeypadSyncResult.cs` | وش انرسل للبورد (بدون الرموز نفسها — عشان ما تطلع في اللوق) |

#### `Wallets/` — المحفظة

| الملف | وظيفته |
|---|---|
| `IWalletService.cs` | العقد: رصيدي، اشحن، ودوال الفلوس اللي تستخدمها الخدمات الثانية |
| `WalletService.cs` | التنفيذ + `PaySettlementAsync` (يوزّع الفلوس عند نهاية الحجز: للمالك + استرجاع للسائق) |
| `WalletMappings.cs` | `Wallet` ← `WalletDto` + جملة مفهومة لكل حركة ("Refund for booking #3") |
| `Dtos/WalletDto.cs` | الرصيد + سجل الحركات |
| `Dtos/TopUpRequest.cs` | المبلغ + آخر 4 أرقام من البطاقة (تجريبية) |

#### `Owners/` و `Drivers/` — شاشات خاصة

| الملف | وظيفته |
|---|---|
| `Owners/IOwnerService.cs` · `OwnerService.cs` | شاشتا المالك: "My station status" (حالة كل منفذ الحين + حجوزات اليوم) ولوحة الأرباح لهذا الشهر |
| `Owners/Dtos/OwnerStatusDto.cs` | شكل صفحة الحالة |
| `Owners/Dtos/OwnerDashboardDto.cs` | شكل لوحة الأرباح (لكل مكان كم ربح) |
| `Drivers/IDriverService.cs` · `DriverService.cs` | مصروفات السائق: اليوم، الأسبوع (يبدأ السبت)، الشهر، وأين راحت الفلوس |
| `Drivers/Dtos/DriverSpendingDto.cs` | شكل صفحة المصروفات (مع صف لكل يوم للرسم البياني) |

#### `Ratings/` — التقييم بعد الشحن

السائق يقيّم المحطة، وصاحب المحطة يقيّم السائق. نجوم من 1 إلى 5 ونص اختياري، مرة وحدة لكل طرف لكل جلسة.

| الملف | وظيفته |
|---|---|
| `IRatingService.cs` | العقد: قيّم المحطة، قيّم السائق، تقييمات محطة، تقييماتي كسائق، جلسات المالك المنتهية |
| `RatingService.cs` | الخطوات: افحص النجوم والنص ← جيب الحجز (ولازم يكون لك، وإلا 404) ← قيّمت قبل؟ 409 ← `booking.Rate()` (القاعدة) ← احفظ |
| `RatingMappings.cs` | `Rating` ← `RatingDto` (اسم الكاتب الأول بس)، وملخص المتوسط مقرّب لرقم عشري واحد |
| `RatingScore.cs` | متوسط + عدد، يرجعه المستودع لكل محطة أو سائق |
| `Dtos/RateRequest.cs` | النجوم + التعليق (اختياري) |
| `Dtos/RatingDto.cs` | تقييم واحد كما يطلع في التطبيق |
| `Dtos/RatingSummaryDto.cs` | المتوسط + العدد + آخر 20 تقييم |
| `Dtos/OwnerSessionDto.cs` | جلسة منتهية في مكان للمالك: السائق ومتوسطه، المدة، اللي كسبه، `CanRate`، `MyRating` |

> **ليش ما في صلاحية جديدة؟** التطبيق ما يجدد التوكن، فلو أضفنا صلاحية جديدة الناس المسجلين الحين ياخذون 403 لين يطلعون ويدخلون.
> فالسائق يستخدم `Bookings.View` (نفس "حجوزاتي")، والمالك `Chargers.View` (نفس "My station status")، وتقييمات المحطة مفتوحة للكل.
> والحماية الحقيقية في الخدمة: الحجز لازم يكون **لك** (أو على **مكانك** للمالك)، وإلا 404.

> **لاحظ:** المالك والسائق والمحفظة **ما فيها رقم مستخدم في الطلب**. الرقم ينقرأ من التوكن، فما تقدر تشوف بيانات غيرك.

### 6.6 `IUnitOfWork` — ليش حفظ واحد؟

كل المستودعات تشترك في نفس الاتصال، و`SaveChangesAsync()` **واحد** يحفظها كلها مرة وحدة: إما ينحفظ كل شي أو ولا شي.

> **قاعدة في المشروع:** أي كود يحرّك فلوس لازم يحفظ في `SaveChanges` واحد. ما يصير سائق ينخصم منه وما ينحفظ له حجز.

---

## 7. طبقة Infrastructure

### 7.1 وظيفتها

**التنفيذ الفعلي.** كل شي يلمس العالم الخارجي: SQL Server، تشفير كلمات السر، بناء التوكن، الإيميل، البورد. هنا تنفّذ كل الواجهات اللي كتبتها `Application`.

**افتحها لما تسأل:** كيف ينكتب هالاستعلام؟ ليش ما جاب العلاقة الفلانية (`Include`)؟ كيف شكل الجدول؟ وش البيانات اللي تنزرع أول تشغيل؟ كيف نكلّم البورد؟

### 7.2 شكلها

```
VoltHub.Infrastructure/
├── DependencyInjection.cs     يربط كل واجهة بتنفيذها
├── Devices/                   البورد ESP32
├── Identity/                  التوكن وكلمات السر
├── Persistence/               قاعدة البيانات
│   ├── VoltHubDbContext.cs
│   ├── UnitOfWork.cs
│   ├── Configurations/        شكل كل جدول
│   ├── Repositories/          الاستعلامات
│   ├── Seed/                  البيانات الأولية
│   └── Migrations/            تاريخ تغييرات الجداول (تتولّد تلقائياً)
└── Services/                  الساعة والإيميل
```

### 7.3 الجذر و `Devices/` و `Identity/` و `Services/`

| الملف | وظيفته |
|---|---|
| `DependencyInjection.cs` | `AddInfrastructure()` — يسجّل قاعدة البيانات، المستودعات، التوكن، الإيميل، البورد، ويقرأ إعداداتهم من `appsettings.json` |
| `Devices/Esp32DeviceClient.cs` | ينفّذ `IDeviceClient`: يكلّم البورد بـ HTTP. البورد المطفي **ما يرمي خطأ** — يرجّع `Reachable = false` |
| `Devices/Esp32BoardFinder.cs` | **يلقى البورد بنفسه:** ياخذ عنوان الراوتر وقناع الشبكة (mask) من شبكة الجهاز ويحسب عنوان البورد بنفس قاعدة الأردوينو (`BoardAddressFor`): آخر رقم 200، أو آخر عنوان في الشبكة لو كانت صغيرة (هوتسبوت الآيفون). ويتأكد إن البورد يرد. ولو البورد ما رد يدوّر مرة ثانية (كل 10 ثواني بالكثير) |
| `Devices/Esp32Settings.cs` | إعدادات البورد من قسم `"Esp32"`: `BaseUrl` (`auto` = دوّر عليه)، `BoardLastNumber` (200)، والمهلة |
| `Identity/JwtTokenService.cs` | ينفّذ `ITokenService`: يبني التوكن الموقّع ويحط داخله الأدوار والصلاحيات |
| `Identity/JwtSettings.cs` | إعدادات التوكن من قسم `"Jwt"`: المفتاح، مدة الصلاحية |
| `Identity/Pbkdf2PasswordHasher.cs` | ينفّذ `IPasswordHasher`: يشفّر كلمة السر بـ PBKDF2 مع ملح عشوائي. كلمة السر نفسها ما تنحفظ أبداً |
| `Services/DateTimeProvider.cs` | ينفّذ `IDateTimeProvider`: الساعة الحقيقية |
| `Services/SmtpEmailSender.cs` | ينفّذ `IEmailSender`: يرسل عبر Gmail. لو ما في يوزر وكلمة سر في User Secrets، يكتب الإيميل في الـ console بدل ما يرسله |
| `Services/SmtpSettings.cs` | إعدادات الإيميل من قسم `"Smtp"` |

> **ليش ساعة خاصة بدل `DateTime.Now`؟** عشان الاختبار. مع الواجهة تقدر تزيّف الوقت وتختبر "وش يصير الساعة 11:59".

### 7.4 `Persistence/` — قاعدة البيانات

#### الملفات الأساسية

| الملف | وظيفته |
|---|---|
| `VoltHubDbContext.cs` | **قاعدة البيانات في الكود**: قائمة الجداول (`DbSet`). ووقت الحفظ يعبّي تواريخ الإنشاء والتعديل، ويحوّل الحذف لحذف ناعم |
| `UnitOfWork.cs` | ينفّذ `IUnitOfWork`: يعطي كل المستودعات ويملك الـ `SaveChanges` الوحيد |
| `VoltHubDbContextFactory.cs` | يستخدمه أمر `dotnet ef` بس (وقت إنشاء migration)، مو وقت التشغيل |

#### `Configurations/` — شكل كل جدول

كل ملف = جدول. يحدد: اسم الجدول، طول كل نص، المفاتيح، العلاقات، الفهارس (Index)، وفلتر الحذف الناعم.

| الملف | الجدول | أهم شي فيه |
|---|---|---|
| `UserConfiguration.cs` | `Users` | اليوزر والإيميل ما يتكررون |
| `RoleConfiguration.cs` | `Roles` | اسم الدور ما يتكرر |
| `PermissionConfiguration.cs` | `Permissions` | اسم الصلاحية ما يتكرر |
| `UserRoleConfiguration.cs` | `UserRoles` | ربط مستخدم ↔ دور |
| `RolePermissionConfiguration.cs` | `RolePermissions` | ربط دور ↔ صلاحية |
| `RefreshTokenConfiguration.cs` | `RefreshTokens` | التوكن ما يتكرر |
| `PasswordResetCodeConfiguration.cs` | `PasswordResetCodes` | فهرس على المستخدم والوقت |
| `ChargerConfiguration.cs` | `Chargers` | **المحطة والبيت في جدول واحد** — عمود `Type` يفرّق بينهم |
| `ChargingBayConfiguration.cs` | `ChargingBays` | المنافذ مربوطة بمكانها |
| `LedConfiguration.cs` | `Leds` | اسم اللمبة ما يتكرر |
| `WalletConfiguration.cs` | `Wallets` | محفظة وحدة لكل مستخدم |
| `PaymentConfiguration.cs` | `Payments` | حركات الفلوس |
| `BookingConfiguration.cs` | `Bookings` | فهارس على المنفذ والوقت (لفحص التداخل بسرعة) |
| `RatingConfiguration.cs` | `Ratings` | فهرس فريد على (`BookingId`, `Target`) = تقييم واحد لكل طرف لكل جلسة. و `CK_Ratings_Stars` يمنع نجوم برا 1–5 حتى من SQL |

#### `Repositories/` — الاستعلامات

كل ملف ينفّذ الواجهة اللي بنفس الاسم في `Application/Common/Interfaces/Persistence/`.

| الملف | ينفّذ | ملاحظة |
|---|---|---|
| `UserRepository.cs` | `IUserRepository` | البحث والفلترة والترتيب |
| `RoleRepository.cs` | `IRoleRepository` | |
| `PermissionRepository.cs` | `IPermissionRepository` | |
| `RefreshTokenRepository.cs` | `IRefreshTokenRepository` | |
| `PasswordResetCodeRepository.cs` | `IPasswordResetCodeRepository` | |
| `ChargerRepository.cs` | `IChargerRepository` | الفلترة في SQL، والترتيب بالمسافة في الذاكرة |
| `BookingRepository.cs` | `IBookingRepository` | فيه كل استعلامات الحجز. **أول مكان تشوفه لو جاك `NullReferenceException`** (هل نسي `Include`؟) |
| `WalletRepository.cs` | `IWalletRepository` | |
| `LedRepository.cs` | `ILedRepository` | |
| `RatingRepository.cs` | `IRatingRepository` | المتوسطات تنحسب في SQL بـ `GroupBy`، مو بتحميل كل التقييمات |

#### `Seed/` — البيانات الأولية

| الملف | وظيفته |
|---|---|
| `DatabaseSeeder.cs` | يشتغل **كل** تشغيل: يطبّق الـ migrations، يزرع الصلاحيات، الأدوار الثلاثة وصلاحياتها، أول أدمن، ويربط لمبات البورد بمنافذ "Arduino Demo". تشغيله مرتين ما يخرب شي |
| `DemoDataSeeder.cs` | يشتغل بس لما `Seed:DemoData = true`: سائقين تجريبيين وحجوزات تملأ كل يوم فاضي داخل النافذة (عشان لوحة صاحب المحطة ومصروفات السائق ما تطلع فاضية)، وبعدها `SettleOwnersAsync` يحوّل أرباح كل مالك لبنكه مرة كل أسبوع، ثم `RateHistoryAsync` يعطي الجلسات القديمة تقييمات. **ما يقرب المنافذ المربوطة على البورد** |
| `SeedSettings.cs` | إعدادات قسم `"Seed"`: يوزر وكلمة سر أول أدمن، وتشغيل البيانات التجريبية ومداها |

**إعدادات `Seed` بالتفصيل:**

| المفتاح | النوع | وش يسوي |
|---|---|---|
| `AdminUserName` / `AdminEmail` / `AdminFullName` / `AdminPassword` | `string` | أول أدمن، ينعمل أول تشغيل بس |
| `DemoData` | `bool` | يشغّل `DemoDataSeeder`. مفعّل في `appsettings.Development.json` |
| `DemoDriverPassword` | `string` | كلمة سر السائقين التجريبيين `demo.*` |
| `DemoDaysBack` | `int` | كم يوم ترجع الحجوزات للخلف. `0` (الافتراضي) = من أول الشهر الحالي بس. مثلاً `64` ترجع لأول سبتمبر، عشان رسم مصروفات السائق يلاقي بيانات |
| `DemoIncludeAllDrivers` | `bool` | `false` = الـ 5 سائقين `demo.*` بس. `true` = كل من عنده دور EV Driver، يعني حسابك الشخصي كمان يطلع له تاريخ مصروفات |

> الزراعة **ما تكرر نفسها**: أي منفذ شحن عنده حجز في يوم معين يُترك بحاله ذاك اليوم.
> الفحص لكل منفذ لحاله مو لليوم كله، عشان منفذ جديد ينملأ حتى لو منافذ ثانية كانت مشغولة.

> **المنفذ اللي عليه لمبة = مربوط على ESP32، والزراعة ما تلمسه** (`.Where(bay => bay.Led == null)`).
> تاريخه هو بس اللي انحجز فعلاً من التطبيق على البورد — وتعرفه لأن الحجز الحقيقي فيه
> `AccessCode` (رمز 6 أرقام) والزراعة ما تكتب رمز أبداً. في 2026-11-04 انمسحت 255 حجزة
> زراعة من "Arduino Demo" وبقيت الـ 19 الحقيقية.

> المبالغ اللي يحطها بالمحفظة من مقاس `{10, 20, 25, 50, 100}` دينار — اللي يشحن فيه الناس فعلاً،
> مو مبلغ ثابت كبير.

> **تقييمات الزراعة (`RateHistoryAsync`):** بس للجلسات اللي خلصت وشحنت فعلاً، وقبل اليوم، وعلى منفذ بدون لمبة.
> تقريباً ثلثين الجلسات ياخذ السائق تقييم للمحطة، ونص وشوي ياخذ فيها السائق تقييم من المالك، وتقريباً 40% بدون تعليق.
> كل حجز له `Random` ثابت من رقمه، فالتشغيل مرتين يطلع نفس الشي، والحجز اللي انقيّم ينُط.
> جلسات **اليوم** و **Arduino Demo** تُترك بدون تقييم عن قصد، عشان تجرّب التقييم بنفسك قدام الدكتور.

> **ليش الزراعة تحوّل أرباح الملّاك؟** الحجز **يدخّل** فلوس لمحفظة المالك ولا يطلّع منها شي أبداً،
> فبعد شهرين محطة شغّالة يصير رصيده بالآلاف ويعدّي سقف `Wallet.MaxBalance` (5000).
> `SettleOwnersAsync` يسوي اللي تسويه المنصات الحقيقية: كل سبت يطلّع الرصيد كامل لحساب المالك
> البنكي كصف `Withdrawal`، فاللي يشوفه المالك في Earnings = **أرباحه من آخر تحويل**، مو من يوم ما سجّل.
> التشغيل مرتين آمن: الأسبوع اللي انحوّل ينُط، فما ينزّل الرصيد مرتين.

#### `Migrations/` — تاريخ الجداول

39 ملف **يولّدها أمر** `dotnet ef migrations add` — **لا تعدّلها بيدك**. كل migration = تغيير على شكل الجداول، وتنطبق تلقائياً أول ما يشتغل الـ API.
آخرها `20261221194022_AddRatings`: تسوي جدول `Ratings` بس (مع فهارسه وقيد النجوم)، وما تلمس أي جدول ثاني.

---

## 8. طبقة VoltHubAPI

### 8.1 وظيفتها

**الباب.** هي اللي تستقبل طلب HTTP من التطبيق، تتأكد مين أنت ووش تقدر تسوي، تنادي الخدمة، وترجّع JSON. **أنحف طبقة**، وهذا مقصود: ما فيها حسابات ولا قواعد.

**افتحها لما تسأل:** وش رابط الشي الفلاني؟ يحتاج صلاحية؟ ليش رجع 401 أو 403؟ وش ترتيب الإعداد؟ وش اللي يشتغل في الخلفية؟

### 8.2 شكلها

```
VoltHubAPI/
├── Program.cs                 نقطة البداية — يركّب كل شي
├── appsettings.json           الإعدادات (قاعدة البيانات، JWT، البورد…)
├── Controllers/               الروابط — 12 متحكم، 54 endpoint
├── Authorization/             نظام [HasPermission]
├── Middleware/                يمسك الأخطاء ويحوّلها JSON
├── Services/                  العمال في الخلفية + المستخدم الحالي
└── Swagger/                   صفحة التوثيق والتجربة
```

### 8.3 `Program.cs` — من وين يبدأ كل شي

اقرأه من فوق لتحت، مقسوم أقسام بخطوط `// -----`:

| القسم | وش يسوي |
|---|---|
| تسجيل الطبقات | `AddApplication()` و `AddInfrastructure()` — يسجّل كل خدمات الطبقتين |
| المستخدم الحالي | `ICurrentUserService` ← `CurrentUserService` |
| العمال | يشغّل الثلاثة: `BookingSettlementWorker`، `KeypadCodeWorker`، `ChargingMeterWorker` |
| المصادقة | قراءة الـ JWT والتحقق منه |
| الصلاحيات | `PermissionPolicyProvider` + `PermissionAuthorizationHandler` + كل شي مقفول افتراضياً |
| المتحكمات و Swagger و CORS | يسمح للتطبيق يتصل |
| الـ Pipeline | ترتيب مرور الطلب (تحت) |
| الزراعة | يشغّل `DatabaseSeeder` ثم `DemoDataSeeder` قبل ما يبدأ |

```csharp
app.UseMiddleware<ExceptionHandlingMiddleware>();   // ١. يمسك أي خطأ
app.UseSwagger();                                   // ٢. صفحة التوثيق
app.UseCors(FlutterCorsPolicy);                     // ٣. يسمح للتطبيق
app.UseAuthentication();                            // ٤. مين أنت؟
app.UseAuthorization();                             // ٥. وش تقدر تسوي؟
app.MapControllers();                               // ٦. وديه للمتحكم
```

### 8.4 `Controllers/` — المتحكمات

كل متحكم = مجموعة روابط. كلها بنفس الشكل: **نادِ الخدمة، لفّ النتيجة في `ApiResponse`، رجّعها**.

| الملف | الرابط | عدد الروابط | ينادي | لمين |
|---|---|---|---|---|
| `AuthController.cs` | `/api/auth` | 10 | `IAuthService` · `IPasswordResetService` | الكل (أغلبها بدون توكن) |
| `ChargersController.cs` | `/api/chargers` | 6 | `IChargerService` | الخريطة مفتوحة، الإضافة للمالك، الموافقة للأدمن |
| `BookingsController.cs` | `/api/bookings` | 7 | `IBookingService` · `IChargingService` | السائق |
| `WalletController.cs` | `/api/wallet` | 2 | `IWalletService` | السائق والمالك |
| `OwnerController.cs` | `/api/owner` | 2 | `IOwnerService` | المالك |
| `DriverController.cs` | `/api/driver` | 1 | `IDriverService` | السائق |
| `RatingsController.cs` | `/api/...` (عدة روابط) | 5 | `IRatingService` | السائق والمالك، وتقييمات المحطة للكل |
| `HealthController.cs` | `/api/health` | 1 | — | التطبيق على الجوال: يدق عليه عشان يلقى اللابتوب |
| `DeviceController.cs` | `/api/device` | 5 | `IDeviceService` | البورد |
| `UsersController.cs` | `/api/users` | 7 | `IUserService` | الأدمن |
| `RolesController.cs` | `/api/roles` | 6 | `IRoleService` | الأدمن |
| `PermissionsController.cs` | `/api/permissions` | 2 | `IPermissionService` | الأدمن |

```csharp
// شكل أي endpoint — ثلاث أسطر
[HasPermission(Permissions.Bookings.View)]
[HttpGet("mine")]
public async Task<ActionResult<ApiResponse<IReadOnlyList<BookingDto>>>> GetMine(CancellationToken ct)
{
    var bookings = await _bookings.GetMineAsync(ct);
    return Ok(ApiResponse<IReadOnlyList<BookingDto>>.Ok(bookings));
}
```

### 8.5 `Authorization/` — نظام `[HasPermission]`

| الملف | وظيفته |
|---|---|
| `HasPermissionAttribute.cs` | السمة اللي تحطها فوق الـ endpoint: `[HasPermission(Permissions.Users.Create)]` |
| `PermissionRequirement.cs` | "هالرابط يحتاج الصلاحية الفلانية" |
| `PermissionPolicyProvider.cs` | يصنع السياسة لحظياً — فما تحتاج تسجّل كل صلاحية يدوياً |
| `PermissionAuthorizationHandler.cs` | يفحص: هل التوكن فيه claim `permission` بهالقيمة؟ لا ← **403** |

### 8.6 `Middleware/` و `Services/` و `Swagger/`

| الملف | وظيفته |
|---|---|
| `Middleware/ExceptionHandlingMiddleware.cs` | يمسك أي خطأ ترميه الخدمات ويحوّله لرقم HTTP + نفس شكل `ApiResponse`. خطأ 500 ما يطلع تفاصيله إلا في `Development` |
| `Services/CurrentUserService.cs` | ينفّذ `ICurrentUserService`: يقرأ رقم المستخدم وأدواره من التوكن. موجود هنا لأن هذي الطبقة الوحيدة اللي تعرف HTTP |
| `Services/PeriodicWorker.cs` | **القالب المشترك** للعمال: انتظر الـ Seeder ← دورة ← انتظر ← كرّر. أي خطأ يتسجّل وما يوقف العامل |
| `Services/KeypadCodeWorker.cs` | كل 5 ثواني ← `KeypadCodeService` (يرسل الرموز للبورد) |
| `Services/ChargingMeterWorker.cs` | كل ثانيتين ← `ChargingMeterService` (العدّاد) |
| `Services/BookingSettlementWorker.cs` | كل 30 ثانية ← يقفل الحجوزات اللي خلص وقتها ويوزّع الفلوس |
| `Swagger/SwaggerServiceExtensions.cs` | يجهّز صفحة Swagger: نص الشرح اللي يطلع فوق الصفحة، زر **Authorize** للتوكن، وقراءة تعليقات `///` من الـ Controllers |
| `Swagger/AuthorizeCheckOperationFilter.cs` | يحط قفل 🔒 على الروابط المحمية، يكتب اسم الصلاحية المطلوبة، ويضيف ردّي 401 و 403 — كله بقراءة الـ attributes نفسها |

> **وين الشرح الإنجليزي؟** كل endpoint موصوف بتعليق `/// <summary>` و `/// <remarks>` فوق الدالة نفسها في الـ Controller.
> المترجم يجمعها في ملف `VoltHubAPI.xml`، و `IncludeXmlComments` في `SwaggerServiceExtensions.cs` يحوّلها للنص اللي تشوفه
> جنب كل رابط في صفحة Swagger. يعني: الشرح ساكن جنب الكود اللي يشرحه، فما يقدر يصير قديم ويختلف عنه.
> كل الـ 48 رابط موصوفة، وتعليقات الكود كلها بالإنجليزي.

### 8.7 ملفات الإعداد

| الملف | وظيفته |
|---|---|
| `appsettings.json` | الإعدادات: الاتصال بقاعدة البيانات، JWT، عنوان البورد، الإيميل، أول أدمن |
| `appsettings.Development.json` | إعدادات إضافية وقت التطوير. فيها `Kestrel`: المنفذ 5285 يسمع على **كل عناوين اللابتوب** (`http://*:5285`) عشان الجوال الحقيقي يوصل له من الواي فاي، و https يظل على اللابتوب بس |
| `VoltHubAPI.http` | ملف لتجربة الطلبات من داخل Visual Studio |
| `VoltHubAPI.csproj` | تعريف المشروع: المكتبات، والمراجع للطبقات الثانية |

### 8.8 `ApiResponse` — غلاف واحد لكل رد

```json
// نجاح
{ "success": true,  "message": "Booked.", "data": { ... }, "errors": null }

// فشل
{ "success": false, "message": "One or more validation errors occurred.",
  "data": null, "errors": { "StartAt": ["That time has already passed."] } }
```

> **الفائدة:** تطبيق Flutter عنده دالة واحدة تفك الغلاف، بدل ما يتعامل مع عشرة أشكال ردود.

---

## 9. رحلة طلب واحد

خلنا نتبع طلب حقيقي ونشوف **أي طبقة وأي ملف** في كل خطوة: **السائق يضغط "Confirm booking"**.

### 9.1 الرحلة في صورة

```
                       تطبيق Flutter
                            │  POST /api/bookings  + Bearer token
════════════ VoltHubAPI ════╪════════════════════════════════════════════
                            ▼
  Middleware/ExceptionHandlingMiddleware   يمسك أي خطأ لاحق
                            ▼
  Program.cs → UseAuthentication           يفك التوكن: مين أنت
                            ▼
  Authorization/PermissionAuthorizationHandler   عندك Bookings.Create؟
                            ▼
  Controllers/BookingsController.Create    ينادي الخدمة بس
════════════ Application ═══╪════════════════════════════════════════════
                            ▼
  Features/Bookings/BookingService.CreateAsync   كل الخطوات والفحوصات
        │
        ├──► IBookingRepository.HasOverlapAsync    (عقد) هل فيه تداخل؟
        ├──► IWalletService                         المحفظة
        └──► IUnitOfWork.SaveChangesAsync           حفظ واحد
════════════ Domain ════════╪════════════════════════════════════════════
        ├──► ChargingBay.Quote()                    حساب السعر
        └──► Wallet.Pay()                           الخصم
════════════ Infrastructure ╪════════════════════════════════════════════
        └──► Repositories/BookingRepository ──► EF Core ──► SQL Server
                            ▼
                ApiResponse<BookingDto>  ──►  JSON للتطبيق
```

### 9.2 الخطوات بالتفصيل

**١. التطبيق يرسل:**

```http
POST http://localhost:5285/api/bookings
Authorization: Bearer eyJhbGci...

{ "bayId": 20, "startAt": "2026-10-28T16:00:00", "endAt": "2026-10-28T17:00:00" }
```

**٢. VoltHubAPI — مين أنت ووش تقدر:** `UseAuthentication` يفك التوكن ويقرأ منه رقمك ودورك وصلاحياتك. بعدها `[HasPermission(Permissions.Bookings.Create)]` يتأكد إن الصلاحية موجودة — لا ← **403** بدون ما يوصل للمتحكم.

**٣. VoltHubAPI — المتحكم:** ثلاث أسطر بس:

```csharp
// VoltHubAPI/Controllers/BookingsController.cs
var booking = await _bookings.CreateAsync(request, cancellationToken);
return StatusCode(201, ApiResponse<BookingDto>.Ok(booking, "Booked. ..."));
```

**٤. Application — الشغل الحقيقي:**

```csharp
// VoltHub.Application/Features/Bookings/BookingService.cs
var userId = _currentUser.RequireUserId();                  // مين أنت
if (!_currentUser.Roles.Contains(RoleNames.EvDriver))       // سائق بس
    throw new ForbiddenException("Only EV Driver accounts can book a bay.");

var bay = await _unitOfWork.Chargers.GetBayByIdAsync(...)   // المنفذ موجود؟
          ?? throw new NotFoundException("Charging bay", request.BayId);

Validate(charger, bay, start, end);                         // ربع ساعة؟ مفتوح؟ مو بالماضي؟

if (await _unitOfWork.Bookings.HasOverlapAsync(...))        // محجوز؟
    throw new ConflictException("...already booked...");

var quote = bay.Quote(minutes);                             // Domain: السعر
wallet.Pay(quote.Total, booking);                           // Domain: الخصم
adminWallet.Receive(quote.BookingFee, ...);                 // Domain: رسوم الأدمن

await _unitOfWork.SaveChangesAsync(...);                    // حفظ واحد
```

**الترتيب مقصود:** كل فحص رخيص قبل ما نلمس المحفظة، والخصم والحفظ مع بعض.

**٥. Infrastructure — الحفظ:** `UnitOfWork` ← `VoltHubDbContext` ← SQL Server.

**٦. الرد:**

```json
{
  "success": true,
  "message": "Booked. 9.85 JOD was taken from your wallet.",
  "data": { "id": 589, "accessCode": "089401", "estimatedCost": 9.35, ... },
  "errors": null
}
```

> **لو صار خطأ في أي خطوة** (مثلاً `ConflictException`)، الـ Middleware في الخطوة ٢ يمسكه ويرجّع `409` بنفس الشكل.

---

## 10. كيف تلقى أي شي بسرعة

### 10.1 ثلاث خطوات توصلك لأي ملف

```
١. وش نوع سؤالي؟         ← يحدد الطبقة (جدول 3.2)
٢. وش اسم الميزة؟          ← يحدد اسم الملف (سلسلة الأسماء، القسم 4)
٣. Ctrl+T واكتب الاسم     ← تفتحه مباشرة
```

**مثال:** "ليش ما أقدر ألغي حجز خلص؟" ← سؤال قاعدة ← `Domain` ← الميزة: حجز ← `Booking.cs` ← دوّر `CanCancel`.

**مثال:** "وش الفحوصات قبل شحن الرصيد؟" ← سؤال خطوات ← `Application` ← الميزة: محفظة ← `WalletService.cs`.

### 10.2 اختصارات Visual Studio — احفظها

| الاختصار | وش يسوي | متى تستخدمه |
|---|---|---|
| **Ctrl+T** | يدوّر أي ملف أو كلاس أو دالة بالاسم | تعرف الاسم أو جزء منه — **أسرع طريقة** |
| **F12** | يروح لتعريف الشي اللي عليه المؤشر | تبغى تشوف وش هي `BookingDto` |
| **Ctrl+F12** | يروح **للتنفيذ** مو الواجهة | أنت على `IBookingService` وتبغى `BookingService` |
| **Shift+F12** | كل الأماكن اللي تستخدم هالشي | مين ينادي `PaySettlementAsync`؟ |
| **Ctrl+Shift+F** | بحث نص في كل الملفات | تدوّر رسالة خطأ أو رابط مثل `"api/bookings"` |
| **Ctrl+-** | يرجّعك لآخر مكان كنت فيه | بعد ما تنقّلت بـ F12 كثير |
| **Ctrl+;** | بحث في Solution Explorer | تدوّر ملف وتشوف وين مكانه في المجلدات |

> **التعليقات بالعربي:** كل كلاس ودالة مهمة فوقها تعليق `/// <summary>` يشرح وظيفتها. وقّف الماوس على أي اسم ويطلع لك الشرح بدون ما تفتح الملف.

### 10.3 جدول "وين ألقى…؟"

| أبغى أعرف / ألقى | الطبقة | الملف |
|---|---|---|
| رسوم الحجز، أقل وأكثر مدة، ربع الساعة | Domain | `Constants/BookingPolicy.cs` |
| متى تمتلي البطارية، كل كم يسأل البورد | Domain | `Constants/ChargingPolicy.cs` |
| كل الصلاحيات | Domain | `Constants/Permissions.cs` |
| معادلة السعر | Domain | `Entities/ChargingBay.cs` ← `Quote()` |
| متى ينلغى الحجز، كم يرجع للسائق | Domain | `Entities/Booking.cs` ← `CanCancel` · `Cancel` · `EndEarly` |
| قواعد المحفظة (خصم، استرجاع) | Domain | `Entities/Wallet.cs` |
| خطوات الحجز كاملة | Application | `Features/Bookings/BookingService.cs` ← `CreateAsync` |
| كيف يتولّد رمز الحجز | Application | `Features/Bookings/BookingService.cs` ← `NewAccessCodeAsync` |
| الأوقات الفاضية | Application | `Features/Bookings/BookingSchedule.cs` |
| توزيع الفلوس عند نهاية الحجز | Application | `Features/Wallets/WalletService.cs` ← `PaySettlementAsync` |
| العدّاد وفصل الكيبل | Application | `Features/Charging/ChargingMeterService.cs` |
| شاشة الشحن عند السائق | Application | `Features/Charging/ChargingService.cs` |
| التسجيل والدخول | Application | `Features/Auth/AuthService.cs` |
| متى يقدر يقيّم (بعد الشحن بس) | Domain | `Entities/Booking.cs` ← `CanBeRated` · `Rate` |
| خطوات التقييم | Application | `Features/Ratings/RatingService.cs` |
| شكل JSON اللي يرجع للتطبيق | Application | `Features/{الميزة}/Dtos/` |
| استعلام SQL معيّن | Infrastructure | `Persistence/Repositories/{X}Repository.cs` |
| شكل جدول (طول النص، الفهارس) | Infrastructure | `Persistence/Configurations/{X}Configuration.cs` |
| وش ينزرع أول تشغيل | Infrastructure | `Persistence/Seed/DatabaseSeeder.cs` |
| كيف نكلّم البورد | Infrastructure | `Devices/Esp32DeviceClient.cs` |
| بناء التوكن | Infrastructure | `Identity/JwtTokenService.cs` |
| إرسال الإيميل | Infrastructure | `Services/SmtpEmailSender.cs` |
| رابط معيّن وصلاحيته | VoltHubAPI | `Controllers/{X}Controller.cs` |
| تحويل الأخطاء لأرقام HTTP | VoltHubAPI | `Middleware/ExceptionHandlingMiddleware.cs` |
| وش يشتغل في الخلفية | VoltHubAPI | `Services/*Worker.cs` |
| الإعدادات (قاعدة البيانات، البورد) | VoltHubAPI | `appsettings.json` |
| ترتيب تشغيل كل شي | VoltHubAPI | `Program.cs` |

### 10.4 وصفات جاهزة

**أبغى أفهم endpoint:**

```
١. افتح Swagger:                       http://localhost:5285/swagger
٢. لقّط الرابط في المتحكمات:            Ctrl+Shift+F  →  "api/bookings"
٣. شوف أي خدمة ينادي:                   _bookings.CreateAsync
٤. Ctrl+F12 على الدالة:                 BookingService.cs  ← الخطوات
٥. تتبع المستودع بـ Ctrl+F12:           BookingRepository.cs  ← الاستعلام
٦. F12 على الكيان:                      Booking.cs  ← القواعد
```

**أبغى أضيف endpoint جديد** (من الداخل للخارج):

```
١. Domain         — حقل جديد؟ أضفه في الكيان، ثم migration
٢. Domain         — صلاحية جديدة؟ سطر في Permissions.cs
٣. Application    — DTO للداخل والخارج في Features/{X}/Dtos/
٤. Application    — دالة في I{X}Service + تنفيذها في {X}Service
٥. Application    — استعلام جديد؟ دالة في I{X}Repository
٦. Infrastructure — نفّذ الاستعلام في {X}Repository
٧. VoltHubAPI     — الـ endpoint في {X}Controller + [HasPermission]
```

**أبغى أتتبع باق:**

```
١. شوف لوق الـ API — الخطأ والـ stack trace
٢. أول سطر يبدأ بـ "at VoltHub..." — هذا مكانك
٣. اسأل: الكيان جاء من أي استعلام؟ هل جاب كل العلاقات (Include)؟
٤. حط breakpoint في الخدمة، مو في المتحكم
```

> **درس من تجربة حقيقية:** `NullReferenceException` في `PaySettlementAsync` كان سببه إن `GetRunningForBaysAsync` ما كان يجيب `.Include(b => b.Charger)`. الخطأ ظهر في Application، والسبب كان في Infrastructure — طبقتين تحت.

---

## 11. المصادقة والصلاحيات

### 11.1 الفرق بين الاثنين

| | السؤال | وين | لو فشل |
|---|---|---|---|
| **Authentication** (المصادقة) | مين أنت؟ | `UseAuthentication()` | **401** |
| **Authorization** (الصلاحية) | وش تقدر تسوي؟ | `UseAuthorization()` + `[HasPermission]` | **403** |

### 11.2 رحلة التوكن عبر الطبقات

```
١. POST /api/auth/login { userNameOrEmail, password }        VoltHubAPI/AuthController
         ▼
٢. AuthService يتحقق من كلمة السر                            Application → IPasswordHasher
                                                              Infrastructure → Pbkdf2PasswordHasher
         ▼
٣. يجيب أدوار المستخدم وصلاحياته                              Infrastructure → UserRepository
         ▼
٤. JwtTokenService يحطها كلها داخل التوكن                     Infrastructure → JwtTokenService
         ▼
٥. التطبيق يرسل التوكن مع كل طلب: Authorization: Bearer ...
         ▼
٦. أي طلب: الـ API يفك التوكن ويقرأ الصلاحيات — بدون قاعدة بيانات
```

**ليش الصلاحيات داخل التوكن؟** للسرعة — ما في استعلام إضافي لكل طلب. **العيب:** لو غيّرت صلاحيات أحد، ما تسري إلا لما ينتهي توكنه (ساعة).

### 11.3 كيف يشتغل `[HasPermission]`

```csharp
// ١. السمة تبني اسم سياسة            HasPermissionAttribute
[HasPermission("Bookings.Create")]  →  Policy = "Permission:Bookings.Create"

// ٢. المزوّد يصنعها لحظياً            PermissionPolicyProvider
.AddRequirements(new PermissionRequirement("Bookings.Create"))

// ٣. المعالج يفحص التوكن              PermissionAuthorizationHandler
context.User.Claims.Any(c => c.Type == "permission" && c.Value == "Bookings.Create")
```

> **الفائدة:** تضيف صلاحية جديدة في `Permissions.cs` وتستخدمها فوراً — بدون ما تسجّل شي يدوياً.

**كل شي مقفول افتراضياً:** أي endpoint بدون `[AllowAnonymous]` يحتاج توكن. النسيان يقفل، ما يفتح.

### 11.4 الصلاحيات وأي دور ياخذها

| الصلاحية | Admin | Station Owner | EV Driver |
|---|---|---|---|
| `Users.View / Create / Update / Delete / ManageRoles` | ✅ | | |
| `Roles.View / Create / Update / Delete / ManagePermissions` | ✅ | | |
| `Permissions.View` | ✅ | | |
| `Chargers.View` | ✅ | ✅ | ✅ |
| `Chargers.Create` | ✅ | ✅ | |
| `Chargers.Approve` | ✅ | | |
| `Bookings.View / Create / Cancel` | ✅ | | ✅ |
| `Wallet.View / TopUp` | ✅ | ✅ | ✅ |
| `Device.View / Control` | ✅ | | |

> المالك **ما عنده** `Chargers.Approve` عن قصد — عشان ما يوافق على محطته بنفسه. وهذا مكتوب في `DatabaseSeeder.cs`.
>
> الأدمن عنده `Bookings.Create`، بس `BookingService` يرفض أي حجز من غير السائق (403) — الحجز للسائق بس.

---

## 12. قاعدة البيانات

اسم القاعدة: **VoltHub** على SQL Server. كل جدول له ثلاث ملفات: الكيان في Domain، والشكل في `Configurations/`، والاستعلامات في `Repositories/`.

### 12.1 الجداول

| الجدول | وش يحفظ | الكيان |
|---|---|---|
| `Users` | الحسابات | `User` |
| `Roles` · `Permissions` · `UserRoles` · `RolePermissions` | نظام الصلاحيات | `Role` · `Permission` · … |
| `RefreshTokens` | توكنات التجديد | `RefreshToken` |
| `PasswordResetCodes` | رموز "نسيت كلمة السر" | `PasswordResetCode` |
| `Chargers` | المحطات **والبيوت** في جدول واحد | `Charger` · `ChargingStation` · `HomeCharger` |
| `ChargingBays` | المنافذ | `ChargingBay` |
| `Leds` | ربط اللمبات بالمنافذ | `Led` |
| `Wallets` · `Payments` | الفلوس | `Wallet` · `Payment` |
| `Bookings` | الحجوزات | `Booking` |
| `Ratings` | التقييمات بعد الشحن: صف لكل طرف قيّم الثاني في جلسة | `Rating` |

### 12.2 العلاقات

```
User ──1:1──► Wallet ──1:n──► Payment
 │                               ▲
 └──1:n──► Booking ──────────────┘
                │
                ├──n:1──► Charger ──1:n──► ChargingBay ──1:1──► Led
                ├──n:1──► ChargingBay
                └──1:n──► Rating ──n:1──► User (Author)
```

كل حجز له **تقييمين بالأكثر**: واحد `Target = Station` (من السائق) وواحد `Target = Driver` (من المالك).

### 12.3 الوراثة في جدول واحد

`Charger` أب، ومنه `ChargingStation` و `HomeCharger`. EF يحفظهم في جدول `Chargers` واحد، وعمود `Type` يقول أي نوع (*Table Per Hierarchy*):

| Id | Type | Name |
|---|---|---|
| 20 | `Station` | Arduino Demo |
| 9 | `Home` | Khaled zahi |

### 12.4 الحذف الناعم

ما في شي ينحذف فعلاً. `IsDeleted = true` والصف يختفي من كل الاستعلامات تلقائياً (فلتر في كل ملف `Configuration`).

### 12.5 الـ Migrations

كل تغيير على الكيانات = migration جديدة:

```bash
dotnet ef migrations add AddSomething --project VoltHub.Infrastructure --startup-project VoltHubAPI
```

وتنطبق **تلقائياً** عند تشغيل الـ API (من `DatabaseSeeder`).

> ⚠️ **فخ:** `dotnet ef migrations add` يبني المشروع **قبل** ما يولّد الملف. لو شغّلت بـ `--no-build` بعدها، الـ DLL ما فيه الـ migration الجديدة. **لازم `dotnet build` بينهم.**

---

## 13. كل الـ Endpoints

**54 endpoint في 12 متحكم.** "مفتوح" = بدون توكن. "توكن" = أي مستخدم مسجّل.

### `/api/auth` — الحساب (`AuthController`)

| | المسار | الصلاحية |
|---|---|---|
| POST | `/register` | مفتوح |
| POST | `/login` | مفتوح |
| POST | `/refresh` | مفتوح |
| POST | `/logout` | توكن |
| POST | `/logout-all` | توكن |
| GET | `/me` | توكن |
| POST | `/change-password` | توكن |
| POST | `/forgot-password` | مفتوح |
| POST | `/verify-reset-code` | مفتوح |
| POST | `/reset-password` | مفتوح |

### `/api/chargers` — المحطات (`ChargersController`)

| | المسار | الصلاحية |
|---|---|---|
| GET | `/` | مفتوح |
| GET | `/{id}` | مفتوح |
| GET | `/mine` | `Chargers.View` |
| GET | `/pending` | `Chargers.Approve` |
| POST | `/{id}/review` | `Chargers.Approve` |
| POST | `/` | `Chargers.Create` |

### `/api/bookings` — الحجز والشحن (`BookingsController`)

| | المسار | الصلاحية |
|---|---|---|
| GET | `/availability` | `Bookings.View` |
| POST | `/` | `Bookings.Create` |
| POST | `/{id}/cancel` | `Bookings.Cancel` |
| GET | `/mine` | `Bookings.View` |
| GET | `/{id}/charging` | `Bookings.View` |
| POST | `/{id}/charging/continue` | `Bookings.View` |
| POST | `/{id}/charging/end` | `Bookings.Cancel` |

### `/api/device` — البورد (`DeviceController`)

| | المسار | الصلاحية |
|---|---|---|
| GET | `/leds` | `Device.View` |
| GET | `/status` | `Device.View` |
| GET | `/notifications` | `Device.View` |
| GET | `/leds/{led}/status` | `Device.View` |
| POST | `/leds` | توكن |

### `/api/users` — المستخدمين (`UsersController`)

| | المسار | الصلاحية |
|---|---|---|
| GET | `/` | `Users.View` |
| GET | `/{id}` | `Users.View` |
| POST | `/` | `Users.Create` |
| PUT | `/{id}` | `Users.Update` |
| DELETE | `/{id}` | `Users.Delete` |
| PUT | `/{id}/roles` | `Users.ManageRoles` |
| POST | `/{id}/reset-password` | `Users.Update` |

### `/api/roles` — الأدوار (`RolesController`)

| | المسار | الصلاحية |
|---|---|---|
| GET | `/` | `Roles.View` |
| GET | `/{id}` | `Roles.View` |
| POST | `/` | `Roles.Create` |
| PUT | `/{id}` | `Roles.Update` |
| DELETE | `/{id}` | `Roles.Delete` |
| PUT | `/{id}/permissions` | `Roles.ManagePermissions` |

### التقييم (`RatingsController`)

| | المسار | الصلاحية |
|---|---|---|
| GET | `/api/chargers/{chargerId}/ratings` | مفتوح |
| POST | `/api/bookings/{bookingId}/rating` | `Bookings.View` |
| GET | `/api/driver/ratings` | `Bookings.View` |
| GET | `/api/owner/sessions` | `Chargers.View` |
| POST | `/api/owner/sessions/{bookingId}/rating` | `Chargers.View` |

الردود: **400** الجلسة ما خلصت أو ما شحن فيها شي أو النجوم غلط · **404** الحجز مو لك · **409** قيّمته قبل.

### الباقي

| | المسار | الصلاحية |
|---|---|---|
| GET | `/api/permissions` | `Permissions.View` |
| GET | `/api/permissions/grouped` | `Permissions.View` |
| GET | `/api/wallet` | `Wallet.View` |
| POST | `/api/wallet/top-up` | `Wallet.TopUp` |
| GET | `/api/owner/status` | `Chargers.View` |
| GET | `/api/owner/dashboard` | `Chargers.View` |
| GET | `/api/driver/spending` | `Bookings.View` |
| GET | `/api/health` | مفتوح — يرد `"VoltHub"` بدون قاعدة بيانات. الجوال يدق عليه في كل عناوين الواي فاي عشان يلقى اللابتوب |

> **أسرع طريقة:** شغّل الـ API وافتح `http://localhost:5285/swagger` — بتلقى الـ 54 رابط كلهم مع شرح إنجليزي لكل واحد، والصلاحية المطلوبة، وتقدر تجربهم مباشرة بعد ما تضغط **Authorize**.

---

## 14. التدفقات الكاملة

### 14.1 التسجيل

```
POST /api/auth/register { fullName, userName, email, password, role }
   ▼
AuthService.RegisterAsync                                   (Application)
   ├── يرفض "Admin" فوراً — RoleNames.SelfServiceable       (Domain)
   ├── اسم أو إيميل مكرر؟  ← 409
   ├── ينشئ User + يشفّر كلمة السر                           (Infrastructure)
   ├── لو EV Driver: Wallet.Open(5 JOD) رصيد ترحيبي         (Domain)
   └── SaveChanges واحد
```

### 14.2 الحجز — شرحناه في القسم 9

### 14.3 جلسة الشحن

```
السائق يكتب الرمز على الـ Keypad
      ▼
البورد: اللمبة تشتغل، الحساس يقرأ كهرباء
      ▼
ChargingMeterWorker (كل ثانيتين)                         (VoltHubAPI)
      └── ChargingMeterService                            (Application)
            ├── يسأل البورد: /notifications               (Infrastructure)
            ├── لكل لمبة: يلقى الحجز الشغّال على منفذها
            └── فيه كهرباء؟  →  booking.ChargingStarted(now)   (Domain)
      ▼
التطبيق (كل ثانيتين): GET /api/bookings/{id}/charging
      └── ChargingService يقرأ المحفوظ — ما يكلم البورد أبداً
```

**لما ينفصل الكيبل:**

```
اللمبة لسه شغّالة بس ما في كهرباء
      ▼
booking.ChargingStopped(now, cablePulled: true)  ← يحفظ الثواني ويوقف العدّاد
      ▼
التطبيق يطلع سؤال للسائق:
      ├── "Keep charging"  →  POST .../charging/continue
      ├── "End session"    →  POST .../charging/end
      └── رجّع الكيبل بدون ما يضغط  →  السؤال ينشال لحاله
```

**لما تمتلي البطارية (5 دقائق شحن):** `ChargingService.StopAsync` يطفي اللمبة ← `booking.EndEarly(...)` ← `WalletService.PaySettlementAsync` يوزّع الفلوس ← `SaveChanges`.

> **كل هذا في الـ API، مو في التطبيق.** لو السائق قافل جواله، الجلسة تنتهي واللمبة تطفي وفلوسه ترجع بنفس الطريقة.

### 14.4 الفلوس

```
عند الحجز:
   محفظة السائق  ──9.85──►  (خصم)
   محفظة الأدمن  ◄──0.50──  (رسوم، ما ترجع أبداً)

عند النهاية (أياً كان السبب):
   دقائق الشحن الحقيقية  ──►  محفظة صاحب المحطة
   الباقي                ──►  يرجع لمحفظة السائق

كل سبت 2 الفجر:
   محفظة صاحب المحطة  ──الرصيد كامل──►  حسابه البنكي  (صف Withdrawal)
```

**القاعدة اللي لازم تظل صحيحة دائماً:**

```
ما دفعه السائق − ما رجع له  =  رسوم الأدمن + ما أخذه المالك

مثال:   9.85 − 8.73 = 1.12 = 0.50 + 0.62  ✓
```

### 14.5 التقييم بعد الشحن

الجلسة تخلص (وقتها، أو أنهاها السائق، أو امتلت البطارية، أو انلغت بعد ما شحن)، والفلوس تتسوّى، وبعدها بس يطلع زر التقييم:

```
session over  ─►  money settled  ─►  IsSettled = true

CanBeRated = IsSettled && UsedMinutes > 0
   │
   ├─ EV Driver:  My bookings  ─►  "Rate this station"
   │     POST /api/bookings/{id}/rating        ─►  Rating(Target = Station)
   │
   └─ Owner:      Rate drivers ─►  "Rate the driver"
         POST /api/owner/sessions/{id}/rating  ─►  Rating(Target = Driver)
```

- حجز **ما شحن فيه شي** (انلغى قبل، أو ما حد شبك) `UsedMinutes = 0` ← ما ينقيّم أبداً.
- المتوسطات تطلع في: صفحة المحطة (للكل)، بروفايل السائق، صفحة My station status، وجنب اسم السائق في Rate drivers.

---

## 15. العمال الثلاثة

ثلاث مهام تشتغل في الخلفية طول ما الـ API شغّال. كلها في `VoltHubAPI/Services/` وترث من `PeriodicWorker`، وكل وحدة تنادي خدمة في Application:

| العامل (VoltHubAPI) | كل | ينادي (Application) | يسوي |
|---|---|---|---|
| `KeypadCodeWorker` | 5 ثواني | `KeypadCodeService` | يرسل للبورد رمز الحجز الشغّال على كل لمبة |
| `ChargingMeterWorker` | ثانيتين | `ChargingMeterService` | يقرأ الشحن من البورد ويحفظ الثواني |
| `BookingSettlementWorker` | 30 ثانية | `BookingService` | يقفل الحجوزات اللي خلص وقتها ويوزّع الفلوس |

**`PeriodicWorker` — القالب المشترك:**

```csharp
await Task.Delay(WarmUp);                          // انتظر الـ Seeder يخلص
while (!stoppingToken.IsCancellationRequested)
{
    try {
        using var scope = _scopes.CreateScope();   // اتصال جديد بقاعدة البيانات كل دورة
        await RunPassAsync(scope.ServiceProvider, stoppingToken);
    }
    catch (Exception e) {
        _logger.LogError(e, ...);                  // دورة فاشلة تتسجّل، والعامل يكمل
    }
    await Task.Delay(Interval);
}
```

**كيف يوصل الرمز للبورد:** كل 5 ثواني يرسل حالة كل اللمبات:

```
POST http://<board>/codes
Bay+1=482913&Bay+2=&Bay+3=
```

`Bay 1 = 482913` يعني فيه حجز شغّال على Bay 1 وهذا رمزه، و`Bay 2` فاضي يعني ما في حجز. علامة `+` هي المسافة بترميز الفورم، والبورد يرجّعها مسافة. **رمز ما وصل البورد = رمز غلط** — لو البورد مو على الشبكة بيقول "Wrong Code" حتى لو الرمز صحيح.

---

## 16. تشغيل المشروع

**المتطلبات:** .NET 8 SDK · SQL Server محلي · Visual Studio 2022. المشاريع على **net8.0** عن قصد — VS 2022 ما يفتح net10.0.

**التشغيل:**

```bash
dotnet run --project VoltHubAPI
```

أو **F5** من Visual Studio. بعدها افتح `http://localhost:5285/swagger`.

**أول تشغيل يسوي لحاله:**

1. ينشئ قاعدة البيانات ويطبّق كل الـ migrations
2. يزرع كل الصلاحيات من `Permissions.cs`
3. ينشئ الأدوار الثلاثة وصلاحياتها
4. ينشئ أول أدمن من `Seed:AdminUserName` و `Seed:AdminPassword`
5. يربط لمبات البورد بمنافذ "Arduino Demo"
6. لو `Seed:DemoData = true` — ينشئ السائقين التجريبيين ويملأ الأيام الفاضية بحجوزات تحرّك فلوس فعلية

**الإعدادات المهمة في `appsettings.json`:**

```json
"ConnectionStrings": { "VoltHubConnection": "Server=localhost;Database=VoltHub;..." },
"Jwt":   { "Key": "...32 حرف على الأقل...", "AccessTokenMinutes": 60 },
"Esp32": { "BaseUrl": "auto", "BoardLastNumber": 200, "TimeoutSeconds": 5 },
"Seed":  { "AdminUserName": "admin", "AdminPassword": "..." }
```

**من جوال حقيقي (وايرلس):** الجوال واللابتوب والبورد لازم على **نفس الشبكة**. الجوال يطلب `http://<عنوان اللابتوب>:5285`، والـ API يكلّم البورد.
والجوال يلقى عنوان اللابتوب بنفسه: يدق على `GET /api/health` في كل عناوين الواي فاي، زي ما الـ API يدق على `/status` حق البورد.
عشان كذا الـ API يسمع على كل العناوين (`Kestrel` في `appsettings.Development.json`)، وفي جدار حماية ويندوز قاعدة
`VoltHub API (port 5285)` تسمح للأجهزة اللي على نفس الشبكة بس (`LocalSubnet`). عنوان اللابتوب يطلع من `ipconfig`.
وقاعدتين **Block** لـ `VoltHubAPI.exe` على الشبكات العامة (Public) انطفت، لأن الـ Block يغلب أي Allow في ويندوز.

> ⚠️ **فخ يتكرر:** Visual Studio يمسك المنفذ **5285** ويقفل ملفات الـ DLL. قبل `dotnet build` من الطرفية أوقفه:
> `Get-Process VoltHubAPI | Stop-Process -Force`

---

## 17. أسئلة متوقعة

**س: ليش قسّمت المشروع لأربع طبقات بدل مشروع واحد؟**

كل طبقة لها وظيفة وحدة: `Domain` القواعد، `Application` الخطوات، `Infrastructure` التنفيذ الفعلي، `VoltHubAPI` الباب. القواعد المهمة معزولة بدون أي اعتماد على قاعدة بيانات أو HTTP، فأقدر أختبرها لحالها. ولو غيّرت SQL Server، أغيّر `Infrastructure` بس.

**س: وش الفرق بين Domain و Application؟**

`Domain` تقول **وش القاعدة** (الحجز ما ينلغى بعد ما يخلص، السعر = الطاقة × سعر الكيلوواط). `Application` تقول **وش الخطوات** (تأكد من المستخدم ← جيب المنفذ ← افحص التداخل ← احسب السعر ← اخصم ← احفظ). الخطوات تستخدم القواعد.

**س: ليش الواجهة في Application والتنفيذ في Infrastructure؟**

عشان `Application` ما تعتمد على EF Core. هي تكتب "وش أبغى" (`IBookingRepository`)، و`Infrastructure` تكتب "كيف" (`BookingRepository`). هذا اسمه *Dependency Inversion*.

**س: ليش الـ Controllers فاضية كذا؟**

المتحكم مسؤول عن HTTP بس. المنطق في `Application` عشان أقدر أستخدمه من مكان ثاني — مثلاً العمال في الخلفية ينادون نفس الخدمات بدون أي طلب HTTP.

**س: ليش الصلاحيات في التوكن مو في قاعدة البيانات؟**

للسرعة — التحقق ما يكلّف استعلام. والعيب: تغيير الصلاحيات ما يسري إلا بعد ما ينتهي التوكن (ساعة).

**س: كيف تمنع سائقين يحجزون نفس المنفذ بنفس الوقت؟**

`HasOverlapAsync` يفحص قبل الحفظ، والتطبيق أصلاً ما يعرض وقت محجوز. والفحصين مستقلين — الـ API ما يثق بالتطبيق ويفحص مرة ثانية.

**س: كيف تضمن إن محد يقيّم وهو ما شحن؟**

القاعدة في مكان واحد: `Booking.CanBeRated` = الجلسة اتسوّت (`IsSettled`) **و** فيها دقائق شحن (`UsedMinutes > 0`). و `Booking.Rate()` يرمي خطأ لو ما تحققت. التطبيق يعرض الزر بس لما الـ API يقول `canRate = true`، وحتى لو أحد تجاوز التطبيق وأرسل من Swagger، الـ Domain يرفض بـ 400. وتقييم ثاني لنفس الجلسة يرفضه الـ API بـ 409، وقاعدة البيانات نفسها فيها فهرس فريد على (`BookingId`, `Target`).

**س: وش يصير لو انقطعت الكهرباء وقت الحجز؟**

كل شي في `SaveChanges` واحد = معاملة وحدة. إما يصير كله أو ما يصير ولا شي.

**س: وش يصير لو انطفى البورد؟**

الـ API يكمل عادي. `Esp32DeviceClient` يرجّع `Reachable = false` بدل ما يرمي خطأ، والعدّاد يوقف وما يحسب على السائق شي. والرموز ترجع للبورد أول ما يرجع.

**س: كيف يعرف الـ API عنوان البورد؟ ما نكتبه في أي مكان؟**

لا، ما نكتبه. الاثنين يمشون على نفس القاعدة: **رقم الراوتر، وآخر رقم فيه 200**.
وإذا الشبكة صغيرة ما فيها رقم 200 (هوتسبوت الآيفون: من `172.20.10.1` لين `172.20.10.14` بس، والقناع `255.255.255.240`)،
ياخذ البورد **آخر عنوان في الشبكة**: `172.20.10.14`. الأردوينو يحسبه في `boardAddressFor()`، والـ API في `Esp32BoardFinder.BoardAddressFor()`.

- البورد (`useStaticAddress()` في الأردوينو): يدخل الواي فاي، يشوف رقم الراوتر (مثلاً `10.113.111.248`)، وياخذ `10.113.111.200`.
- الـ API (`Esp32BoardFinder`): يشوف رقم الراوتر من شبكة الجهاز نفسه، يحسب نفس الـ `.200`، ويدق على `/status` يتأكد إن البورد يرد.

لو الهوتسبوت تغيّرت شبكته، البورد يطلع ويرجع على `.200` الجديد، والـ API أول ما يفشل له طلب يدوّر من جديد ويلقاه — بدون ما تغيّر شي ولا تعيد التشغيل. في الـ log تشوف `Found the ESP32 board at ...`.

ولو تبي عنوان ثابت لأي سبب، اكتبه بدل `auto` في `Esp32:BaseUrl` (مثلاً `http://10.113.111.200`)، والـ API يستخدمه زي ما هو.

---

> **آخر نصيحة:** أفضل طريقة تفهم الطبقات هي إنك تتبع **رابط واحد** من أوله لآخره بـ breakpoints: `BookingsController` ← `BookingService` ← `BookingRepository` ← `Booking`. خذ `POST /api/bookings` (القسم 9) — بعدها كل الباقي نفس النمط.
