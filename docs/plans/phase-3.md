# خطة Phase 3: الشريط السفلي والمهام والـ subtasks

**الحالة:** تمت الموافقة (2026-12-18)، مع تعديل القرارين 3 و4 في القسم 10.

**خلفية:** `notes_app` تطبيق ملاحظات بـ Flutter، يستعمل Cubit (`flutter_bloc`) لإدارة الـ state وHive للتخزين. الواجهة داكنة وبالإنجليزي. توّا فيه شاشة وحدة للملاحظات، و`NotesCubit` يدير كل عملياتها. هذي المرحلة تضيف شاشة ثانية للمهام. التذكير (reminder) مش هنا، هو Phase 4.

## 1. Goal

- شريط سفلي فيه `Notes` و`Tasks`، وكل شاشة تقعد على حالها عند التنقل.
- مهمة بعنوان، وممكن تحتها subtasks، وكل واحد له checkbox.
- المهام المكتملة تنتقل لقسم `Completed`.
- إضافة وتعديل المهمة في sheet واحد، وEnter يزيد subtask.

## 2. الخطوات

بعد كل خطوة: فحص، شرح، ثم **وقوف** للتجربة.

| الخطوة | العمل | شن يبان على التليفون |
|---|---|---|
| 1 | الـ models والـ box و`TasksCubit` | ما فيش تغيير، والملاحظات زي ما هي |
| 2 | الشريط السفلي وشاشة المهام | التنقل بين الشاشتين، و`No tasks yet` |
| 3 | الـ sheet للإضافة والتعديل | الميزة كاملة |

في الخطوة 2 ما فيش طريقة لإضافة مهمة من التطبيق، لأن الـ sheet في الخطوة 3. الكروت والـ checkboxes يتجربوا بالاختبارات، والتجربة اليدوية لهم بعد الخطوة 3. زر `+` يكون مخفي في Tasks لين الخطوة 3.

## 3. Files

### الخطوة 1

| الملف | العملية | السبب |
|---|---|---|
| `lib/models/sub_task_model.dart` + `.g.dart` | جديد | typeId 2: العنوان و`isDone` |
| `lib/models/task_model.dart` + `.g.dart` | جديد | typeId 1: العنوان و`isDone` والـ subtasks |
| `lib/cubits/tasks_cubit/tasks_cubit.dart` + `tasks_state.dart` | جديد | كل عمليات المهام وقواعد الإكمال |
| `lib/constants.dart` | تعديل | `kTasksBox` |
| `lib/main.dart` | تعديل | تسجيل الـ adapters وفتح الـ box |
| `test/tasks_cubit_test.dart` | جديد | التخزين وقواعد الإكمال |

### الخطوة 2

| الملف | العملية | السبب |
|---|---|---|
| `lib/views/notes_view.dart` -> `home_view.dart` | تغيير اسم وتعديل | الشاشة اللي فيها الشريط السفلي وزر `+` |
| `lib/views/widgets/tasks_view_body.dart` | جديد | شاشة المهام وقسم `Completed` |
| `lib/views/widgets/task_item.dart` | جديد | كرت المهمة، وتحتها الـ subtasks |
| `lib/main.dart` | تعديل | `MultiBlocProvider` للاثنين Cubit، و`HomeView` |
| `test/tasks_view_test.dart` | جديد | الشاشة والتنقل |
| باقي ملفات `test/` اللي تفتح التطبيق | تعديل | لازم تفتح `kTasksBox`، وكلمة `Notes` ولّت تظهر مرتين |

### الخطوة 3

| الملف | العملية | السبب |
|---|---|---|
| `lib/views/widgets/task_sheet.dart` | جديد | الـ sheet للإضافة والتعديل |
| `lib/views/widgets/sub_task_field.dart` | جديد | سطر subtask: checkbox وحقل و✕ |
| `lib/views/home_view.dart` | تعديل | زر `+` يفتح الـ sheet في Tasks |
| `lib/views/widgets/task_item.dart` | تعديل | الضغط على المهمة يفتحها للتعديل |
| `test/task_sheet_test.dart` | جديد | Enter والحفظ والحذف |

`docs/CHANGES.md` يتحدّث بعد كل خطوة.

## 4. كيف يتخزنوا الـ subtasks في Hive؟

