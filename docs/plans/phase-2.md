# خطة Phase 2: شاشة الكتابة، الـ themes، وgrid الملاحظات

**الحالة:** تمت الموافقة (2026-12-18).

**خلفية:** `notes_app` تطبيق ملاحظات بـ Flutter، يستعمل Cubit (`flutter_bloc`) لإدارة الـ state وHive للتخزين. الواجهة داكنة وبالإنجليزي. Phase 1 شغّلت البحث. توّا الإضافة تصير في bottom sheet صغير، والتعديل في شاشة ثانية يظهر فيها النص القديم كـ hint ويختفي مع الكتابة، وكل الكروت لونها أزرق.

## 1. Goal

- شاشة كاملة وحدة لإضافة الملاحظة وتعديلها، والنص القديم يتعدّل مباشرة.
- كل ملاحظة لها theme: الداكن العادي، أو 6 صور، أو 6 ألوان متدرجة (gradients). يقعد محفوظ بعد إعادة التشغيل.
- الشاشة الرئيسية grid بعمودين، الأحدث أولاً، وكل كرت بخلفية ملاحظته.
- الحذف ديما بتأكيد، وممكن تفضية محتوى ملاحظة قديمة.
- العنوان وحقل البحث ينزلوا مع الملاحظات، فتظهر النتائج حتى والتليفون بالعرض.

## 2. الخطوات

الشغل على 3 خطوات. بعد كل خطوة: فحص، شرح، ثم **وقوف** للتجربة. التطبيق يقعد خدّام في نهاية كل خطوة.

| الخطوة | العمل | شن يبان على التليفون |
|---|---|---|
| 1 | الـ model وقائمة الـ themes | ما فيش تغيير، والملاحظات الموجودة تفتح عادي |
| 2 | شاشة الكتابة والـ theme picker | شاشة الكتابة الجديدة كاملة، والكروت بشكلها القديم |
| 3 | grid الكروت | الشاشة الرئيسية الجديدة، وحل الوضع العرضي |

## 3. Files

### الخطوة 1

| الملف | العملية | السبب |
|---|---|---|
| `lib/models/note_model.dart` | تعديل | إضافة `themeId` |
| `lib/models/note_model.g.dart` | يتولّد | adapter جديد من `build_runner` |
| `lib/models/note_theme.dart` | جديد | class `NoteTheme`، وقائمة الـ 13 theme، و`getNoteTheme(id)` |
| `pubspec.yaml` | تعديل | تعريف `assets/themes/` |
| `test/note_theme_test.dart` | جديد | اختبار القائمة والداتا القديمة |

### الخطوة 2

| الملف | العملية | السبب |
|---|---|---|
| `lib/views/note_editor_view.dart` | جديد | شاشة الإضافة والتعديل |
| `lib/views/widgets/note_theme_background.dart` | جديد | يرسم خلفية أي theme. يستعمله الـ editor والـ picker والكروت |
| `lib/views/widgets/theme_picker.dart` | جديد | شريط اختيار الـ theme |
| `lib/views/widgets/confirm_dialog.dart` | جديد | dialog تأكيد واحد للحذف وللخروج من غير حفظ |
| `lib/helpers/text_direction.dart` | جديد | اتجاه النص حسب لغته |
| `lib/cubits/notes_cubit/notes_cubit.dart` | تعديل | `addNote` و`updateNote` و`deleteNote` |
| `lib/views/notes_view.dart` | تعديل | زر `+` يفتح الـ editor، ولونه `kPrimaryColor` |
| `lib/views/widgets/note_item.dart` | تعديل | يفتح الـ editor، ويحذف بتأكيد عن طريق الـ Cubit |
| `lib/views/widgets/notes_search_field.dart` | تعديل بسيط | يستعمل دالة اتجاه النص المشتركة |
| `test/note_editor_test.dart` | جديد | اختبار الشاشة والـ Cubit |
| `test/widget_test.dart` | تعديل | فيه اختبار على الـ bottom sheet القديم |

**تنحذف في الخطوة 2**، بعد التأكد إن ما فيش ملف يستوردها:
`add_note_bottom_sheet.dart`، `add_note_form.dart`، `edit_note_view.dart`، `edit_view_body.dart`، `custom_text_field.dart`، `custom_button.dart`، `custom_app_bar.dart`، `custom_icon.dart`، ومجلد `add_note_cubit`.

### الخطوة 3

