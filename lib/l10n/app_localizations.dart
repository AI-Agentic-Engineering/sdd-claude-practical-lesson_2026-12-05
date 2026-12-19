import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_uk.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('uk'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Medicine level tracker'**
  String get appTitle;

  /// The decimal separator used to show numbers (1.5 in English, 1,5 in Ukrainian). Typed input accepts both '.' and ','.
  ///
  /// In en, this message translates to:
  /// **'.'**
  String get decimalSeparator;

  /// An amount in milligrams. amount is already formatted with the locale's decimal separator.
  ///
  /// In en, this message translates to:
  /// **'{amount} mg'**
  String amountMg(String amount);

  /// The milligram unit shown after the Dose amount field.
  ///
  /// In en, this message translates to:
  /// **'mg'**
  String get unitMg;

  /// A Remaining amount above 1,000,000 mg.
  ///
  /// In en, this message translates to:
  /// **'more than 1,000,000 mg'**
  String get remainingMoreThanMax;

  /// A Remaining amount below 0.01 mg.
  ///
  /// In en, this message translates to:
  /// **'less than 0.01 mg'**
  String get remainingLessThanMin;

  /// A whole-number Half-life in hours. count selects the plural form; amount is the number as shown.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{amount} hour} other{{amount} hours}}'**
  String halfLifeHours(int count, String amount);

  /// A fractional Half-life in hours, such as 1.5 hours.
  ///
  /// In en, this message translates to:
  /// **'{amount} hours'**
  String halfLifeHoursFraction(String amount);

  /// A whole-number Half-life in days. count selects the plural form; amount is the number as shown.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{amount} day} other{{amount} days}}'**
  String halfLifeDays(int count, String amount);

  /// A fractional Half-life in days, such as 1.5 days.
  ///
  /// In en, this message translates to:
  /// **'{amount} days'**
  String halfLifeDaysFraction(String amount);

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @medicineSaved.
  ///
  /// In en, this message translates to:
  /// **'Medicine saved'**
  String get medicineSaved;

  /// No description provided for @doseSaved.
  ///
  /// In en, this message translates to:
  /// **'Dose saved'**
  String get doseSaved;

  /// No description provided for @doseDeleted.
  ///
  /// In en, this message translates to:
  /// **'Dose deleted'**
  String get doseDeleted;

  /// No description provided for @medicinesTitle.
  ///
  /// In en, this message translates to:
  /// **'Medicines'**
  String get medicinesTitle;

  /// No description provided for @remainingAmountsTitle.
  ///
  /// In en, this message translates to:
  /// **'Remaining amounts'**
  String get remainingAmountsTitle;

  /// No description provided for @logDose.
  ///
  /// In en, this message translates to:
  /// **'Log a Dose'**
  String get logDose;

  /// No description provided for @addMedicine.
  ///
  /// In en, this message translates to:
  /// **'Add Medicine'**
  String get addMedicine;

  /// No description provided for @noMedicineYet.
  ///
  /// In en, this message translates to:
  /// **'No Medicine registered yet'**
  String get noMedicineYet;

  /// No description provided for @addFirstMedicine.
  ///
  /// In en, this message translates to:
  /// **'Add your first Medicine'**
  String get addFirstMedicine;

  /// No description provided for @couldNotLoadMedicines.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your Medicines.'**
  String get couldNotLoadMedicines;

  /// No description provided for @backupWarning.
  ///
  /// In en, this message translates to:
  /// **'Your Medicines may be included in iCloud backups.'**
  String get backupWarning;

  /// No description provided for @editMedicine.
  ///
  /// In en, this message translates to:
  /// **'Edit Medicine'**
  String get editMedicine;

  /// No description provided for @couldNotLoadMedicine.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this Medicine.'**
  String get couldNotLoadMedicine;

  /// No description provided for @nameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get nameLabel;

  /// No description provided for @halfLifeLabel.
  ///
  /// In en, this message translates to:
  /// **'Half-life'**
  String get halfLifeLabel;

  /// No description provided for @hours.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get hours;

  /// No description provided for @days.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get days;

  /// No description provided for @couldNotSaveMedicine.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your Medicine. Please try again.'**
  String get couldNotSaveMedicine;

  /// No description provided for @invalidName.
  ///
  /// In en, this message translates to:
  /// **'The name is required and can be at most 100 characters.'**
  String get invalidName;

  /// No description provided for @invalidHalfLife.
  ///
  /// In en, this message translates to:
  /// **'The Half-life must be a positive number of hours or days.'**
  String get invalidHalfLife;

  /// No description provided for @duplicateName.
  ///
  /// In en, this message translates to:
  /// **'A Medicine with that name already exists.'**
  String get duplicateName;

  /// No description provided for @deleteMedicineTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete Medicine'**
  String get deleteMedicineTooltip;

  /// No description provided for @deleteMedicineTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deleteMedicineTitle(String name);

  /// The warning before a Medicine is deleted together with its Doses.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{It has no Doses.} =1{Its 1 Dose will also be deleted.} other{Its {count} Doses will also be deleted.}}'**
  String deleteMedicineDoses(int count);

  /// No description provided for @couldNotDeleteMedicine.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the Medicine. Try again.'**
  String get couldNotDeleteMedicine;

  /// No description provided for @noDoseYetFor.
  ///
  /// In en, this message translates to:
  /// **'No Dose logged yet for {name}'**
  String noDoseYetFor(String name);

  /// No description provided for @logFirstDose.
  ///
  /// In en, this message translates to:
  /// **'Log the first Dose'**
  String get logFirstDose;

  /// No description provided for @couldNotLoadDoses.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the Doses.'**
  String get couldNotLoadDoses;

  /// No description provided for @correctDose.
  ///
  /// In en, this message translates to:
  /// **'Correct Dose'**
  String get correctDose;

  /// No description provided for @deleteDoseTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this Dose?'**
  String get deleteDoseTitle;

  /// No description provided for @deleteDoseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete Dose'**
  String get deleteDoseTooltip;

  /// No description provided for @couldNotLoadDose.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this Dose.'**
  String get couldNotLoadDose;

  /// No description provided for @registerMedicineFirst.
  ///
  /// In en, this message translates to:
  /// **'Register a Medicine first to log a Dose.'**
  String get registerMedicineFirst;

  /// No description provided for @addAMedicine.
  ///
  /// In en, this message translates to:
  /// **'Add a Medicine'**
  String get addAMedicine;

  /// No description provided for @medicineLabel.
  ///
  /// In en, this message translates to:
  /// **'Medicine'**
  String get medicineLabel;

  /// No description provided for @medicineUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Medicine unavailable'**
  String get medicineUnavailable;

  /// No description provided for @chooseMedicineHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a Medicine'**
  String get chooseMedicineHint;

  /// No description provided for @amountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amountLabel;

  /// No description provided for @dateTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Date and time'**
  String get dateTimeLabel;

  /// No description provided for @changeDate.
  ///
  /// In en, this message translates to:
  /// **'Change date'**
  String get changeDate;

  /// No description provided for @changeTime.
  ///
  /// In en, this message translates to:
  /// **'Change time'**
  String get changeTime;

  /// No description provided for @couldNotDeleteDose.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the Dose. Try again.'**
  String get couldNotDeleteDose;

  /// No description provided for @couldNotSaveDose.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the Dose. Try again.'**
  String get couldNotSaveDose;

  /// No description provided for @noMedicineChosen.
  ///
  /// In en, this message translates to:
  /// **'Choose a Medicine.'**
  String get noMedicineChosen;

  /// No description provided for @invalidAmount.
  ///
  /// In en, this message translates to:
  /// **'The amount must be a positive number of mg.'**
  String get invalidAmount;

  /// No description provided for @futureTime.
  ///
  /// In en, this message translates to:
  /// **'A Dose can only be logged for a time that has already passed.'**
  String get futureTime;

  /// No description provided for @couldNotLoadRecords.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your records.'**
  String get couldNotLoadRecords;

  /// No description provided for @nothingToEstimate.
  ///
  /// In en, this message translates to:
  /// **'Nothing to estimate until you register a Medicine.'**
  String get nothingToEstimate;

  /// No description provided for @noDoseYet.
  ///
  /// In en, this message translates to:
  /// **'No Dose logged yet'**
  String get noDoseYet;

  /// No description provided for @backToNow.
  ///
  /// In en, this message translates to:
  /// **'Back to now'**
  String get backToNow;

  /// No description provided for @noFutureDoses.
  ///
  /// In en, this message translates to:
  /// **'No future Doses are assumed. Only Doses already logged are counted.'**
  String get noFutureDoses;

  /// No description provided for @now.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get now;

  /// No description provided for @pickedMoment.
  ///
  /// In en, this message translates to:
  /// **'Picked moment'**
  String get pickedMoment;

  /// What a Remaining amount is based on.
  ///
  /// In en, this message translates to:
  /// **'Half-life {halfLife} · {count, plural, =1{1 Dose} other{{count} Doses}} counted'**
  String estimateRowDetails(String halfLife, int count);

  /// No description provided for @approximationNotice.
  ///
  /// In en, this message translates to:
  /// **'These amounts are approximations from a simple half-life model, not measured values and not medical advice.'**
  String get approximationNotice;

  /// The approximation notice at an enlarged text size: the safety clause comes first.
  ///
  /// In en, this message translates to:
  /// **'Not medical advice. These amounts are approximations from a simple half-life model, not measured values.'**
  String get approximationNoticeEnlarged;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'uk'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'uk':
      return AppLocalizationsUk();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
