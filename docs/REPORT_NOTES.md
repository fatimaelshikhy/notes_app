# نقاط التقرير

كل المقارنات هنا مع الـ tag `baseline`، وهو النظام الموجود قبل التطوير.

## 1. نظرة عامة

`Notes` تطبيق ملاحظات ومهام لـ Android، مبني بـ Flutter. الداتا تتخزن على التليفون، فيخدم من غير إنترنت.

### شن تغيّر في النظام

| | النظام قبل التطوير (`baseline`) | النظام توا |
|---|---|---|
| البحث | أيقونة ما تدير شي | بحث مباشر في العنوان والمحتوى |
| كتابة الملاحظة | bottom sheet للإضافة، وشاشة ثانية للتعديل | شاشة كاملة وحدة للاثنين |
| شكل الملاحظات | list بعمود واحد، وكلها زرقاء | grid بعمودين، و13 theme |
| الحذف | طول، من غير تأكيد | بالضغط المطوّل، مع تأكيد |
| المهام | ما فيش | مهام وsubtasks وتذكير اختياري |
| الاختبارات | 2 | 138 |

### الأدوات

| الأداة | الوظيفة |
|---|---|
| Flutter 3.47.4 وDart | بناء التطبيق |
| `flutter_bloc` (Cubit) | إدارة الـ state |
| `hive` و`hive_flutter` | تخزين الداتا على التليفون |
| `hive_generator` و`build_runner` | توليد الـ adapters |
| `flutter_local_notifications` | جدولة الإشعار وعرضه |
| `timezone` و`flutter_timezone` | وقت التذكير حسب المنطقة الزمنية |
| `intl` | التاريخ واتجاه النص |

### المجلدات

| المجلد | شن فيه |
|---|---|
| `lib/main.dart` | تشغيل التطبيق: Hive والإشعارات والـ Cubits |
| `lib/app_theme.dart` و`lib/constants.dart` | ألوان التطبيق وخطه، وأسماء الـ boxes |
| `lib/models/` | شكل الداتا في Hive، وقائمة الـ themes |
| `lib/cubits/` | `NotesCubit` و`TasksCubit` والـ states |
| `lib/services/` | `NotificationService`، كل كود الإشعارات |
| `lib/helpers/` | دوال صغيرة: نص البحث، اتجاه النص، شكل الوقت |
| `lib/views/` و`lib/views/widgets/` | الشاشات وأجزاؤها |
| `test/` | الاختبارات |

## 2. الـ Hive models

### `NoteModel` (typeId 0)، في `notes_box`

| HiveField | الحقل | النوع | المعنى |
|---|---|---|---|
| 0 | `title` | `String` | العنوان |
| 1 | `subTitle` | `String` | محتوى الملاحظة |
| 2 | `date` | `String` | تاريخ الإنشاء |
| 4 | `themeId` | `String` | الـ theme، والقيمة العادية `default`. **جديد** |

الرقم 3 متروك، وما يتستعملش.

### `TaskModel` (typeId 1)، في `tasks_box`. **جديد**

| HiveField | الحقل | النوع | المعنى |
|---|---|---|---|
| 0 | `title` | `String` | العنوان |
| 1 | `isDone` | `bool` | مكتملة أو لا |
| 2 | `subTasks` | `List<SubTaskModel>` | الـ subtasks |
| 3 | `reminder` | `DateTime?` | وقت التذكير، و`null` يعني ما فيش |

### `SubTaskModel` (typeId 2)، داخل مهمته. **جديد**

| HiveField | الحقل | النوع | المعنى |
|---|---|---|---|
| 0 | `title` | `String` | النص |
| 1 | `isDone` | `bool` | مكتمل أو لا |

## 3. مسار الداتا (data flow)

### عند فتح التطبيق

1. `main()` يفتح الـ boxes ويجهّز `NotificationService`.
2. الشاشة تنادي `fetchAllNotes()` أو `fetchAllTasks()`.
3. الـ Cubit يقرا الـ box ويدير `emit` لـ state جديدة.
4. `BlocBuilder` يبني الشاشة من جديد.

### عند حفظ ملاحظة