| الملف | العملية | السبب |
|---|---|---|
| `lib/views/widgets/note_item.dart` | تعديل | كرت بخلفية الـ theme، والضغط المطوّل للحذف |
| `lib/views/widgets/notes_list_view.dart` -> `notes_grid_view.dart` | تغيير اسم وتعديل | grid بعمودين بدل list |
| `lib/views/widgets/notes_view_body.dart` | تعديل | كل الشاشة تنزل مع بعضها |
| `lib/cubits/notes_cubit/notes_cubit.dart` | تعديل | الأحدث أولاً |
| `lib/constants.dart` | تعديل | حذف `kNoteColor`، ما عادش مستعمل |
| `test/notes_grid_test.dart` | جديد | اختبار الـ grid والوضع العرضي |
| `test/notes_search_test.dart` | تعديل | الترتيب تغيّر |

`docs/CHANGES.md` يتحدّث في نهاية كل خطوة.

## 4. قائمة الـ themes

13 theme: واحد default، و6 صور، و6 gradients.

| # | id | الاسم | النوع | الخلفية | fallback | لون النص | طبقة سوداء | شفافية النص الباهت | وضوح العادي | وضوح الباهت |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `default` | Default | لون ثابت | `#2A2A2E` | - | أبيض | - | 70% | 14.3 | 7.8 |
| 2 | `sky` | Sky | صورة | `sky.jpg` | `#B1DEF5` | `#1F1B18` | - | 70% | 9.6 | 4.7 |
| 3 | `night` | Night | صورة | `night.jpg` | `#1F2354` | أبيض | 20% | 90% | 5.3 | 4.6 |
| 4 | `flowers` | Sakura | صورة | `flowers.jpg` | `#FBECEA` | `#1F1B18` | - | 70% | 9.3 | 4.6 |
| 5 | `sea` | Sea | صورة | `sea.jpg` | `#125064` | أبيض | 10% | 85% | 5.9 | 4.8 |
| 6 | `forest` | Forest | صورة | `forest.jpg` | `#25483E` | أبيض | - | 85% | 5.9 | 4.8 |
| 7 | `old_paper` | Old paper | صورة | `old_paper.jpg` | `#E3D0AC` | `#1F1B18` | - | 85% | 6.0 | 4.7 |
| 8 | `rose` | Rose | gradient | `#5E3D49` -> `#472D37` | - | أبيض | - | 70% | 9.4 | 5.6 |
| 9 | `clay` | Clay | gradient | `#604737` -> `#49352A` | - | أبيض | - | 70% | 8.6 | 5.2 |
| 10 | `olive` | Olive | gradient | `#4C5540` -> `#394030` | - | أبيض | - | 70% | 7.8 | 4.8 |
| 11 | `teal` | Teal | gradient | `#31544F` -> `#243F3C` | - | أبيض | - | 70% | 8.4 | 5.1 |
| 12 | `slate` | Slate | gradient | `#364B64` -> `#28394D` | - | أبيض | - | 70% | 8.9 | 5.4 |
| 13 | `lavender` | Lavender | gradient | `#4E4468` -> `#3A324F` | - | أبيض | - | 70% | 8.9 | 5.4 |

**كيف انحسب الوضوح:** بمقياس WCAG، والمطلوب 4.5 أو أكثر. الرقم هو **أسوأ نقطة**، مش المتوسط:

- في الصور: انقاست منطقة النص كلها (من غير هوامش 24dp على الجنبين)، بمتوسط مربعات 6x6 pixels.
- في الـ gradients: اللون الفوقي، لأنه الأفتح.

**النص العادي:** العنوان والمحتوى والأيقونات وأيقونات الـ status bar. **النص الباهت:** الـ hints والتاريخ وعدد الحروف، والمحتوى والتاريخ في الكروت.

**الـ fallback** هو متوسط ألوان الصورة. النص واضح عليه بنفس الإعدادات (أقل قيمة للباهت 5.3).

## 5. Data flow

**إضافة ملاحظة:**

```
زر + -> NoteEditorView(note: null)
-> كتابة واختيار theme        مؤقت، داخل الشاشة بس
-> ✓ -> NotesCubit.addNote(...)
-> notesBox.add(note)         يتخزن في Hive
-> fetchAllNotes() -> emit(NotesSuccess())
-> الشاشة الرئيسية تتحدّث، والـ editor يتسكر
```

**تعديل ملاحظة:**

```
ضغط على كرت -> NoteEditorView(note: note)
-> النص القديم يتحط في TextEditingController
-> ✓ -> NotesCubit.updateNote(...)
-> note.save() -> fetchAllNotes() -> emit -> UI
```

**حذف:** زر الحذف أو الضغط المطوّل -> تأكيد -> `NotesCubit.deleteNote(note)` -> `note.delete()` -> `fetchAllNotes()` -> `emit` -> UI.

**تغيير الـ theme:** ضغط على كرت في الشريط -> `setState` يغيّر `themeId` المؤقت -> الخلفية تتغير طول. ما فيش Hive ولا Cubit لين الضغط على ✓.