```dart
@HiveType(typeId: 1)
class TaskModel extends HiveObject {
  @HiveField(0) String title;
  @HiveField(1) bool isDone;
  @HiveField(2) List<SubTaskModel> subTasks;
}

@HiveType(typeId: 2)
class SubTaskModel {              // ما يرثش من HiveObject
  @HiveField(0) String title;
  @HiveField(1) bool isDone;
}
```

الـ subtasks **داخل** المهمة، مش في box ثاني:

```
tasks_box
  key 0 -> TaskModel: "Shopping", false, [ (milk, true), (bread, false) ]
  key 1 -> TaskModel: "Gym", true, [ ]
```

- المهمة لها key في الـ box، فعندها `save()` و`delete()`.
- الـ subtask ما لهاش key، لأنها جزء من المهمة. ما نقدروش نديروا لها `save()` بروحها.

**لما تتغير subtask:** نغيّروها داخل الـ list، ثم `task.save()`. Hive يعاود يكتب المهمة كاملة، ومعاها كل الـ subtasks، على نفس الـ key.

**الفائدة:** حذف المهمة يحذف الـ subtasks معاها، وما تقعدش subtask من غير مهمة.

التجربة على نسخة مؤقتة برّا المشروع نجحت: الـ adapters تولّدوا، وتغيير subtask قعد محفوظ بعد تسكير الـ box وفتحه.

## 5. وين قواعد الإكمال؟

كلها في `TasksCubit`. الـ widget ينادي method وحدة وما يعرفش القاعدة.

```dart
Future<bool> addTask({required String title, required List<SubTaskModel> subTasks});
Future<bool> updateTask(TaskModel task, {required String title, required List<SubTaskModel> subTasks});
Future<bool> deleteTask(TaskModel task);
Future<bool> toggleTask(TaskModel task);
Future<bool> toggleSubTask(TaskModel task, SubTaskModel subTask);

List<TaskModel> get activeTasks;
List<TaskModel> get completedTasks;
```

| الفعل | القاعدة |
|---|---|
| إكمال مهمة | كل الـ subtasks يكملوا |
| إكمال آخر subtask | المهمة تكمل |
| إلغاء subtask وحدة | المهمة ترجع مش مكتملة |
| إلغاء مهمة مكتملة | كل الـ subtasks يرجعوا مش مكتملين (القسم 10، القرار 1) |
| تعديل مهمة فيها subtasks | `isDone` تتحسب من جديد من الـ subtasks |

القاعدة الأساسية مكتوبة في مكان واحد، ويستعملوها `addTask` و`updateTask` و`toggleSubTask`:

```dart
// مهمة من غير subtasks تقعد على حالها.
void _updateIsDone(TaskModel task) {
  if (task.subTasks.isEmpty) return;
  task.isDone = task.subTasks.every((subTask) => subTask.isDone);
}
```

تنظيف المدخلات في الـ Cubit زادة: الـ subtasks الفاضية تتجاهل، والعنوان الفاضي مع subtasks يتخزن `Subtask list`، ولو كل شي فاضي ما يتخزن شي.

## 6. Data flow

**إكمال subtask:**

```
ضغط على checkbox
-> TasksCubit.toggleSubTask(task, subTask)
-> subTask.isDone يتبدّل، و_updateIsDone(task)
-> task.save()                  Hive يكتب المهمة كاملة
-> fetchAllTasks() -> emit(TasksSuccess())
-> BlocBuilder يعاود البناء، ولو كملت المهمة تنتقل لـ Completed
```

**إضافة مهمة:**

```
زر + -> TaskSheet -> كتابة وEnter       مؤقت، داخل الـ sheet بس
-> Done -> TasksCubit.addTask(...)
-> tasksBox.add(task) -> fetchAllTasks() -> emit
-> المهمة تظهر الأولى، والـ sheet يتسكر
```

**التعديل:** الـ sheet يخدم على **نسخة** من الـ subtasks. المهمة الأصلية ما تتغيرش إلا مع `Done`.

## 7. كيف تقعد كل شاشة على حالها؟

```dart
body: IndexedStack(
  index: currentIndex,
  children: const [NotesViewBody(), TasksViewBody()],
)
```

`IndexedStack` يبني الشاشتين ويخلّيهم عايشين، لكن يعرض وحدة بس. التنقل يغيّر `index`، وما يحذفش الشاشة الثانية. لهذا يقعدوا: نص البحث، مكان الـ scroll، والكروت المفتوحة. لو عرضنا شاشة وحدة بـ `if`، الثانية تنحذف ويضيع كل هذا.

