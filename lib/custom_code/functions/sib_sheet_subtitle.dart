import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:timeago/timeago.dart' as timeago;
import '/flutter_flow/custom_functions.dart';
import '/flutter_flow/lat_lng.dart';
import '/flutter_flow/place.dart';
import '/flutter_flow/uploaded_file.dart';
import '/flutter_flow/ff_builtin_enums.dart';

/// What the Transfer sheet says under "To my bank account": that no bank account is
/// linked yet, or the bank's customer number (CIF) with all but its last four digits
/// hidden. A server that does not send the CIF gets the bank and account instead.
String? sibSheetSubtitle(
  String? account,
  String? bank,
  String? cif,
) {
  if ((account ?? '').isEmpty) return 'Not linked · Link your SIB account';
  final number = cif ?? '';
  if (number.isEmpty) return '${bank ?? ''} · $account';
  final last = number.length > 4 ? number.substring(number.length - 4) : number;
  return 'CIF : •••$last';
}