**علاش `setState` هنا؟** الاختيار قبل الحفظ يخص شاشة وحدة ومؤقت، فيقعد فيها. الملاحظات المحفوظة تخص التطبيق كله، فتمر بالـ Cubit.

## 6. Key code

### الخطوة 1

```dart
@HiveField(4, defaultValue: kDefaultThemeId)
String themeId;
```

index 3 ما يتستعملش، لأن نسخة سابقة من الـ model استعملته. الملاحظة القديمة ما فيهاش index 4، فالـ adapter يعطيها `'default'`.

```dart
class NoteTheme {
  final String id;
  final String name;
  final Color color;            // الخلفية، أو الـ fallback في الصور
  final Color? bottomColor;     // موجود في الـ gradients بس
  final String? imagePath;      // موجود في الصور بس
  final Color textColor;
  final double overlayOpacity;  // الطبقة السوداء، العادي 0
  final double fadedOpacity;    // النص الباهت، العادي 0.70

  Color get fadedTextColor => textColor.withValues(alpha: fadedOpacity);
}
```

**الـ gradient** هو لون ثاني اختياري: لو `bottomColor` موجود، الخلفية تتدرج من `color` فوق إلى `bottomColor` تحت. لو مش موجود، الخلفية `color` بس.

`getNoteTheme(id)` ترجّع الـ default لو الـ id مش معروف.

### الخطوة 2

**`NotesCubit`:** الـ widgets ما عادش تكلّم Hive مباشرة.

```dart
Future<bool> addNote({required String title, required String subTitle, required String themeId});
Future<bool> updateNote(NoteModel note, {required String title, required String subTitle, required String themeId});
Future<bool> deleteNote(NoteModel note);
```

ترجّع `true` لو العملية نجحت. لو فشلت، الشاشة ما تتسكرش وتطلع رسالة قصيرة، والنص ما يضيعش.

**`NoteEditorView`** من نوع `StatefulWidget`:

- الخلفية ورا الـ `Scaffold` كله، والـ `AppBar` شفاف. فتح الكيبورد ما يصغّرش الصورة.
- الأزرار: رجوع، 🎨، حذف (في التعديل بس)، ✓.
- العنوان، وتحته سطر باهت مثل `18-12-2026 | 0 characters`، ثم المحتوى. العدد للمحتوى بس.
- التلاتة ينزلوا مع بعض، والضغط على المساحة الفاضية يفتح الكتابة. هكي ما يصيرش overflow بالعرض.
- لون مؤشر الكتابة (cursor) هو لون النص، مش `kPrimaryColor`، لأن `kPrimaryColor` تقريباً ما يبانش على `sky` و`flowers` و`old_paper`.
- `PopScope` يسأل `Discard changes?` لو فيه تغيير مش محفوظ، وتغيير الـ theme بس يعتبر تغيير.

**`NoteThemeBackground`:** اللون أو الـ gradient، فوقه الصورة لو موجودة، فوقها الطبقة السوداء لو موجودة. لو الصورة ناقصة، `errorBuilder` يخلّي اللون يبان من غير خطأ. الصورة تتحمّل بحجم مصغّر (`cacheWidth`).

**`ThemePicker`:**

- جزء من الشاشة نفسها، مش `showModalBottomSheet`، ولهذا الباقي ما يظلامش.
- الضغط على 🎨 يسكّر الكيبورد ويفتح الشريط. الضغط مرة ثانية، أو على مكان الكتابة، يسكّره.
- الكرت المختار له إطار عريض بـ `kPrimaryColor`.
- خلفية الشريط درجة أغمق من لون الـ theme، باستعمال `Color.lerp` مع الأسود بنسبة 55%. بنسبة أقل (35%) الإطار ما يبانش مليح مع الصور الفاتحة.

### الخطوة 3

```dart
notes = notesBox.values.toList().reversed.toList();   // الأحدث أولاً
```

Hive يخزّن بترتيب الإضافة، والتعديل ما يغيّرش المكان. لهذا الملاحظة المعدّلة تقعد في مكانها.

**الشاشة الرئيسية:** `CustomScrollView` فيها العنوان والبحث في `SliverToBoxAdapter`، وتحتهم `SliverGrid` بعمودين. `SliverToBoxAdapter` يخلّي حقل البحث موجود حتى لما يطلع من الشاشة، فنص البحث ما يضيعش. تحت الـ grid مسافة باش زر `+` ما يغطيش آخر كرت.

**الكرت:** عنوان في سطر، جزء من المحتوى، والتاريخ. من غير محتوى يظهر `No text`. زر الحذف يتنحّى، ومكانه الضغط المطوّل.

## 7. Packages

ما فيش package جديد.

