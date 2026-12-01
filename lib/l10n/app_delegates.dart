import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'gen/app_localizations.dart';

/// Lokalisierungs-Delegaten der App. Ersetzt `AppLocalizations.localizationsDelegates`: Die erzeugte Liste nennt die
/// Klassen aus `flutter_localizations`, die Widgets aus `material_ui` und `cupertino_ui` suchen aber die Delegaten
/// dieser Pakete (#663).
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];
