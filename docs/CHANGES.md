# سجل التغييرات

المقارنة في هذا الملف مع الـ tag `baseline`، وهو النظام الموجود قبل التطوير.

## Phase 1: البحث (Maintenance) - `v1.1-search`

### قبل

- أيقونة بحث ظاهرة في شاشة Notes، لكن الضغط عليها ما يدير شي، لأن `NotesViewBody` ما يمررش `onPressed`.
- ما فيش أي كود بحث في `NotesCubit`.
- الشاشة ما فيهاش رسالة لما ما فيش ملاحظات.

### بعد

- حقل بحث ظاهر ديما تحت عنوان `Notes`.
- النتائج تتفلتر مع كل حرف، حسب العنوان والمحتوى، من غير فرق بين الحروف الكبيرة والصغيرة.
- البحث بالعربي يوحّد `أ / إ / آ / ا` و`ة / ه` و`ى / ي`، من غير تغيير النص المخزن.
- زر ✕ يمسح البحث ويرجّع كل الملاحظات.
- رسالة `No notes found` لما ما فيش نتيجة، و`No notes yet` لما ما فيش ملاحظات.
- البحث يقعد شغّال بعد إضافة أو تعديل أو حذف ملاحظة.
- الشاشة تصغر لما يتفتح الكيبورد، فما يغطيش النتائج في الوضع الطولي.

### الملفات

| الملف | التغيير |
|---|---|
| `lib/helpers/normalize_search_text.dart` | جديد: توحيد النص قبل المقارنة |
| `lib/views/widgets/notes_search_field.dart` | جديد: حقل البحث وزر ✕ |
| `lib/cubits/notes_cubit/notes_cubit.dart` | إضافة `searchText` و`searchNotes()` و`filteredNotes` |
| `lib/views/widgets/notes_view_body.dart` | العنوان وحقل البحث بدل `CustomAppBar` والأيقونة |
| `lib/views/widgets/notes_list_view.dart` | عرض `filteredNotes` والرسالتين |
| `lib/views/notes_view.dart` | حذف `resizeToAvoidBottomInset: false` |
| `test/normalize_search_text_test.dart` | جديد: 5 اختبارات |
| `test/notes_search_test.dart` | جديد: 10 اختبارات |

ما انضاف أي package، وما تغيّر شكل الداتا في Hive.

### الفائدة للنظام

- الوصول للملاحظة أسرع، خصوصاً لما يزيد عدد الملاحظات.
- زر كان ظاهر ومش خدّام، وتوّا مكانه وظيفة كاملة.
- كتابة الهمزة أو التاء المربوطة بطريقة مختلفة ما تمنعش لقاء الملاحظة.
- منطق البحث في `NotesCubit`، فينفع يتجرب باختبارات من غير شاشة.

### حدود معروفة

- في الوضع العرضي (landscape) والكيبورد مفتوح، المساحة الباقية ما تكفيش لعرض النتائج، وممكن يصير overflow. لازم يتسكر الكيبورد باش تظهر. **انحلت في Phase 2، الخطوة 3.**

## Phase 2: الـ themes وشاشة الكتابة والـ grid - `v1.2-themes`

### الخطوة 1: الـ model وقائمة الـ themes

**قبل:** `NoteModel` فيه 3 حقول في Hive (`title` و`subTitle` و`date`)، وكل الملاحظات بلون واحد.

**بعد:**

- حقل جديد `themeId` في index 4، وقيمته العادية `default`. الملاحظات المحفوظة من قبل تفتح عادي.
- قائمة وحدة فيها 13 theme: واحد default، و6 صور، و6 gradients.
- شكل الشاشات ما تغيّرش في هذي الخطوة.

| الملف | التغيير |
|---|---|
| `lib/models/note_theme.dart` | جديد: `NoteTheme` و`kNoteThemes` و`getNoteTheme()` |
| `lib/models/note_model.dart` | إضافة `themeId` |
| `lib/models/note_model.g.dart` | تولّد من جديد بـ `build_runner` |
| `pubspec.yaml` | تعريف `assets/themes/` |
| `assets/themes/` | جديد: 6 صور |
| `test/note_theme_test.dart` | جديد: 6 اختبارات |

**الفائدة:** كل ملاحظة تقدر تحفظ شكلها، من غير ما تضيع الداتا القديمة.

### الخطوة 2: شاشة الكتابة والـ theme picker

**قبل:**

