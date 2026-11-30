// Automatic FlutterFlow imports
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/actions/index.dart'; // Imports other custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom action code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import '/custom_code/pay_request_screens.dart';

/// Opens the scanner for a HAAT QR — another business's payment request, or a person's
/// standing QR. What it reads is only a code or a username: who is paid and how much
/// come from HAAT, and nothing is paid until approved.
Future haatOpenPayScanner(BuildContext context) async {
  final scanned = await Navigator.of(context).push<ScanResult>(
    MaterialPageRoute(builder: (_) => const PayScannerScreen()),
  );
  if (scanned != null && context.mounted) openScanned(context, scanned);
}
