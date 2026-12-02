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
List<dynamic> loopBanners(List<dynamic>? banners) {
// The banners repeated end to end (about 2000 pages), so the pager can always go on to the
// right: after the last banner the first one comes in again.
  final list = banners ?? const <dynamic>[];
  if (list.length < 2) return list.toList();
  final rounds = (2000 / list.length).ceil();
  return [for (var i = 0; i < rounds; i++) ...list];
}