- الإضافة في bottom sheet صغير، والتعديل في شاشة ثانية.
- النص القديم يظهر كـ hint ويختفي مع الكتابة، وما ينفعش تتفضّى ملاحظة من محتواها.
- الحذف يصير طول من غير تأكيد.
- `AddNoteCubit` يضيف، والـ widgets تعدّل وتحذف من Hive مباشرة.

**بعد:**

- شاشة وحدة كاملة، `NoteEditorView`، للإضافة والتعديل، والنص القديم يتعدّل مباشرة.
- اختيار theme من 13، ويتغير طول، ويتخزن مع الملاحظة عند الضغط على ✓.
- تاريخ الملاحظة وعدد حروف المحتوى تحت العنوان.
- تأكيد قبل الحذف، وقبل الخروج من غير حفظ.
- الإضافة والتعديل والحذف كلهم في `NotesCubit`، ولو فشل الحفظ تظهر رسالة والنص ما يضيعش.
- اتجاه الكتابة يتبع لغة النص، وزر `+` بلون `kPrimaryColor`.

| الملف | التغيير |
|---|---|
| `lib/views/note_editor_view.dart` | جديد: شاشة الإضافة والتعديل |
| `lib/views/widgets/note_theme_background.dart` | جديد: يرسم خلفية الـ theme |
| `lib/views/widgets/theme_picker.dart` | جديد: شريط اختيار الـ theme |
| `lib/views/widgets/confirm_dialog.dart` | جديد: dialog التأكيد |
| `lib/helpers/text_direction.dart` | جديد: اتجاه النص |
| `lib/cubits/notes_cubit/notes_cubit.dart` | إضافة `addNote` و`updateNote` و`deleteNote` |
| `lib/views/notes_view.dart` | زر `+` يفتح الـ editor، وأيقونات status bar فاتحة |
| `lib/views/widgets/note_item.dart` | يفتح الـ editor، ويحذف بتأكيد عن طريق الـ Cubit |
| `lib/views/widgets/notes_search_field.dart` | يستعمل دالة اتجاه النص المشتركة |
| `test/note_editor_test.dart` | جديد: 16 اختبار |
| `test/widget_test.dart` | اختبار زر `+` يتبع الشاشة الجديدة |

**انحذف:** مجلد `add_note_cubit`، و`edit_note_view.dart`، و`add_note_bottom_sheet.dart`، و`add_note_form.dart`، و`edit_view_body.dart`، و`custom_text_field.dart`، و`custom_button.dart`، و`custom_app_bar.dart`، و`custom_icon.dart`.

**الفائدة:** مساحة كتابة أكبر، وما يضيعش نص بالغلط، ومكان واحد في الكود لكل عمليات الملاحظات.

### الخطوة 3: grid الملاحظات

**قبل:**

- list بعمود واحد، وكل الكروت زرقاء، والأقدم أولاً.
- زر حذف ظاهر على كل كرت.
- العنوان والبحث ثابتين فوق، فما يقعدش مكان للنتائج والتليفون بالعرض والكيبورد مفتوح.

**بعد:**

- grid بعمودين، والأحدث أولاً، والملاحظة المعدّلة تقعد في مكانها.
- كل كرت بخلفية الـ theme متاع ملاحظته، ونصه بلون واضح عليها.
- ملاحظة من غير محتوى تعرض `No text`.
- الحذف بالضغط المطوّل، مع تأكيد.
- العنوان والبحث ينزلوا مع الملاحظات، فممكن الوصول للنتائج في الوضع العرضي.
- الكيبورد ما عادش يتفتح وحده بعد الرجوع من ملاحظة انفتحت من نتائج البحث.
- شريط النظام السفلي ياخذ لون الـ theme داخل الـ editor، ويرجع أسود في الشاشة الرئيسية.

| الملف | التغيير |
|---|---|
| `lib/views/widgets/notes_grid_view.dart` | كان `notes_list_view.dart`: grid بدل list |
| `lib/views/widgets/note_item.dart` | كرت جديد بخلفية الـ theme |
| `lib/views/widgets/notes_view_body.dart` | `CustomScrollView` بدل `Column` |
| `lib/cubits/notes_cubit/notes_cubit.dart` | الأحدث أولاً |
| `lib/views/widgets/notes_search_field.dart` | إصلاح رجوع الكيبورد |
| `lib/views/note_editor_view.dart` و`theme_picker.dart` | لون شريط النظام السفلي |
| `lib/constants.dart` | حذف `kNoteColor` |
| `test/notes_grid_test.dart` | جديد: 7 اختبارات |
| `test/notes_search_test.dart` و`note_editor_test.dart` | يتبعوا الترتيب والكرت الجديد |

