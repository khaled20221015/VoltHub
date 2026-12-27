# مجلد profile: صفحة My profile

صفحة واحدة لكل الأدوار. الـ EV Driver والـ Station Owner والـ Admin يفتحونها من "My profile" في صفحتهم الرئيسية.
وأي حساب ما له ولا واحد من الأدوار الثلاثة يوصل لها مباشرة بعد تسجيل الدخول.

## وش تعرض

معلومات الشخص فقط:

| السطر | من وين |
|---|---|
| الاسم الكامل، اسم المستخدم، الإيميل | `SessionUser` (من رد تسجيل الدخول) |
| رقم الجوال | `SessionUser.phoneNumber`، وإذا ما انكتب وقت التسجيل يطلع "Not added" |
| الدور | `SessionUser.roles` |
| Member since | `SessionUser.createdAt` (تاريخ إنشاء الحساب) |

وزر **Sign out** تحت.

**ما تعرض الـ Access token ولا الـ Refresh token.** كانت الصفحة القديمة (`SessionPage`) تعرضهم عشان ينسخوا في Swagger ويشغّلوا اللمبات.
الحين اللمبات ما يشغّلها إلا الـ EV Driver برمز الحجز، فما فيه داعي. واللي يجرّب الـ API من Swagger يسجّل دخول من Swagger نفسه (`POST /api/auth/login`).

## الملفات، وترتيب قراءتها

```
profile/
├── profile_page.dart            ١. الصفحة: تقرأ الجلسة، وزر Sign out
└── widgets/
    ├── profile_header.dart      ٢. أعلى الصفحة: الأحرف الأولى، الاسم، @اسم المستخدم، الدور
    └── profile_details.dart     ٣. كرت المعلومات: سطر لكل معلومة
```

## من وين تجي البيانات

الصفحة ما تطلب شي من الـ API. كل المعلومات جت مع رد تسجيل الدخول:

```
POST /api/auth/login  ──►  data.user (CurrentUserDto في الـ API)
      ▼
ApiClient.instance.session.user  (SessionUser)
      ▼
ProfilePage ─► ProfileHeader + ProfileDetails
```
