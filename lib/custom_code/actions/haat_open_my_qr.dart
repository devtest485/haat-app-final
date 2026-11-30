// Automatic FlutterFlow imports
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/actions/index.dart'; // Imports other custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom action code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import '/custom_code/my_qr_screen.dart';

/// Opens the person's own standing QR, with the buttons to scan or upload someone
/// else's below it.
Future haatOpenMyQr(BuildContext context) async {
  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const MyQrScreen()),
  );
}