**الفائدة:** ملاحظات أكثر في الشاشة الوحدة، وكل ملاحظة تتعرف من شكلها، والأحدث قدام المستخدم طول.

## Phase 3: المهام والـ subtasks - `v1.3-tasks`

### الخطوة 1: الـ models و`TasksCubit`

**قبل:** التطبيق فيه ملاحظات بس، وbox واحد في Hive.

**بعد:**

- `TaskModel` و`SubTaskModel` في box جديد، `tasks_box`. الـ subtasks يتخزنوا داخل مهمتهم.
- `TasksCubit` فيه كل عمليات المهام وقواعد الإكمال.
- شكل الشاشات ما تغيّرش في هذي الخطوة.

| الملف | التغيير |
|---|---|
| `lib/models/task_model.dart` و`task_model.g.dart` | جديد: المهمة (typeId 1) |
| `lib/models/sub_task_model.dart` و`sub_task_model.g.dart` | جديد: الـ subtask (typeId 2) |
| `lib/cubits/tasks_cubit/` | جديد: `TasksCubit` والـ states |
| `lib/constants.dart` | إضافة `kTasksBox` |
| `lib/main.dart` | تسجيل الـ adapters وفتح `tasks_box` |
| `test/tasks_cubit_test.dart` | جديد: 14 اختبار |

**الفائدة:** أساس ميزة المهام جاهز ومجرّب قبل بناء الشاشة، وداتا الملاحظات ما تأثرتش.

### الخطوة 2: الشريط السفلي وشاشة المهام

**قبل:** التطبيق فيه شاشة رئيسية وحدة للملاحظات، والمهام موجودة في الكود بس.

**بعد:**

- شريط سفلي فيه Notes وTasks. التنقل بينهم يحافظ على البحث ومكان الـ scroll والكروت المفتوحة.
- شاشة المهام: المهام النشطة فوق، وقسم `Completed` تحتها يتفتح ويتسكر.
- كرت المهمة فيه checkbox وعدّاد للـ subtasks (مثلاً `1 / 4`) وسهم يعرضهم.
- المهمة تنتقل لـ `Completed` وحدها لما يكمل آخر subtask.
- الحذف بالضغط المطوّل، مع تأكيد.
- إضافة المهام وتعديلها من التطبيق يجوا في الخطوة 3.

| الملف | التغيير |
|---|---|
| `lib/views/home_view.dart` | كان `notes_view.dart`: الشريط السفلي و`IndexedStack` |
| `lib/views/widgets/tasks_view_body.dart` | جديد: شاشة المهام |
| `lib/views/widgets/task_item.dart` | جديد: كرت المهمة |
| `lib/main.dart` | `MultiBlocProvider` بدل `BlocProvider` |
| `test/tasks_view_test.dart` | جديد: 10 اختبارات |
| `test/note_editor_test.dart` و`notes_grid_test.dart` و`notes_search_test.dart` و`widget_test.dart` | يفتحوا `tasks_box` ويتبعوا الشاشة الجديدة |
| `docs/screenshots/` | جديد: صور شاشة المهام |

**الفائدة:** الملاحظات والمهام في تطبيق واحد، والتنقل بينهم ما يضيّعش مكان المستخدم.

### الخطوة 3: الـ sheet للإضافة والتعديل

**قبل:**

- المهام تظهر في الشاشة، لكن ما فيش طريقة لإضافتها أو تعديلها من التطبيق.
- كرت المهمة العربية نصه على اليمين والـ checkbox بعيد عنه على اليسار.
- كروت الملاحظات تعرض وسط الصورة، فالأشجار والأمواج والسحاب ما يبانوش.
- حقل البحث والشريط السفلي لونهم مايل للبنفسجي.

**بعد:**

- زر `+` في Tasks يفتح sheet فوق الكيبورد، والضغط على مهمة يفتح نفس الـ sheet للتعديل.
- Enter يزيد subtask والكيبورد يقعد مفتوح، و✕ يحذف السطر.
- الخروج من غير `Done` يسأل `Discard changes?` لو فيه تغيير. السحب لتحت ما يسكّرش الـ sheet.
- مهمة موجودة انمسح كل شي فيها تظهر لها `Task is empty` داخل الـ sheet، والمهمة القديمة تقعد محفوظة.
- كرت المهمة العربية مقلوب: الـ checkbox بجنب النص، والـ subtasks يتبعوا اتجاه مهمتهم.
- كروت الملاحظات تعرض أسفل الصورة، والنص يقعد واضح (التباين 4.5 أو أكثر في كل الصور).
- حقل البحث والشريط السفلي برمادي محايد.