`currentIndex` يتغير بـ `setState` في `HomeView`، لأنه يخص شكل الشاشة بس. عند التنقل يتسكر الكيبورد، باش ما يقعدش مفتوح لحقل مخفي.

**فتح وتسكير الكروت:** مجموعة `expandedTaskKeys` داخل `TasksViewBody`، وما تتخزنش في Hive. ما نحطوهاش داخل الكرت نفسه، لأن الكرت ينحذف من الذاكرة لما يطلع من الشاشة مع الـ scroll، ويضيع حاله.

## 8. الـ sheet: Enter والكيبورد والـ controllers

### كل سطر عنده controller وfocus node

```dart
class SubTaskRow {
  SubTaskRow({String title = '', this.isDone = false})
      : controller = TextEditingController(text: title);

  final TextEditingController controller;   // نص السطر
  final FocusNode focusNode = FocusNode();  // وين المؤشر
  bool isDone;

  void dispose() { controller.dispose(); focusNode.dispose(); }
}
```

`TaskSheet` من نوع `StatefulWidget`، وفيه `List<SubTaskRow> rows`.

| متى | شن يصير |
|---|---|
| فتح الـ sheet لمهمة جديدة | `rows` فاضية |
| فتح الـ sheet للتعديل | سطر لكل subtask |
| Enter | ينضاف `SubTaskRow` جديد |
| ✕ | السطر ينحذف، وبعدها `row.dispose()` |
| تسكير الـ sheet | `dispose` للعنوان ولكل السطور الباقية |

كل سطر له `ObjectKey(row)`، باش Flutter يعرف أي حقل تابع لأي سطر لما ينضاف أو ينحذف واحد في الوسط.

### كيف يقعد الكيبورد مفتوح؟

العادي إن Enter يخلّي الحقل يتخلى عن الـ focus، فيتسكر الكيبورد. نمنعوا هذا بخطوتين:

1. `onEditingComplete` خاص بينا، فـ Flutter ما ينفّذش تصرفه العادي.
2. نطلبوا الـ focus للسطر الجديد طول:

```dart
void addRow(int index) {
  final row = SubTaskRow();
  setState(() => rows.insert(index, row));
  row.focusNode.requestFocus();
}
```

الحقل القديم يقعد ماسك الـ focus لين يتبنى الجديد، فالـ focus ينتقل من حقل لحقل وما فيش لحظة فاضية بينهم. التجربة المؤقتة أكدت إن Flutter ما يبعثش أمر تسكير الكيبورد (`TextInput.hide`)، لا مع Enter ولا مع ✕. عدم الرمش بالعين يتأكد على التليفون.

### الخروج من غير حفظ

`TaskSheet` فيه `PopScope` زي الـ editor، و`hasChanges` يقارن العنوان والسطور بالمهمة الأصلية. السطور الفاضية ما تتحسبش تغيير، لأنها ما تتخزنش.

### قواعد Enter و✕

- Enter في العنوان: سطر فاضي تحته، والمؤشر فيه.
- Enter في subtask فيها نص: سطر جديد تحتها.
- Enter في subtask فاضية: ما يصير شي، والكيبورد يقعد مفتوح.
- لو السطر اللي تحت فاضي أصلاً، المؤشر ينتقل له بدل إضافة سطر فاضي ثاني.
- ✕ على السطر اللي فيه المؤشر: المؤشر ينتقل للسطر اللي فوقه (أو العنوان) **قبل** الحذف، باش الكيبورد ما يتسكرش.

الـ sheet يطلع فوق الكيبورد، ويولّي فيه scroll لو السطور كثروا.

## 9. شكل الشاشة

- كرت فيه checkbox والعنوان. لو فيه subtasks: عداد مثل `1 / 4` وسهم، والـ subtasks تحت العنوان بمسافة من الجنب، في نفس الكرت.
- قسم `Completed` بعدد المهام، يتفتح ويتسكر، ونصه باهت.
- ضغطة على المهمة تعدّلها، وضغط مطوّل يحذفها بتأكيد (نفس `showConfirmDialog`).
- الأحدث أولاً في القسمين، بنفس طريقة الملاحظات (`reversed`).
- اتجاه النص حسب لغته، بنفس `getTextDirection`.

## 10. Packages, risks and questions

**Packages:** ما فيش package جديد.

**مخاطر:**