1. المستخدم يضغط ✓ في `NoteEditorView`.
2. الشاشة تنادي `addNote` أو `updateNote` في `NotesCubit`.
3. الـ Cubit يحفظ في Hive، ثم ينادي `fetchAllNotes()`.
4. `emit(NotesSuccess())` يوصل لـ `BlocBuilder`، والـ grid يتحدث.
5. الـ method ترجّع `true` والشاشة تتسكر. لو الحفظ فشل ترجّع `false`، وتظهر رسالة والنص يقعد.

### عند البحث

1. كل حرف ينادي `searchNotes(text)`.
2. الـ Cubit يخزن النص في `searchText` ويدير `emit`.
3. الـ grid يقرا `filteredNotes` ويعرض النتائج بس. Hive ما يتغيّرش.

### عند حفظ مهمة بتذكير

1. المستخدم يضغط `Done`.
2. `TasksCubit` يحفظ المهمة في Hive **أولاً**.
3. يلغي الإشعار القديم لو موجود.
4. يطلب الإذن، ثم يجدول الإشعار. الـ `id` متاعه هو الـ key متاع المهمة في Hive.
5. لو فيه مشكلة، `emit(TasksReminderProblem(...))`، و`BlocListener` يعرض الرسالة. المهمة تقعد محفوظة.

## 4. الـ Maintenance: البحث (`v1.1-search`)

**المشكلة:** أيقونة البحث ظاهرة، والضغط عليها ما يدير شي.

| | قبل | بعد |
|---|---|---|
| الشكل | أيقونة بجنب العنوان | حقل بحث ظاهر ديما |
| الوظيفة | ما فيش | نتائج مع كل حرف |
| مكان البحث | - | العنوان والمحتوى |
| العربي | - | `أ إ آ ا` و`ة ه` و`ى ي` زي بعض |
| من غير نتائج | - | `No notes found` |
| مسح البحث | - | زر ✕ |
| الاختبارات | 0 | 15 |

| قبل | بعد |
|---|---|
| <img src="screenshots/before_search.png" width="260"> | <img src="screenshots/after_search.png" width="260"> |

صورة "بعد" من `v1.1-search`، باش يبان تغيير البحث بروحه. شكل البحث في النسخة الأخيرة موجود في `search_results.png`.

### الكود قبل

`notes_view_body.dart`: الأيقونة من غير `onPressed`، فالزر معطّل.

```dart
CustomAppBar(
  title: 'Notes',
  icon: Icons.search,
),
```

### الكود بعد

`notes_search_field.dart`: كل حرف يمشي للـ Cubit.

```dart
TextField(
  controller: controller,
  onChanged: notesCubit.searchNotes,
  ...
)
```

`notes_cubit.dart`: يخزن النص، ويرجّع الملاحظات المطابقة.

```dart
void searchNotes(String text) {
  searchText = text;
  emit(NotesSuccess());
}

List<NoteModel> get filteredNotes {
  final allNotes = notes ?? [];
  final query = normalizeSearchText(searchText);
  if (query.isEmpty) return allNotes;

  return allNotes.where((note) {
    return normalizeSearchText(note.title).contains(query) ||
        normalizeSearchText(note.subTitle).contains(query);
  }).toList();
}
```

**الفائدة:** المستخدم يلقى ملاحظته بسرعة، حتى لو كتب الهمزة بطريقة مختلفة. والزر اللي ما كانش يخدم ولّى وظيفة كاملة.

## 5. الميزة 1: الـ themes وشاشة الكتابة (`v1.2-themes`)

**شن تدير:**

- شاشة كاملة لإضافة الملاحظة وتعديلها، والنص القديم يتعدّل مباشرة.
- كل ملاحظة لها theme من 13: واحد default، و6 صور، و6 gradients.
- الملاحظات في grid بعمودين، والأحدث أولاً.
- `Discard changes?` قبل الخروج من غير حفظ، وتأكيد قبل الحذف.

**كيف تخدم:**

1. الضغط على شريط الـ themes يغيّر `theme` داخل الـ editor بـ `setState`، فالخلفية تتبدل طول.
2. عند ✓، الـ Cubit يحفظ `themeId` بس مع الملاحظة، مش الصورة.
3. الكرت ينادي `getNoteTheme(themeId)`، ويلقى الخلفية ولون النص.
4. ملاحظة محفوظة قبل الميزة ما فيهاش `themeId`، فتاخذ `default`.