| الملف | التغيير |
|---|---|
| `lib/views/widgets/task_sheet.dart` | جديد: الـ sheet |
| `lib/views/widgets/sub_task_field.dart` | جديد: سطر الـ subtask، و`SubTaskRow` |
| `lib/views/widgets/task_item.dart` | الضغط للتعديل، والكرت العربي المقلوب |
| `lib/views/home_view.dart` | زر `+` في الشاشتين، ولون الشريط السفلي |
| `lib/views/widgets/note_theme_background.dart` و`note_item.dart` | `imageAlignment`، والكرت يستعمل أسفل الصورة |
| `lib/views/widgets/notes_search_field.dart` و`lib/constants.dart` | `kSurfaceColor` |
| `test/task_sheet_test.dart` | جديد: 18 اختبار |
| `test/tasks_view_test.dart` و`notes_grid_test.dart` | يتبعوا الكرت المقلوب وزر `+` ومكان الصورة |
| `docs/screenshots/` | صور محدّثة، ومعاها الشاشة الرئيسية والـ sheet |

**الفائدة:** ميزة المهام كاملة، وكتابة قائمة طويلة تتم من الكيبورد من غير توقف.

## إصلاح صغير بعد Phase 3: ألوان محايدة

**قبل:** خلفية التطبيق والـ dialogs وأزرارها بالألوان الداكنة الافتراضية متاع Flutter، وهي مايلة للبنفسجي.

**بعد:** `ThemeData` واحد للتطبيق كله: خلفية وdialogs برمادي محايد، والأزرار بـ `kPrimaryColor`. مؤشرات تحديد النص داخل الـ editor تاخذ لون نص الـ theme، باش تبان على الـ themes الفاتحة.

| الملف | التغيير |
|---|---|
| `lib/main.dart` | `buildTheme()` |
| `lib/constants.dart` | إضافة `kBackgroundColor` |
| `lib/views/note_editor_view.dart` | لون تحديد النص من الـ theme |
| `test/widget_test.dart` | اختبار جديد للألوان |

**الفائدة:** ألوان التطبيق متناسقة ومن مكان واحد.

## Phase 4: تذكير اختياري للمهمة - `v1.4-reminders`

### الخطوة 1: الـ packages وإعداد Android و`NotificationService`

**قبل:** التطبيق ما يقدرش يبعث إشعارات.

**بعد:**

- 3 packages: `flutter_local_notifications` و`timezone` و`flutter_timezone`.
- `NotificationService` فيه كل كود الإشعارات: التجهيز، طلب الإذن، الجدولة، والإلغاء.
- الموعد دقيق لو Android يسمح، ولو لا يتجدول كموعد غير دقيق.
- خطأ في الإشعارات ما يوقفش التطبيق.
- شكل الشاشات ما تغيّرش، وما يطلب أي إذن، لأن الـ service مازال مش مربوط بالمهام.

| الملف | التغيير |
|---|---|
| `pubspec.yaml` و`pubspec.lock` | الـ 3 packages |
| `lib/services/notification_service.dart` | جديد: كل كود الإشعارات |
| `lib/main.dart` | تجهيز الـ service قبل فتح التطبيق |
| `android/app/build.gradle.kts` | تفعيل desugaring |
| `android/app/src/main/AndroidManifest.xml` | 4 أذونات و2 receivers |
| `android/app/src/main/res/drawable/ic_notification.xml` | جديد: أيقونة الإشعار |
| `android/app/src/main/res/raw/keep.xml` | جديد: يحافظ على الأيقونة في الـ release |
| ملفات `generated_plugin` في `linux` و`macos` و`windows` | Flutter سجّل فيها الـ packages |
| `test/notification_service_test.dart` | جديد: 5 اختبارات |

**الفائدة:** أساس التذكير جاهز ومجرّب قبل ربطه بالمهام، وكله في ملف واحد.

### الخطوة 2: التذكير في `TaskModel` و`TasksCubit`

**قبل:** `NotificationService` موجود، لكن المهام ما تعرفاش.

**بعد:**

