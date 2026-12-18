# خطة Phase 1: تشغيل البحث (Maintenance)

**الحالة:** تمت الموافقة (2026-12-18).

**خلفية:** `notes_app` تطبيق ملاحظات بـ Flutter، يستعمل Cubit (`flutter_bloc`) لإدارة الـ state وHive للتخزين. هذي المرحلة هي جزء الـ maintenance في المشروع: نصلّحوا وظيفة موجودة ومش خدّامة. الـ tag `baseline` هو النسخة اللي قبل الميزات الجديدة.

## 1. Goal

**قبل:** أيقونة بحث فوق في شاشة Notes، والضغط عليها ما يدير شي، لأن ما فيش `onPressed` واصل لها.

**بعد:**

- حقل بحث ظاهر ديما تحت عنوان `Notes`، بدل الأيقونة.
- النتائج تتفلتر مع كل حرف، حسب العنوان والمحتوى، من غير فرق بين الحروف الكبيرة والصغيرة.
- البحث بالعربي يعتبر `أ / إ / آ / ا` حرف واحد، وكذلك `ة / ه` و`ى / ي`. مثلاً "احمد" تلقى "أحمد".
- زر ✕ يمسح البحث ويرجّع كل الملاحظات. يظهر بس لما يكون فيه نص.
- رسالة `No notes found` لما ما فيش نتيجة، ورسالة `No notes yet` لما ما فيش ملاحظات أصلاً.
- البحث يقعد شغّال بعد إضافة أو تعديل أو حذف ملاحظة.
- الكيبورد ما يغطيش النتائج.

## 2. Files

| الملف | العملية | السبب |
|---|---|---|
| `lib/helpers/normalize_search_text.dart` | جديد | دالة وحدة توحّد النص قبل المقارنة |
| `lib/views/widgets/notes_search_field.dart` | جديد | حقل البحث وزر ✕ |
| `lib/cubits/notes_cubit/notes_cubit.dart` | تعديل | نص البحث ومنطق الفلترة |
| `lib/views/widgets/notes_view_body.dart` | تعديل | نحّي الأيقونة الميتة، وحط العنوان وتحته حقل البحث |
| `lib/views/widgets/notes_list_view.dart` | تعديل | يعرض النتائج المفلترة أو الرسالة المناسبة |
| `lib/views/notes_view.dart` | تعديل | حذف `resizeToAvoidBottomInset: false` باش الشاشة تصغر فوق الكيبورد |
| `test/normalize_search_text_test.dart` | جديد | اختبار دالة التوحيد |
| `test/notes_search_test.dart` | جديد | اختبار البحث في الـ Cubit وفي الشاشة |
| `docs/design/` | نقل | نقل الصور الأربعة من `design/` |
| `docs/CHANGES.md` | جديد | توثيق قبل وبعد، يتكتب بعد الكود |

ما فيش ملفات كود تنحذف. `CustomAppBar` و`CustomIcon` يقعدوا، لأن شاشة التعديل ما زالت تستعملهم. `NoteModel` وملف الـ adapter ما يتغيروش.

## 3. Data flow

**الكتابة في البحث:**

```
كتابة حرف في الحقل
-> NotesCubit.searchNotes(text)      يخزّن النص في searchText
-> emit(NotesSuccess())
-> BlocBuilder يعاود البناء ويقرا filteredNotes
-> الـ list تعرض الملاحظات المطابقة بس
```

البحث **ما يقراش من Hive** مع كل حرف. الملاحظات موجودة في الذاكرة في `notes`، فنفلترو منها، ولا شي يتكتب في Hive.

**زر ✕:** `controller.clear()` -> `searchNotes('')` -> `emit` -> ترجع كل الملاحظات.

**إضافة أو تعديل أو حذف أثناء البحث:**

```
العملية تتخزن في Hive (نفس الكود الحالي)
-> fetchAllNotes()                   يعاود يقرا notes من Hive
-> emit(NotesSuccess())
-> filteredNotes يطبّق نفس searchText على الـ list الجديدة
```

`fetchAllNotes()` ما يلمسش `searchText`، ولهذا البحث يقعد شغّال.

## 4. Key code

**دالة التوحيد:**

```dart
String normalizeSearchText(String text) {
  return text
      .trim()
      .toLowerCase()
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي');
}
```

