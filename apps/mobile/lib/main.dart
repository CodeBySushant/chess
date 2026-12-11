import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/storage/prefs.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerAssetLicences();
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
      child: const KingsideApp(),
    ),
  );
  _precachePieces();
}

/// Parse the piece SVGs once up front so the first board doesn't stutter.
void _precachePieces() {
  for (final side in const ['w', 'b']) {
    for (final kind in const ['P', 'N', 'B', 'R', 'Q', 'K']) {
      final loader = SvgAssetLoader('assets/pieces/cburnett/$side$kind.svg');
      svg.cache.putIfAbsent(loader.cacheKey(null), () => loader.loadBytes(null));
    }
  }
}

/// Credits for bundled third-party artwork, shown on the Licences page.
void _registerAssetLicences() {
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(
      ['Chess pieces: cburnett'],
      'Chess piece artwork by Colin M.L. Burnett, licensed under CC BY-SA 3.0 '
      '(https://creativecommons.org/licenses/by-sa/3.0/). Used unmodified.',
    );
    yield LicenseEntryWithLineBreaks(['Outfit font'], await rootBundle.loadString('assets/fonts/OFL-Outfit.txt'));
    yield const LicenseEntryWithLineBreaks(
      ['Puzzles: Lichess puzzle database'],
      'Puzzles from the Lichess open database (https://database.lichess.org), '
      'released under CC0 1.0. Thank you, Lichess.',
    );
  });
}
