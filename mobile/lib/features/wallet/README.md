# مجلد wallet: شاشة المحفظة

شاشة واحدة يستخدمها **كل الأدوار**. كل شخص يرى محفظته هو فقط، لأن الـ API يعرف صاحب المحفظة من التوكن.

| الدور | من أين يفتحها | العنوان | نموذج الشحن بالبطاقة |
|---|---|---|---|
| EV Driver | "Check my balance" في الرئيسية | My balance | ظاهر |
| EV Driver | زر "Top up" في ملخص الحجز بصفحة المحطة | My balance | ظاهر |
| Station Owner | "Earnings" في الرئيسية | Earnings | مخفي |
| Admin | "Platform wallet" في الرئيسية | Platform wallet | مخفي |

السائق يضيف رصيد بالبطاقة. صاحب المحطة والـ Admin يستقبلون فقط: أرباح الشحن والعمولة.

## الملفات، وترتيب قراءتها

اقرأها بهذا الترتيب: من الشاشة الكاملة إلى القطع الصغيرة.

```
wallet/
├── wallet_page.dart              ١. الشاشة: تحمّل المحفظة وترتّب القطع
└── widgets/
    ├── balance_header.dart       ٢. الجزء الأخضر فوق: الرصيد بخط كبير
    ├── history_row.dart          ٣. سطر واحد في السجل
    ├── top_up_form.dart          ٤. نموذج الشحن بالبطاقة (للسائق فقط)
    ├── card_preview.dart         ٥. رسمة البطاقة فوق النموذج
    ├── quick_amount_chip.dart    ٦. أزرار 3 / 5 / 10
    └── card_input_formatters.dart ٧. تنسيق الأرقام أثناء الكتابة
```

| الملف | مسؤول عن | من يستخدمه |
|---|---|---|
| `wallet_page.dart` | تحميل المحفظة، السحب للتحديث، وترتيب القطع حسب الدور | الرئيسية الثلاث وملخص الحجز (`station/widgets/booking_summary_sheet.dart`) |
| `balance_header.dart` | زر الرجوع، العنوان، والرصيد. يعرض `—.——` قبل وصول الرد | `wallet_page` |
| `history_row.dart` | أيقونة ونص ومبلغ لكل عملية: شحن، حجز، استرداد، عمولة، أرباح | `wallet_page` |
| `top_up_form.dart` | حقول البطاقة، التحقق منها، وإرسال الشحن | `wallet_page` إذا `canTopUp` |
| `card_preview.dart` | رسم البطاقة فقط. لا يحفظ ولا يرسل شيئاً | `top_up_form` |
| `quick_amount_chip.dart` | زر يعبّي مبلغاً جاهزاً في حقل المبلغ | `top_up_form` |
| `card_input_formatters.dart` | يمنع الحروف الخاطئة أثناء الكتابة: رقم البطاقة، التاريخ، المبلغ | `top_up_form` |

## من أين تأتي البيانات

الشاشة لا تتصل بالـ API مباشرة. كل شي يمر عبر `WalletStore`:

```
wallet_page.dart
      │  _wallet.refresh()  /  _wallet.topUp(...)
      ▼
core/wallet_store.dart        يحفظ آخر رد، ويبلّغ الشاشة لما يتغير
      │
      ▼
core/api_client.dart          GET /api/wallet  ·  POST /api/wallet/top-up
      │
      ▼
VoltHub API  ──►  SQL Server  (جدولا Wallets و Payments)
```

وشكل البيانات نفسها، أي الرصيد وصفوف السجل، معرّف في `core/wallet.dart`.

## ماذا يحدث عند الضغط على "Add to wallet"

1. `top_up_form.dart` يتحقق من كل حقل.
2. يستدعي `WalletStore.topUp`، وهذا يتحقق من المبلغ مرة ثانية.
3. `ApiClient` يرسل `POST /api/wallet/top-up`، والـ API يحفظ في SQL Server.
4. الـ API يرجع المحفظة الجديدة، و`WalletStore` يحفظها ويبلّغ المستمعين.
5. `wallet_page.dart` يعيد رسم الرصيد والسجل تلقائياً.

الرقم على الشاشة لا يتغير إلا بعد ما SQL Server يحفظ.

## ملاحظات تساعدك وأنت تقرأ

- **قرش بدل double:** الرصيد في `WalletStore` يُحفظ كعدد صحيح من القروش (1 دينار = 100 قرش). جمع `0.1 + 0.2` كـ double يعطي `0.30000000000000004`.
- **`null` يعني لم يُحمَّل بعد:** الرصيد `null` حتى يرد الـ API، عشان ما يظهر `0.00` ويوحي بأن المحفظة فاضية.
- **البطاقة تجريبية:** لا يُخصم شي من أي بطاقة، وآخر 4 أرقام فقط تُرسل لتسمية السطر في السجل.
- **النصوص من الـ API:** وصف كل عملية، مثل "Refund for booking #9 ... fee kept"، يأتي جاهزاً من الـ API. `history_row.dart` يرسمه فقط.