تتطبق على نص البحث وعلى نص الملاحظة وقت المقارنة. ترجّع نسخة جديدة، والملاحظة المخزنة ما تتغيرش أبداً.

**الإضافة في `NotesCubit`:**

```dart
List<NoteModel>? notes;   // كل الملاحظات، زي ما هي توّا
String searchText = '';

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

`subTitle` هو محتوى الملاحظة. الـ states الحالية تكفي، وما نحتاجوش state جديد.

**`NotesSearchField`:** من نوع `StatefulWidget`، لأن فيه `TextEditingController` لازم يتصكر في `dispose`.

- `onChanged` ينادي `searchNotes`.
- `controller.clear()` ما يشغّلش `onChanged`، ولهذا زر ✕ ينادي `searchNotes('')` بروحه.
- اتجاه الكتابة يتبع لغة النص، باستعمال `Bidi` من `intl`.
- الضغط برّا الحقل يسكّر الكيبورد (`onTapOutside`).
- ما نستعملوش `CustomTextField`، لأنه معمول للـ forms: فيه validator يطلب نص، وما يقبلش `controller`.

**اختيار العرض في `NotesListView`:**

```
notes فاضية          -> No notes yet
filteredNotes فاضية  -> No notes found
غير هكي              -> الـ list
```

## 5. Packages

ما فيش package جديد. `intl` موجود من قبل.

## 6. Risks and questions

**مخاطر:**

- **زر `+` يطلع فوق الكيبورد** وقت البحث، لأن الشاشة صارت تصغر. هذا سلوك Flutter العادي.
- **الشاشة بالعرض (landscape):** المساحة صغيرة لما يكون الكيبورد مفتوح، وممكن يصير overflow. نجرّبوها في الفحص.
- **ملاحظة جديدة ما تظهرش** لو انضافت أثناء بحث ما يطابقهاش. هذا مقصود، وتظهر بعد الضغط على ✕.
- **الأداء:** الفلترة تمر على كل الملاحظات مع كل حرف. هذا مناسب لتطبيق ملاحظات شخصية.
- **حدود البحث بالعربي:** التشكيل و`ؤ / ئ` ما يتوحدوش، لأنهم مش من الحروف المتفق عليها.

**خارج هذي المرحلة:**

- Phase 2: الترتيب من الأحدث، الـ grid، تأكيد الحذف، تفضية المحتوى، لون زر `+`، ونقل التعديل والحذف إلى `NotesCubit`.
- Phase 5: الـ packages اللي مش مستعملة.

**أسئلة:** ما فيش قرار ناقص. نص الرسالة `No notes yet` اقتراح، وممكن يتغير قبل الموافقة.

## 7. How to test

**اختبارات آلية:** `flutter analyze` و`flutter test`، وتغطي:

- دالة التوحيد: كل مجموعة حروف، الحروف الكبيرة، المسافات، والنص الفاضي.
- الـ Cubit: البحث بالعنوان وبالمحتوى، المسح، بقاء البحث بعد إضافة وتعديل وحذف، وأن النص المخزن ما تغيّرش.
- الشاشة: الفلترة مع الكتابة، زر ✕، والرسالتين.

**على التليفون:**

1. فتح التطبيق من غير ملاحظات: تظهر `No notes yet`.
2. إضافة 3 ملاحظات: `Shopping` ومحتواها `milk`، و`أحمد` ومحتواها `مكتبة`، و`Study` ومحتواها `Flutter`.
3. كتابة `SHOP`: تظهر `Shopping` بس.
4. كتابة `milk`: تظهر `Shopping`، لأن البحث يشمل المحتوى.
5. كتابة `احمد` ثم `مكتبه`: تظهر ملاحظة `أحمد` في المرتين، ونصها مكتوب زي ما كان.
6. كتابة `xyz`: تظهر `No notes found`.
7. الضغط على ✕: ترجع الملاحظات كلها ويختفي الزر.
8. البحث عن `study`، ثم فتح الملاحظة وتعديل محتواها وحفظها: البحث ما زال مكتوب والنتيجة ما زالت مفلترة.
9. إضافة ملاحظات أكثر، ثم البحث والكيبورد مفتوح: ممكن النزول لآخر نتيجة من غير ما يغطيها الكيبورد.

**بعد النجاح:** يتكتب `docs/CHANGES.md` بالمقارنة مع `baseline`، وتتجهز أوامر الـ commit والـ tag `v1.1-search` من غير تشغيلها.
