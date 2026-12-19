// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Medicine level tracker';

  @override
  String get decimalSeparator => '.';

  @override
  String amountMg(String amount) {
    return '$amount mg';
  }

  @override
  String get unitMg => 'mg';

  @override
  String get remainingMoreThanMax => 'more than 1,000,000 mg';

  @override
  String get remainingLessThanMin => 'less than 0.01 mg';

  @override
  String halfLifeHours(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$amount hours',
      one: '$amount hour',
    );
    return '$_temp0';
  }

  @override
  String halfLifeHoursFraction(String amount) {
    return '$amount hours';
  }

  @override
  String halfLifeDays(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$amount days',
      one: '$amount day',
    );
    return '$_temp0';
  }

  @override
  String halfLifeDaysFraction(String amount) {
    return '$amount days';
  }

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get tryAgain => 'Try again';

  @override
  String get medicineSaved => 'Medicine saved';

  @override
  String get doseSaved => 'Dose saved';

  @override
  String get doseDeleted => 'Dose deleted';

  @override
  String get medicinesTitle => 'Medicines';

  @override
  String get remainingAmountsTitle => 'Remaining amounts';

  @override
  String get logDose => 'Log a Dose';

  @override
  String get addMedicine => 'Add Medicine';

  @override
  String get noMedicineYet => 'No Medicine registered yet';

  @override
  String get addFirstMedicine => 'Add your first Medicine';

  @override
  String get couldNotLoadMedicines => 'Couldn\'t load your Medicines.';

  @override
  String get backupWarning =>
      'Your Medicines may be included in iCloud backups.';

  @override
  String get editMedicine => 'Edit Medicine';

  @override
  String get couldNotLoadMedicine => 'Couldn\'t load this Medicine.';

  @override
  String get nameLabel => 'Name';

  @override
  String get halfLifeLabel => 'Half-life';

  @override
  String get hours => 'Hours';

  @override
  String get days => 'Days';

  @override
  String get couldNotSaveMedicine =>
      'Couldn\'t save your Medicine. Please try again.';

  @override
  String get invalidName =>
      'The name is required and can be at most 100 characters.';

  @override
  String get invalidHalfLife =>
      'The Half-life must be a positive number of hours or days.';

  @override
  String get duplicateName => 'A Medicine with that name already exists.';

  @override
  String get deleteMedicineTooltip => 'Delete Medicine';

  @override
  String deleteMedicineTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String deleteMedicineDoses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Its $count Doses will also be deleted.',
      one: 'Its 1 Dose will also be deleted.',
      zero: 'It has no Doses.',
    );
    return '$_temp0';
  }

  @override
  String get couldNotDeleteMedicine =>
      'Couldn\'t delete the Medicine. Try again.';

  @override
  String noDoseYetFor(String name) {
    return 'No Dose logged yet for $name';
  }

  @override
  String get logFirstDose => 'Log the first Dose';

  @override
  String get couldNotLoadDoses => 'Couldn\'t load the Doses.';

  @override
  String get correctDose => 'Correct Dose';

  @override
  String get deleteDoseTitle => 'Delete this Dose?';

  @override
  String get deleteDoseTooltip => 'Delete Dose';

  @override
  String get couldNotLoadDose => 'Couldn\'t load this Dose.';

  @override
  String get registerMedicineFirst =>
      'Register a Medicine first to log a Dose.';

  @override
  String get addAMedicine => 'Add a Medicine';

  @override
  String get medicineLabel => 'Medicine';

  @override
  String get medicineUnavailable => 'Medicine unavailable';

  @override
  String get chooseMedicineHint => 'Choose a Medicine';

  @override
  String get amountLabel => 'Amount';

  @override
  String get dateTimeLabel => 'Date and time';

  @override
  String get changeDate => 'Change date';

  @override
  String get changeTime => 'Change time';

  @override
  String get couldNotDeleteDose => 'Couldn\'t delete the Dose. Try again.';

  @override
  String get couldNotSaveDose => 'Couldn\'t save the Dose. Try again.';

  @override
  String get noMedicineChosen => 'Choose a Medicine.';

  @override
  String get invalidAmount => 'The amount must be a positive number of mg.';

  @override
  String get futureTime =>
      'A Dose can only be logged for a time that has already passed.';

  @override
  String get couldNotLoadRecords => 'Couldn\'t load your records.';

  @override
  String get nothingToEstimate =>
      'Nothing to estimate until you register a Medicine.';

  @override
  String get noDoseYet => 'No Dose logged yet';

  @override
  String get backToNow => 'Back to now';

  @override
  String get noFutureDoses =>
      'No future Doses are assumed. Only Doses already logged are counted.';

  @override
  String get now => 'Now';

  @override
  String get pickedMoment => 'Picked moment';

  @override
  String estimateRowDetails(String halfLife, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Doses',
      one: '1 Dose',
    );
    return 'Half-life $halfLife · $_temp0 counted';
  }

  @override
  String get approximationNotice =>
      'These amounts are approximations from a simple half-life model, not measured values and not medical advice.';

  @override
  String get approximationNoticeEnlarged =>
      'Not medical advice. These amounts are approximations from a simple half-life model, not measured values.';
}