- المهمة فيها حقل `reminder` اختياري، والمهام القديمة تفتح وهو `null`.
- بعد كل حفظ، `TasksCubit` يلغي الإشعار القديم، ويجدول واحد جديد لو المهمة نشطة ووقتها في المستقبل.
- الإكمال يلغي الإشعار، ورجوع المهمة نشطة يرجّعه لو الوقت مازال. الحذف يلغيه قبل حذف المهمة.
- المهمة تتحفظ قبل طلب الإذن والجدولة، ومشكلة التذكير تمشي في state بروحها: `TasksReminderProblem`.
- عند فتح التطبيق تتجدول التذكيرات الجاية من جديد.
- شكل الشاشات ما تغيّرش. زر التذكير والرسائل يجوا في الخطوة 3.

| الملف | التغيير |
|---|---|
| `lib/models/task_model.dart` و`task_model.g.dart` | حقل `reminder` |
| `lib/cubits/tasks_cubit/tasks_cubit.dart` | قواعد التذكير |
| `lib/cubits/tasks_cubit/tasks_state.dart` | `TasksReminderProblem` |
| `lib/main.dart` | تمرير الـ service لـ `TasksCubit`، وإعادة الجدولة عند الفتح |
| `test/fake_notification_service.dart` | جديد: service وهمي للاختبارات |
| `test/tasks_cubit_test.dart` | 18 اختبار جديد |
| باقي الاختبارات اللي تفتح `NotesApp` | تمرير الـ service الوهمي |

**الفائدة:** كل قواعد التذكير في مكان واحد، ومجرّبة قبل الواجهة.

### الخطوة 3: التذكير في الواجهة

**قبل:** قواعد التذكير موجودة في `TasksCubit`، لكن ما فيش طريقة لاختيار وقت من التطبيق.

**بعد:**

- زر `Set reminder` في الـ sheet يفتح اختيار التاريخ ثم الوقت، ويعرض الوقت ومعاه ✕ لحذفه.
- الكيبورد تتسكر قبل الـ pickers، والنص المكتوب ما يضيعش.
- وقت فات ما ينقبلش: `Choose a time in the future`. وتذكير من غير نص يعرض `Task is empty`.
- إضافة التذكير أو تغييره أو حذفه يتحسب في `Discard changes?`.
- الكرت يعرض الوقت تحت العنوان، و`Overdue` بلون أحمر لو فات. المهمة المكتملة ما تعرضاش. الكرت العربي مقلوب والوقت يقعد مرتب.
- الرجوع للتطبيق يحدّث `Overdue`.
- لو التذكير ما يقدرش يخدم، تظهر رسالة SnackBar بعد ما يتسكر الـ sheet.
- لون الخطأ في التطبيق صار أفتح، لأن الافتراضي تباينه على الكرت أقل من 4.5.

| الملف | التغيير |
|---|---|
| `lib/views/widgets/reminder_button.dart` | جديد: الزر والـ pickers و✕ |
| `lib/helpers/format_reminder.dart` | جديد: شكل الوقت، مثل `20 Dec, 6:30 PM` |
| `lib/views/widgets/task_sheet.dart` | التذكير في الـ sheet، ومكان رسالة الخطأ |
| `lib/views/widgets/task_item.dart` | الوقت و`Overdue` على الكرت |
| `lib/views/widgets/tasks_view_body.dart` | `AppLifecycleListener` |
| `lib/views/home_view.dart` | `BlocListener` للرسائل |
| `lib/main.dart` | لون الخطأ |
| `test/task_reminder_test.dart` | جديد: 21 اختبار |
| `docs/screenshots/` | 4 صور جديدة للتذكير، وباقي الصور بالخلفية الجديدة |

**الفائدة:** المستخدم يقدر يحط تذكير لأي مهمة، ويوصله حتى والتطبيق مسكّر.

## Phase 5: المراجعة الأخيرة والوثائق - `v1.5-final`

### الخطوة 1: إصلاحات وتنظيف واسم التطبيق

**قبل:**

- لو Hive فشل في حفظ تعديل، الملاحظة أو المهمة تقعد في الذاكرة بالقيم الجديدة، مع إنها مش محفوظة.
- لو مهمة انحذفت أثناء إعادة جدولة التذكيرات عند فتح التطبيق، يصير خطأ وباقي التذكيرات ما تتجدولش.
- 3 packages موجودة ومش مستعملة، والتطبيق يظهر في التليفون باسم `notes_app`.

**بعد:**