| الملف | وظيفته |
|---|---|
| `lib/models/note_theme.dart` | قائمة الـ themes |
| `lib/views/note_editor_view.dart` | شاشة الكتابة |
| `lib/views/widgets/theme_picker.dart` | شريط الاختيار |
| `lib/views/widgets/note_theme_background.dart` | يرسم الخلفية |
| `lib/views/widgets/notes_grid_view.dart` و`note_item.dart` | الـ grid والكرت |
| `lib/cubits/notes_cubit/notes_cubit.dart` | الإضافة والتعديل والحذف |

**التعديل قبل وبعد:** قبل، النص القديم يظهر كـ hint ويختفي أول ما تبدا الكتابة. توا هو نص عادي يتعدّل.

| قبل | بعد |
|---|---|
| <img src="screenshots/before_edit.png" width="260"> | <img src="screenshots/after_edit.png" width="260"> |

**الفائدة للمستخدم:** مساحة كتابة أكبر، وكل ملاحظة تتعرف من شكلها، والنص ما يضيعش بضغطة غلط.

## 6. الميزة 2: المهام والتذكير (`v1.3-tasks` و`v1.4-reminders`)

**شن تدير:**

- شاشة `Tasks` بجنب `Notes`، والتنقل من شريط سفلي.
- مهمة فيها subtasks، وعدّاد مثل `2 / 4`، وقسم `Completed`.
- تذكير اختياري يوصل حتى والتطبيق مسكّر.
- `Overdue` بلون أحمر لو وقت التذكير فات.

**كيف تخدم:**

1. زر `+` يفتح الـ sheet. Enter يزيد subtask جديد.
2. `Done` ينادي `addTask` أو `updateTask` في `TasksCubit`.
3. إكمال المهمة يكمّل كل الـ subtasks، وإكمال آخر subtask يكمّل المهمة.
4. بعد كل حفظ، الـ Cubit يلغي الإشعار القديم، ويجدول جديد لو المهمة نشطة ووقتها مازال.
5. إكمال المهمة أو حذفها يلغي الإشعار.
6. لو الإذن مرفوض، المهمة تتحفظ وتظهر رسالة.

| الملف | وظيفته |
|---|---|
| `lib/models/task_model.dart` و`sub_task_model.dart` | شكل الداتا |
| `lib/cubits/tasks_cubit/tasks_cubit.dart` | قواعد الإكمال والتذكير |
| `lib/services/notification_service.dart` | الإذن والجدولة والإلغاء |
| `lib/views/home_view.dart` | الشريط السفلي ورسائل التذكير |
| `lib/views/widgets/tasks_view_body.dart` و`task_item.dart` | الشاشة والكرت |
| `lib/views/widgets/task_sheet.dart` و`sub_task_field.dart` | الإضافة والتعديل |
| `lib/views/widgets/reminder_button.dart` | اختيار التاريخ والوقت |

**الفائدة للمستخدم:** ملاحظاته ومهامه في تطبيق واحد، والمهمة الكبيرة تتقسم لخطوات، والتذكير يخليه ما ينساش.

## 7. مشاكل صارت وحلولها

| المشكلة | السبب | الحل |
|---|---|---|
| والتليفون بالعرض، ما يقعدش مكان لنتائج البحث | العنوان وحقل البحث ثابتين فوق | `CustomScrollView`، فكل شي ينزل مع بعض |
| الكيبورد يتفتح وحده بعد الرجوع من ملاحظة | حقل البحث يرجع ياخذ الـ focus | `FocusManager.instance.primaryFocus?.unfocus()` |
| نسخة release توقف على شاشة البداية (انكشفت في نسخة تجربة) | أداة التقليص حذفت أيقونة الإشعار | ملف `keep.xml` يحافظ عليها |
| من غير إذن، الجدولة تنجح والإشعار ما يظهرش | Android ما يرجّعش خطأ | نفحصوا نتيجة الإذن بروحها ونعرضوا رسالة |
| مهمة جديدة ممكن تاخذ key مهمة محذوفة | Hive يعاود يستعمل الـ key | نلغوا الإشعار قبل حذف المهمة |
| تعديل ما انحفظش يقعد ظاهر كأنه محفوظ | الـ object يتغيّر في الذاكرة قبل `save()` | القيم القديمة ترجع لو الحفظ فشل |
| مهمة محذوفة توقف إعادة جدولة الباقي | الـ key يولّي `null` بعد الحذف | فحص `task.isInBox` قبل الجدولة |

