import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:notice_board/app.dart';
import 'package:notice_board/features/notices/data/notice_data_overrides.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Composition root: the only place that wires the data layer into the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  await initializeDateFormatting();
  final prefs = await SharedPreferences.getInstance();

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('bn')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      child: ProviderScope(
        overrides: noticeDataOverrides(prefs),
        child: const NoticeApp(),
      ),
    ),
  );
}
