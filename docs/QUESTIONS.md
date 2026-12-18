# 20 سؤال للمناقشة

الأجوبة قصيرة. تحت كل جواب مكانه في الكود.

## Cubit

### 1. شن هو الـ Cubit، وعلاش استعملناه؟

كلاس يمسك الـ state ومنطق التطبيق بعيد عن الشاشة. الشاشة تنادي method، والـ Cubit يخدم ويبعث state جديدة. هكي الكود مرتب، والمنطق يتجرب من غير شاشة.

المكان: `NotesCubit` و`TasksCubit`

### 2. شن تدير `emit`؟

تبعث state جديدة لكل من يسمع في الـ Cubit. `BlocBuilder` يسمعها، ويبني الشاشة من جديد.

المكان: `fetchAllNotes()` في `notes_cubit.dart`

### 3. شن الفرق بين Cubit وBloc؟

في الـ Cubit ننادوا method مباشرة، مثل `addNote()`. في الـ Bloc نبعثوا event، والـ Bloc يحوّله لـ state. التطبيق صغير، فالـ Cubit يكفي وأسهل.

### 4. شن الفرق بين `BlocBuilder` و`BlocListener`؟

`BlocBuilder` يبني widget، مثل الـ grid. `BlocListener` يدير حاجة مرة وحدة من غير بناء، مثل رسالة التذكير.

المكان: `notes_grid_view.dart` و`home_view.dart`

### 5. شن هي الـ states في التطبيق؟

الملاحظات: `NotesInitial` و`NotesSuccess`. المهام: `TasksInitial` و`TasksSuccess` و`TasksReminderProblem`. الأخيرة فيها رسالة، وتعني المهمة انحفظت لكن التذكير مش حيخدم.

المكان: `notes_state.dart` و`tasks_state.dart`

### 6. وين القائمة، لو `NotesSuccess` فاضية؟

القائمة في متغير `notes` داخل الـ Cubit. `NotesSuccess` معناها بس "الداتا تحدّثت، اقرا من جديد". لهذا تنبعث بعد الحفظ وبعد كل حرف في البحث.

المكان: `notes_cubit.dart`

### 7. لو بعثنا `NotesSuccess` مرتين، الشاشة تتحدث في الثانية؟

إي. الـ Cubit يتجاهل state لو تساوي اللي قبلها. وحني كل مرة نديروا object جديد، والـ object الجديد ما يساويش القديم.

المكان: اختبار `every search emits a new state`

### 8. كيف الشاشات توصل للـ Cubit؟

`MultiBlocProvider` في `main.dart` يحط الـ Cubits فوق التطبيق كله. أي شاشة تحته توصل لهم بـ `BlocProvider.of<NotesCubit>(context)`.

المكان: `NotesApp` في `main.dart`

## Hive

### 9. شن هو Hive، وعلاش استعملناه؟

قاعدة بيانات محلية تخزن objects على التليفون من غير SQL. سريعة وبسيطة، وتخدم من غير إنترنت. والداتا هنا بسيطة، فما نحتاجوش جداول وعلاقات.

### 10. شن هو الـ box؟

مكان التخزين، زي صندوق فيه كل عنصر بـ key. عندنا `notes_box` للملاحظات و`tasks_box` للمهام. نفتحوهم مرة وحدة في `main()`، وبعدها القراية طول.

المكان: `constants.dart` و`main.dart`

### 11. شن فايدة الـ TypeAdapter؟

Hive ما يعرفش `NoteModel` من روحه. الـ adapter يقول له كيف يكتب الـ object وكيف يقراه. نولّدوه بـ `build_runner`، ونسجّلوه قبل فتح الـ box.

المكان: `note_model.g.dart`

### 12. شن الفرق بين `typeId` و`HiveField`؟

`typeId` رقم الـ model كله: 0 للملاحظة، و1 للمهمة، و2 للـ subtask. `HiveField` رقم كل حقل داخله. Hive يخزن الأرقام، مش الأسماء، فما ينفعش نبدلوهم بعد ما تتخزن داتا. ولهذا الرقم 3 في `NoteModel` متروك: نسخة سابقة من الـ model استعملته.

المكان: مجلد `models`

### 13. زدتوا `themeId` و`reminder`. شن صار للداتا القديمة؟

قعدت تخدم. الملاحظة القديمة ما فيهاش `themeId`، فتاخذ القيمة العادية `default`. والمهمة القديمة تاخذ `null` في `reminder`، يعني من غير تذكير.

المكان: `note_model.dart` و`task_model.dart`

### 14. شن فايدة `HiveObject`؟

يعطي الـ model الـ `key` متاعه، و`save()` و`delete()`. هكي نحفظوا التعديل بـ `note.save()` من غير ما ندوروا على مكانها في الـ box.

المكان: `updateNote()` و`deleteNote()`

### 15. علاش `SubTaskModel` ما يورثش من `HiveObject`؟

لأنه يتخزن داخل مهمته، وما عندهش key بروحه. لما نغيّروا subtask، نحفظوا المهمة كلها.

المكان: `sub_task_model.dart` و`_saveTask()` في `tasks_cubit.dart`

## البحث والـ themes والإشعارات والاختبارات

### 16. كيف يخدم البحث، وكيف يتعامل مع العربي؟

كل حرف يوصل للـ Cubit، و`filteredNotes` ترجّع الملاحظات اللي فيها النص. قبل المقارنة نوحّدوا الحروف، مثل `أ` و`ا`. هذا للمقارنة بس، والنص المخزن ما يتغيّرش.

المكان: `normalize_search_text.dart`

### 17. علاش نخزنوا `themeId` مش الصورة؟

الـ id نص صغير، والصورة موجودة في التطبيق أصلاً. ولو بدلنا لون أو صورة theme، كل ملاحظاته تتحدث وحدها.

المكان: `getNoteTheme()` في `note_theme.dart`

### 18. كيف يوصل الإشعار والتطبيق مسكّر؟

نعطوا الموعد لـ Android، وهو اللي يعرض الإشعار في وقته. التطبيق ما يحتاجش يقعد مفتوح. وبعد restart، فيه receiver يرجّع المواعيد.

المكان: `notification_service.dart` و`AndroidManifest.xml`

### 19. شن يصير لو المستخدم رفض إذن الإشعارات؟

المهمة تتحفظ عادي، لأن الحفظ يصير قبل طلب الإذن. بعدها تظهر رسالة تقول له يفعّل الإشعارات من الإعدادات.

المكان: `_updateNotification()` في `tasks_cubit.dart`

### 20. كيف جربتوا التطبيق؟

138 اختبار: منهم للـ Cubits والدوال، ومنهم يفتحوا الشاشة ويضغطوا الأزرار. في اختبارات التذكير استعملنا service وهمي بدل إشعارات Android. وجربنا الإشعار الحقيقي على emulator.

المكان: مجلد `test`