- **الداتا الموجودة:** المهام في box جديد، فالملاحظات ما تتأثرش. typeId 1 و2 مش مستعملين في المشروع.
- **فشل الحفظ:** الـ methods ترجّع `false` زي `NotesCubit`، وتظهر رسالة قصيرة.
- **Enter يختلف بين الكيبوردات:** نستعملوا `TextInputAction.next`، وهو مدعوم في كيبوردات Android. الزر ممكن يظهر كسهم بدل Enter.
- **Phase 4:** التذكير ينضاف كـ `HiveField(3)` في `TaskModel`. توّا ما نضيفوش شي له.

**قرارات متفق عليها:**

1. **إلغاء مهمة مكتملة فيها subtasks:** كل الـ subtasks يرجعوا مش مكتملين. لو قعدوا مكتملين، تصير مهمة مش مكتملة وكل أجزائها مكتملة، وهذا ضد القاعدة.
2. **حال البداية:** كروت المهام مسكّرة، وقسم `Completed` مفتوح.
3. **الخروج من الـ sheet من غير `Done`:** لو فيه تغيير مش محفوظ، يسأل `Discard changes?`، مع زر الرجوع ومع الضغط برّا الـ sheet. لو ما تغيّر شي، يتسكر من غير سؤال. و`enableDrag: false`، لأن سحب الـ sheet لتحت ممكن يسكّره من غير ما يمر بـ `PopScope`.
4. **كل شي فاضي ثم `Done`**، زي الملاحظات: المهمة الجديدة تتسكر من غير حفظ. المهمة الموجودة تظهر لها `Task is empty`، والـ sheet يقعد مفتوح، والمهمة القديمة تقعد محفوظة. الرسالة تظهر **داخل** الـ sheet، لأن الـ `SnackBar` يطلع وراه.

## 11. How to test

بعد كل خطوة: `flutter analyze` و`flutter test`، ثم التجربة على التليفون.

### الخطوة 1

**آلي:** كل قاعدة في جدول القسم 5، تجاهل الـ subtasks الفاضية، `Subtask list`، ما يتخزن شي لو كل شي فاضي، الأحدث أولاً، وبقاء المهمة والـ subtasks بعد تسكير الـ box وفتحه.

**تليفون:** التطبيق يفتح، والملاحظات زي ما هي.

### الخطوة 2

**آلي:** العداد، الفتح والتسكير، الانتقال لـ `Completed` والرجوع منه، الحذف بتأكيد، بقاء نص البحث ومكان الـ scroll بعد التنقل، والكرت يقعد مفتوح بعد الـ scroll.

**تليفون:**

1. التنقل بين `Notes` و`Tasks`: تظهر `No tasks yet`.
2. بحث في Notes، ثم Tasks، ثم رجوع: نص البحث موجود، والكيبورد تسكّر عند التنقل.
3. `+` في Notes يفتح الـ editor، ومخفي في Tasks.

### الخطوة 3

**آلي:** كل قواعد Enter و✕، الكيبورد يقعد مفتوح، الحفظ والتعديل، `Task is empty`، وما فيش overflow مع سطور كثيرة أو بالعرض. والخروج: زر الرجوع والضغط برّا يسألوا لو فيه تغيير، ويسكّروا من غير سؤال لو ما فيش، و`Discard` ما يغيّرش المهمة، والسحب لتحت ما يسكّرش الـ sheet.

**تليفون:**

1. `+`، ثم عنوان، ثم `Done`: مهمة عادية من غير subtasks.
2. عنوان، ثم Enter و3 subtasks: الكيبورد ما يرمشش، وتظهر تحت المهمة.
3. Enter في سطر فاضي: ما ينضافش سطر.
4. ✕ على سطر في الوسط: ينحذف هو بس.
5. من غير عنوان ومعاه subtasks: الاسم `Subtask list`.
6. إكمال كل الـ subtasks: المهمة تنتقل لـ `Completed`. إلغاء وحدة: ترجع.
7. إكمال مهمة: كل الـ subtasks يكملوا.
8. ضغطة للتعديل، وضغط مطوّل للحذف.
9. كتابة نص ثم الضغط برّا أو الرجوع: يسأل. من غير تغيير: يتسكر طول.
10. تفضية مهمة موجودة ثم `Done`: `Task is empty`.
11. كتابة بالعربي.
12. تسكير التطبيق وفتحه: كل شي محفوظ.

**بعد الخطوة 3:** تتجهز أوامر الـ commit والـ tag `v1.3-tasks` من غير تشغيلها.