## 8. الاختبارات

**138 اختبار**، وكلهم ناجحين. `flutter analyze` ما فيه أي مشكلة. قبل التطوير كانوا 2.

| الموضوع | الملفات | العدد |
|---|---|---|
| البحث | `normalize_search_text_test`، `notes_search_test` | 15 |
| الـ themes والـ editor والـ grid | `note_theme_test`، `note_editor_test`، `notes_grid_test` | 29 |
| حفظ الملاحظات | `notes_cubit_test` | 1 |
| قواعد المهام والتذكير | `tasks_cubit_test` | 36 |
| شاشة المهام والـ sheet والتذكير | `tasks_view_test`، `task_sheet_test`، `task_reminder_test` | 49 |
| خدمة الإشعارات | `notification_service_test` | 5 |
| التطبيق ككل | `widget_test` | 3 |

القائمة اليدوية الكاملة في `docs/TEST_LIST.md`.

### تجارب على emulator (Android 13)

- الإشعار وصل والتطبيق مسحوب من Recents، في debug وrelease.
- رفض الإذن: المهمة انحفظت، والرسالة ظهرت.
- إكمال المهمة لغى التذكير، ورجوعها نشطة رجّعه، وحذفها لغاه.
- بعد `Force stop`، التذكيرات رجعت عند فتح التطبيق.
- الـ theme قعد محفوظ بعد تسكير التطبيق وفتحه.
- التذكير رجع بعد restart. هذي تجربت في نسخة تجربة قبل ربط التذكير بالمهام.

## 9. حدود معروفة

- التذكير يخدم على Android بس.
- ما تجربش على Android 12، ولا Android 14 وأحدث، ولا تليفون حقيقي.
- `Force stop` يمسح المواعيد، وترجع عند فتح التطبيق.
- لو Android ما سمحش بموعد دقيق، التذكير ممكن يتأخر.
- الوقت ديما `AM/PM`، حتى لو التليفون على 24 ساعة.
- تذكير على مهمة مكتملة يتحفظ، لكن ما يخدمش لين المهمة ترجع نشطة.
- لو الشاشة مفتوحة والوقت فات، `Overdue` تظهر مع أول تحديث للشاشة.
- شاشة بيضاء تظهر لحظة قبل فتح التطبيق لو التليفون على الوضع الفاتح.
- الداتا على التليفون بس، وما فيش backup داخل التطبيق.

## 10. أفكار للمستقبل

هذي أفكار بس، **ومش منفذة**:

- البحث في المهام.
- ترتيب المهام حسب وقت التذكير.
- تصدير الملاحظات والمهام لملف واسترجاعهم.
- عرض الوقت حسب إعداد التليفون، 12 أو 24 ساعة.
- شاشة بداية داكنة وأيقونة خاصة بالتطبيق.
- تجربة التذكير على إصدارات Android ثانية وعلى تليفون حقيقي.

## 11. الصور

كل الصور في `docs/screenshots/`، وبنفس المقاس (1080x2400). البيانات فيها تجريبية.

| القسم | الصور |
|---|---|
| نظرة عامة | `home_notes`، `home_tasks` |
| البحث، قبل وبعد | `before_search`، `after_search` |
| البحث في النسخة الأخيرة | `search_results`، `search_no_results` |
| التعديل، قبل وبعد | `before_edit`، `after_edit` |
| الـ themes والـ editor | `theme_picker`، `editor_dark_theme`، `discard_changes` |
| شاشة المهام | `tasks_empty`، `tasks_collapsed`، `tasks_expanded`، `tasks_arabic`، `tasks_arabic_completed` |
| الـ sheet | `task_sheet`، `task_sheet_arabic`، `task_sheet_reminder` |
| التذكير | `date_picker`، `time_picker`، `task_card_reminder`، `task_card_overdue`، `notification` |
| إذن الإشعارات | `permission_request`، `permission_denied` |