- لو الحفظ فشل، القيم القديمة ترجع، فالذاكرة تقعد زي اللي في Hive.
- المهمة المحذوفة تتخطى، وباقي التذكيرات تتجدول عادي.
- انحذفت `font_awesome_flutter` و`modal_progress_hud_nsn` و`cupertino_icons`.
- التطبيق يظهر باسم `Notes`. الـ `applicationId` ما تغيّرش، فالداتا تقعد.
- تنظيف صغير: imports بشكل واحد، `final` بدل `var`، `super.initState()` أول سطر، ووصف التطبيق في `pubspec.yaml`.

| الملف | التغيير |
|---|---|
| `lib/cubits/notes_cubit/notes_cubit.dart` | `updateNote` يرجّع القيم القديمة لو الحفظ فشل |
| `lib/cubits/tasks_cubit/tasks_cubit.dart` | نفس الشي في `updateTask` و`toggleTask` و`toggleSubTask`، وفحص `isInBox` في `rescheduleReminders` |
| `lib/models/note_model.dart` | comment على `subTitle` |
| `lib/views/widgets/notes_view_body.dart` و`tasks_view_body.dart` | ترتيب `initState` والـ imports |
| `lib/main.dart` و`lib/views/widgets/notes_grid_view.dart` | الـ imports |
| `pubspec.yaml` و`pubspec.lock` | حذف 3 packages، والوصف |
| `android/app/src/main/AndroidManifest.xml` | اسم التطبيق |
| `test/notes_cubit_test.dart` | جديد: اختبار واحد |
| `test/tasks_cubit_test.dart` و`test/fake_notification_service.dart` | 4 اختبارات جديدة |

ما تغيّر شكل الداتا في Hive.

**الفائدة:** الشاشة ما تعرضش شي مش محفوظ، والتذكيرات ما توقفش بسبب مهمة محذوفة، والمشروع أنظف.

### الخطوة 2: الصور والوثائق

**قبل:** `README.md` هو النص العادي متاع Flutter، وما فيش صور للبحث والـ editor، ولا مقارنة قبل وبعد.

**بعد:**

- 14 صورة جديدة، منهم صور "قبل" من نسخة `baseline`، وصورتين تعاودوا. المجموع 26، وكلهم بنفس المقاس وببيانات تجريبية.
- تعريف كامل بالمشروع، ونقاط التقرير، و20 سؤال وجواب.
- كود التطبيق ما تغيّرش في هذي الخطوة.

| الملف | التغيير |
|---|---|
| `README.md` | مكتوب من جديد بالإنجليزي |
| `docs/REPORT_NOTES.md` | جديد: نقاط التقرير |
| `docs/QUESTIONS.md` | جديد: 20 سؤال وجواب |
| `docs/screenshots/` | 14 صورة جديدة، و`home_notes` و`notification` محدّثين |

**الفائدة:** أي شخص يقدر يفهم المشروع ويشغّله، والفرق عن `baseline` واضح بالصور.

### تنظيف إضافي للكود

**قبل:** `ThemeData` مكتوب داخل `main.dart`، وشكل الـ checkbox وسؤال `Discard changes?` مكتوبين مرتين، وتنسيق السطور مش موحّد.

**بعد:** كل واحد منهم في مكان واحد، والكود كله منسّق بـ `dart format`. شكل التطبيق وسلوكه والداتا ما تغيّروش.

| الملف | التغيير |
|---|---|
| `lib/app_theme.dart` | جديد: ألوان التطبيق وخطه، وكانت في `main.dart` |
| `lib/views/widgets/task_checkbox.dart` | جديد: checkbox واحد للمهمة والـ subtask |
| `lib/views/widgets/confirm_dialog.dart` | `showDiscardDialog` للـ editor والـ sheet |
| باقي ملفات `lib` و`test` | تنسيق بس |

**الفائدة:** `main.dart` لتشغيل التطبيق بس، وأي تغيير في الشكل يصير في مكان واحد.

### الخطوة 3: الفحص النهائي

- `flutter analyze` من غير مشاكل، و138 اختبار ناجحين، وبناء release نجح.
- نسخة release تجربت على emulator ببيانات تجريبية: حفظ الـ theme، والإكمال والحذف، والتذكير بعد `Force stop`.
- كود التطبيق ما تغيّرش في هذي الخطوة.

| الملف | التغيير |
|---|---|
| `docs/TEST_LIST.md` | جديد: قائمة التجربة اليدوية |
| `docs/REPORT_NOTES.md` و`README.md` | نتائج الفحص، ورابط القائمة |

**الفائدة:** أي شخص يقدر يعاود تجربة التطبيق كله بنفس الخطوات.
