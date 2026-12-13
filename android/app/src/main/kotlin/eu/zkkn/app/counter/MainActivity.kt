package eu.zkkn.app.counter

import androidx.core.text.util.LocalePreferences
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Answers lib/utils/first_day_of_week.dart
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "eu.zkkn.app.counter/locale")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // "sun", "mon" ... "sat": the day chosen in the regional preferences
                    // of Android 14+, otherwise the default of the system locale
                    "getFirstDayOfWeek" -> result.success(LocalePreferences.getFirstDayOfWeek())
                    else -> result.notImplemented()
                }
            }
    }
}
