/// Every screen path in the app (ADR-0004, dose-log ADR-0003).
///
/// Features navigate to each other's screens by these paths only, never by
/// importing another feature's widgets: `medicines` opens a Dose history
/// without importing `doses`.
abstract final class AppPaths {
  /// SCR-01 Medicines list, the home screen.
  static const list = '/';

  /// SCR-02 Medicine form, add mode.
  static const addMedicine = '/medicines/new';

  /// SCR-02 Medicine form, edit mode.
  static String editMedicine(String id) => '/medicines/$id/edit';

  /// SCR-03 Dose history of one Medicine.
  static String doseHistory(String medicineId) =>
      '/medicines/$medicineId/doses';

  /// SCR-04 Dose form, log mode; [medicineId] is the Medicine chosen up front.
  static String logDose({String? medicineId}) => medicineId == null
      ? '/doses/new'
      : '/doses/new?medicine=${Uri.encodeQueryComponent(medicineId)}';

  /// SCR-04 Dose form, correct mode.
  static String correctDose(String doseId) => '/doses/$doseId/edit';

  /// SCR-07 Estimate view: the Remaining amounts.
  static const estimate = '/estimate';
}
