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
int loopStart(List<dynamic>? banners) {
// The page to start on in loopBanners(): the first banner, in the middle of the loop so
// it can be swiped back as well as forward.
  final count = banners?.length ?? 0;
  if (count < 2) return 0;
  return ((2000 / count).ceil() ~/ 2) * count;
}
