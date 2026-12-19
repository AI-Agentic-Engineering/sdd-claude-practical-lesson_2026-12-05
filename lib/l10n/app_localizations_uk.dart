// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class AppLocalizationsUk extends AppLocalizations {
  AppLocalizationsUk([String locale = 'uk']) : super(locale);

  @override
  String get appTitle => 'Рівень ліків';

  @override
  String get decimalSeparator => ',';

  @override
  String amountMg(String amount) {
    return '$amount мг';
  }

  @override
  String get unitMg => 'мг';

  @override
  String get remainingMoreThanMax => 'понад 1 000 000 мг';

  @override
  String get remainingLessThanMin => 'менше ніж 0,01 мг';

  @override
  String halfLifeHours(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$amount години',
      many: '$amount годин',
      few: '$amount години',
      one: '$amount година',
    );
    return '$_temp0';
  }

  @override
  String halfLifeHoursFraction(String amount) {
    return '$amount години';
  }

  @override
  String halfLifeDays(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$amount дня',
      many: '$amount днів',
      few: '$amount дні',
      one: '$amount день',
    );
    return '$_temp0';
  }

  @override
  String halfLifeDaysFraction(String amount) {
    return '$amount дня';
  }

  @override
  String get save => 'Зберегти';

  @override
  String get cancel => 'Скасувати';

  @override
  String get delete => 'Видалити';

  @override
  String get tryAgain => 'Спробувати ще раз';

  @override
  String get medicineSaved => 'Ліки збережено';

  @override
  String get doseSaved => 'Дозу збережено';

  @override
  String get doseDeleted => 'Дозу видалено';

  @override
  String get medicinesTitle => 'Ліки';

  @override
  String get remainingAmountsTitle => 'Залишок в організмі';

  @override
  String get logDose => 'Записати дозу';

  @override
  String get addMedicine => 'Додати ліки';

  @override
  String get noMedicineYet => 'Ще не додано жодних ліків';

  @override
  String get addFirstMedicine => 'Додати перші ліки';

  @override
  String get couldNotLoadMedicines => 'Не вдалося завантажити ваші ліки.';

  @override
  String get backupWarning =>
      'Ваші ліки можуть потрапити до резервних копій iCloud.';

  @override
  String get editMedicine => 'Редагувати ліки';

  @override
  String get couldNotLoadMedicine => 'Не вдалося завантажити ці ліки.';

  @override
  String get nameLabel => 'Назва';

  @override
  String get halfLifeLabel => 'Період напіввиведення';

  @override
  String get hours => 'Години';

  @override
  String get days => 'Дні';

  @override
  String get couldNotSaveMedicine =>
      'Не вдалося зберегти ліки. Спробуйте ще раз.';

  @override
  String get invalidName =>
      'Назва обов\'язкова і може містити щонайбільше 100 символів.';

  @override
  String get invalidHalfLife =>
      'Період напіввиведення має бути додатним числом годин або днів.';

  @override
  String get duplicateName => 'Ліки з такою назвою вже є.';

  @override
  String get deleteMedicineTooltip => 'Видалити ліки';

  @override
  String deleteMedicineTitle(String name) {
    return 'Видалити «$name»?';
  }

  @override
  String deleteMedicineDoses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Разом із ними буде видалено $count дози.',
      many: 'Разом із ними буде видалено $count доз.',
      few: 'Разом із ними буде видалено $count дози.',
      one: 'Разом із ними буде видалено $count дозу.',
      zero: 'Записаних доз немає.',
    );
    return '$_temp0';
  }

  @override
  String get couldNotDeleteMedicine =>
      'Не вдалося видалити ліки. Спробуйте ще раз.';

  @override
  String noDoseYetFor(String name) {
    return 'Для «$name» ще не записано жодної дози';
  }

  @override
  String get logFirstDose => 'Записати першу дозу';

  @override
  String get couldNotLoadDoses => 'Не вдалося завантажити дози.';

  @override
  String get correctDose => 'Виправити дозу';

  @override
  String get deleteDoseTitle => 'Видалити цю дозу?';

  @override
  String get deleteDoseTooltip => 'Видалити дозу';

  @override
  String get couldNotLoadDose => 'Не вдалося завантажити цю дозу.';

  @override
  String get registerMedicineFirst => 'Щоб записати дозу, спершу додайте ліки.';

  @override
  String get addAMedicine => 'Додати ліки';

  @override
  String get medicineLabel => 'Ліки';

  @override
  String get medicineUnavailable => 'Ліки недоступні';

  @override
  String get chooseMedicineHint => 'Виберіть ліки';

  @override
  String get amountLabel => 'Кількість';

  @override
  String get dateTimeLabel => 'Дата й час';

  @override
  String get changeDate => 'Змінити дату';

  @override
  String get changeTime => 'Змінити час';

  @override
  String get couldNotDeleteDose =>
      'Не вдалося видалити дозу. Спробуйте ще раз.';

  @override
  String get couldNotSaveDose => 'Не вдалося зберегти дозу. Спробуйте ще раз.';

  @override
  String get noMedicineChosen => 'Виберіть ліки.';

  @override
  String get invalidAmount => 'Кількість має бути додатним числом мг.';

  @override
  String get futureTime => 'Дозу можна записати лише на час, який уже минув.';

  @override
  String get couldNotLoadRecords => 'Не вдалося завантажити ваші записи.';

  @override
  String get nothingToEstimate =>
      'Немає чого оцінювати, доки ви не додасте ліки.';

  @override
  String get noDoseYet => 'Ще не записано жодної дози';

  @override
  String get backToNow => 'Повернутися до зараз';

  @override
  String get noFutureDoses =>
      'Майбутні дози не передбачаються. Рахуються лише вже записані дози.';

  @override
  String get now => 'Зараз';

  @override
  String get pickedMoment => 'Вибраний момент';

  @override
  String estimateRowDetails(String halfLife, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дози',
      many: '$count доз',
      few: '$count дози',
      one: '$count дозу',
    );
    return 'Період напіввиведення $halfLife · враховано $_temp0';
  }

  @override
  String get approximationNotice =>
      'Ці значення — наближена оцінка за простою моделлю періоду напіввиведення, а не виміряні величини і не медична порада.';

  @override
  String get approximationNoticeEnlarged =>
      'Не медична порада. Ці значення — наближена оцінка за простою моделлю періоду напіввиведення, а не виміряні величини.';
}
