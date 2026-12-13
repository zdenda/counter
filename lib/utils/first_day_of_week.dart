import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';


/// The first day of the week as it is set in Android.
///
/// Android 14 and newer let the user choose it in Settings > System >
/// Languages > Regional preferences. Without a choice, and on older versions,
/// Android answers with the default of the system locale. Flutter does not
/// pass this to Dart, so `MainActivity` answers on a method channel.
class SystemFirstDayOfWeek {

  static const MethodChannel channel = MethodChannel('eu.zkkn.app.counter/locale');

  // Android's codes of the days, in the order of the indexes below
  static const List<String> _codes = ['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat'];

  /// The day as [MaterialLocalizations.firstDayOfWeekIndex] counts it:
  /// 0 is Sunday, 1 is Monday and so on up to 6, Saturday.
  ///
  /// Null when the platform gives no usable answer.
  static Future<int?> index() async {
    try {
      return indexOf(await channel.invokeMethod<String>('getFirstDayOfWeek'));
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Turns Android's code of a day, "sun", "mon" … "sat", into its index.
  static int? indexOf(String? code) {
    final int index = code == null ? -1 : _codes.indexOf(code);
    return index < 0 ? null : index;
  }

}


/// Material's built-in English texts with another first day of the week.
///
/// The date picker takes the first day of the week from
/// [MaterialLocalizations] and from nowhere else.
class FirstDayOfWeekLocalizationsDelegate extends LocalizationsDelegate<MaterialLocalizations> {
  final int firstDayOfWeekIndex;

  const FirstDayOfWeekLocalizationsDelegate(this.firstDayOfWeekIndex);

  @override
  bool isSupported(Locale locale) => DefaultMaterialLocalizations.delegate.isSupported(locale);

  @override
  Future<MaterialLocalizations> load(Locale locale) {
    return SynchronousFuture<MaterialLocalizations>(
        _FirstDayOfWeekLocalizations(firstDayOfWeekIndex));
  }

  @override
  bool shouldReload(FirstDayOfWeekLocalizationsDelegate old) =>
      old.firstDayOfWeekIndex != firstDayOfWeekIndex;
}


class _FirstDayOfWeekLocalizations extends DefaultMaterialLocalizations {
  @override
  final int firstDayOfWeekIndex;

  const _FirstDayOfWeekLocalizations(this.firstDayOfWeekIndex);
}
