# سجل التغييرات

المقارنة في هذا الملف مع الـ tag `baseline`، وهو النسخة اللي قبل الميزات الجديدة.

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

- في الوضع العرضي (landscape) والكيبورد مفتوح، المساحة الباقية ما تكفيش لعرض النتائج، وممكن يصير overflow. لازم يتسكر الكيبورد باش تظهر.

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
