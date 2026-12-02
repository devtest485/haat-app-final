import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '/custom_code/auth_session.dart';
import '/custom_code/marketplace_data.dart' show marketText;
import '/flutter_flow/flutter_flow_theme.dart';

/// The parts the roles, approval and audit screens share, so that they look like the
/// payout screen they sit beside: the same type, the same white cards on the page
/// background, the same black pill for the main action.

/// The language the signed-in person reads the app in: `en` or `ar`.
String get languageNow => AuthSession.instance.languageCode;

/// Which way the page reads: right to left in Arabic.
TextDirection get readingDirection =>
    languageNow == 'ar' ? TextDirection.rtl : TextDirection.ltr;

/// Whether the signed-in person holds [permission] right now, read from the server and
/// not from the token. False when it cannot be read: a control is only ever shown on a
/// yes, and the server checks again whatever the screen offered.
Future<bool> holds(String permission) async {
  final mine = await AuthSession.instance.access.mine();

  return (mine.valueOrNull ?? const <String>[]).contains(permission);
}

/// [en] or [ar], by the language in use. New screens write both side by side, as the
/// marketplace does, rather than keeping a table of strings somewhere else.
String tr(String en, String ar) => marketText(languageNow, en, ar);

TextStyle inter(double size,
        {FontWeight weight = FontWeight.w400, Color? color}) =>
    GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color ?? Colors.black,
    );

const Color mutedInk = Color(0x99000000);
const Color fieldFill = Color(0xFFF5F5F7);
const Color hairline = Color(0xFFE8E8EC);
const Color accentGreen = Color(0xFF00794A);

/// A page of cards: the app bar, the page colour and pull-to-refresh, laid out the right
/// way round for the language in use.
class AccessPage extends StatelessWidget {
  const AccessPage({
    super.key,
    required this.title,
    required this.children,
    this.onRefresh,
    this.bottom,
  });

  final String title;
  final List<Widget> children;
  final Future<void> Function()? onRefresh;

  /// Pinned under the list, above the keyboard and the home bar: the page's main action.
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(15, 4, 15, 40),
      children: children,
    );

    return Directionality(
      textDirection: readingDirection,
      child: Scaffold(
        backgroundColor: theme.secondaryBackground,
        appBar: AppBar(
          backgroundColor: theme.secondaryBackground,
          elevation: 0,
          foregroundColor: Colors.black,
          title: Text(title, style: inter(18, weight: FontWeight.w600)),
        ),
        body: Column(
          children: [
            Expanded(
              child: onRefresh == null
                  ? list
                  : RefreshIndicator(onRefresh: onRefresh!, child: list),
            ),
            if (bottom != null)
              Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: hairline)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: bottom,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class AccessCard extends StatelessWidget {
  const AccessCard({super.key, required this.children, this.onTap});

  final List<Widget> children;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hairline),
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );

    return onTap == null ? card : GestureDetector(onTap: onTap, child: card);
  }
}

/// A line of small print above a field, or a group's heading.
class AccessLabel extends StatelessWidget {
  const AccessLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: inter(12, weight: FontWeight.w500, color: mutedInk)),
      );
}

class AccessNotice extends StatelessWidget {
  const AccessNotice(this.text, this.color, {super.key});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(text, style: inter(13, color: color)),
      );
}

/// The app's pill: black for the main action, an outline for the other.
class AccessButton extends StatelessWidget {
  const AccessButton(
    this.label, {
    super.key,
    required this.onTap,
    this.quiet = false,
    this.color,
  });

  final String label;

  /// Null greys the button out.
  final VoidCallback? onTap;
  final bool quiet;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final live = onTap != null;
    final ink = color ?? Colors.black;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50,
        width: double.infinity,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: quiet
              ? Colors.transparent
              : (live ? ink : const Color(0x28000000)),
          border: quiet
              ? Border.all(color: live ? ink : const Color(0x28000000))
              : null,
          borderRadius: BorderRadius.circular(106.67),
        ),
        child: Text(
          label,
          style: inter(
            16,
            weight: FontWeight.w600,
            color:
                quiet ? (live ? ink : const Color(0x44000000)) : Colors.white,
          ),
        ),
      ),
    );
  }
}

/// The app's toggle: a black track with a white thumb when on, a light track when off —
/// the one the Biometric login row and the Role & access sheet use.
class AccessSwitch extends StatelessWidget {
  const AccessSwitch({super.key, required this.value, this.onChanged});

  final bool value;

  /// Null greys the switch out.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => Switch.adaptive(
        value: value,
        onChanged: onChanged,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        activeTrackColor: Colors.black,
        activeThumbColor: Colors.white,
        inactiveTrackColor: const Color(0xFFE6E6EA),
        inactiveThumbColor: Colors.white,
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      );
}

/// A small coloured tag, as the payout list uses for a status.
class AccessPill extends StatelessWidget {
  const AccessPill(this.text, this.color, {super.key});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(100),
        ),
        child:
            Text(text, style: inter(12, weight: FontWeight.w600, color: color)),
      );
}

/// A label on the left and its figure on the right, for a summary.
class AccessRow extends StatelessWidget {
  const AccessRow(this.label, this.value, {super.key, this.strong = false});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: inter(13, color: mutedInk)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: inter(13,
                    weight: strong ? FontWeight.w700 : FontWeight.w500),
              ),
            ),
          ],
        ),
      );
}

/// A text field in the payout screen's style.
class AccessField extends StatelessWidget {
  const AccessField({
    super.key,
    required this.controller,
    required this.hint,
    this.number = false,
    this.lines = 1,
    this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final bool number;
  final int lines;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        onChanged: onChanged,
        minLines: lines,
        maxLines: lines,
        keyboardType: number
            ? const TextInputType.numberWithOptions(decimal: true)
            : (lines > 1 ? TextInputType.multiline : TextInputType.text),
        style: inter(15, weight: FontWeight.w500),
        decoration: InputDecoration(
          isDense: true,
          hintText: hint,
          hintStyle: inter(15, color: const Color(0x44000000)),
          filled: true,
          fillColor: fieldFill,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.black, width: 1.4),
          ),
        ),
      );
}
