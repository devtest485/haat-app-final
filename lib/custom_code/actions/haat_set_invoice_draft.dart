// Automatic FlutterFlow imports
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/actions/index.dart'; // Imports other custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom action code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import '/custom_code/pay_request_flow.dart';

/// Keeps who [amount] is billed to and in how many days it is due, for the link page
/// that follows: a link made for that amount is then an invoice, with the invoice
/// number and the due day.
///
/// Returns an empty string when it was kept, or a sentence to show when it was not.
Future<String> haatSetInvoiceDraft(
  String? amount,
  String? customer,
  String? dueDays,
) async =>
    InvoiceDraft.set(amount, customer, dueDays);