`build_runner` و`hive_generator` موجودين من قبل. تجربوا على نسخة مؤقتة برّا المشروع بنفس التعديل على `NoteModel`، وولّدوا الـ adapter الصحيح. لازم يتشغلوا بـ Dart اللي مع Flutter (3.13.3)، لأن `dart` الموجود في الـ PATH نسخة 3.12.2 والمشروع ما يقبلهاش.

## 8. Risks and questions

**مخاطر:**

- **الصور:** كلها 1080x2400، ومجموعها حوالي 1.1 MB، فما تحتاجش تصغير. `cacheWidth` يقلل الذاكرة في الكروت والـ picker.
- **التليفون بالعرض وكروت الـ grid:** يظهر الجزء الوسطاني من الصورة بس، لأنها مرسومة للوضع الطولي.
- **النجوم في `night`:** نقاط صغيرة هلبا، ومركزها أفتح من باقي الصورة. القياس بمتوسط 6x6، فممكن pixels قليلة تنزل تحت 4.5. ما تأثرش على القراءة.
- **`night` و`sea`:** الطبقة السوداء تخليهم أغمق شوية من الملف الأصلي.
- **حقل البحث:** Phase 1 قالت ظاهر ديما. توّا يطلع مع الـ scroll، وهذا المطلوب لحل الوضع العرضي.
- **حذف ملفات هلبا في الخطوة 2:** نتأكدوا بـ `flutter analyze` والاختبارات.

**قرارات متفق عليها:**

1. **`AddNoteCubit`** ينحذف، والإضافة تنتقل إلى `NotesCubit`. الشاشة وحدة للإضافة والتعديل، فيكفي Cubit واحد للملاحظات.
2. **ملاحظة قديمة انفضّت بالكامل وانضغط ✓:** ما تتخزنش، وتظهر `Note is empty`، والنص القديم يقعد محفوظ. الحذف له زره.
3. **ملاحظة جديدة فاضية:** الرجوع أو ✓ يسكّر الشاشة من غير سؤال ومن غير حفظ، حتى لو تغيّر الـ theme.
4. **ملاحظة من غير عنوان وفيها محتوى:** تتحفظ عادي، والكرت يعرض المحتوى من غير سطر عنوان.

**أسئلة:** ما فيش.

## 9. How to test

بعد كل خطوة: `flutter analyze` و`flutter test`، ثم التجربة على التليفون.

### الخطوة 1

**آلي:** 13 theme بـ ids مختلفة (1 default، و6 صور، و6 gradients)، ملفات الصور الستة موجودة، وضوح النص العادي والباهت 4.5 أو أكثر على ألوان الـ 13 theme (في الصور يتحسب على الـ fallback)، id مش معروف يرجّع الـ default، ملاحظة مخزنة بالشكل القديم (ومعاها index 3) تنقرا بـ `'default'`، و`themeId` يتخزن وينقرا.

**تليفون:** الملاحظات الموجودة تفتح، والإضافة والتعديل والبحث زي قبل.

### الخطوة 2

**آلي:** إضافة، تعديل، تفضية المحتوى، حذف بتأكيد وبإلغاء، الخروج من غير حفظ، ملاحظة فاضية، عدد الحروف، تغيير الـ theme، رسم الـ gradient، وصورة ناقصة من غير خطأ.

**تليفون:**

1. `+` وكتابة ملاحظة: العدد يتغير مع الكتابة.
2. 🎨 والكيبورد مفتوح: الكيبورد يتسكر والشريط يطلع.
3. تجربة الـ 13 theme: النص والأيقونات والـ status bar واضحين.
4. الحفظ، ثم تسكير التطبيق وفتحه، ثم فتح الملاحظة: نفس الـ theme.
5. فتح ملاحظة قديمة: النص موجود ويتعدّل. تفضية المحتوى وحفظها: يقعد فاضي.
6. تغيير الـ theme بس، ثم رجوع: يسأل قبل الخروج.
7. الحذف: يطلب تأكيد.
8. كتابة بالعربي: النص من اليمين.

### الخطوة 3

**آلي:** الترتيب، الملاحظة المعدّلة تقعد مكانها، `No text`، الحذف بالضغط المطوّل، وما فيش overflow بالعرض مع كيبورد ارتفاعه 240.

**تليفون:**

1. كروت بعمودين، الأحدث أولاً، وكل كرت بخلفيته.
2. تعديل ملاحظة قديمة: تقعد مكانها.
3. ضغط مطوّل على كرت: تأكيد ثم حذف.
4. التليفون بالعرض والبحث مفتوح: ممكن النزول للنتائج، ونص البحث ما يضيعش.
5. النزول والطلوع مع ملاحظات هلبا: الحركة سلسة.

**بعد الخطوة 3:** تتجهز أوامر الـ commit والـ tag `v1.2-themes` من غير تشغيلها.
