// Automatic FlutterFlow imports
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/custom_code/actions/index.dart'; // Imports custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

/// The top of a brand's store screen: [colorHex] at the top, fading to white, with the
/// HAAT pattern showing through it.
///
/// The colour comes from the back office (`brandColor`, picked from its palette), so a new
/// brand needs no new picture. The pattern is one transparent overlay, `BrandPattern.png`,
/// that supplies only the shape and its fade; it is recoloured in a shade of [colorHex]
/// (see [_patternFilter]) so every brand gets its own tone. [colorHex] that is empty or not `#RRGGBB` draws
/// a neutral grey.
class BrandHeaderBackdrop extends StatefulWidget {
  const BrandHeaderBackdrop({
    super.key,
    this.width,
    this.height,
    this.colorHex,
  });

  final double? width;
  final double? height;
  final String? colorHex;

  @override
  State<BrandHeaderBackdrop> createState() => _BrandHeaderBackdropState();
}

class _BrandHeaderBackdropState extends State<BrandHeaderBackdrop> {
  static const Color _fallback = Color(0xFF8C8C8C);

  static Color _parse(String? hex) {
    final digits = (hex ?? '').trim().replaceFirst('#', '');
    if (digits.length != 6) return _fallback;
    final value = int.tryParse(digits, radix: 16);

    return value == null ? _fallback : Color(0xFF000000 | value);
  }

  /// The pattern in the brand's own hue: a deeper shade on a light colour (yellow gives
  /// orange strokes), a lighter tint on a dark one (blue gives pale blue strokes). The
  /// picture only supplies the shape and its fade; its alpha is boosted so the strokes read.
  static ColorFilter _patternFilter(Color base) {
    final Color tone;
    if (base.computeLuminance() > 0.4) {
      final hsl = HSLColor.fromColor(base);
      tone = hsl
          .withLightness((hsl.lightness * 0.7).clamp(0.0, 1.0))
          .withSaturation((hsl.saturation * 1.1).clamp(0.0, 1.0))
          .toColor();
    } else {
      tone = Color.lerp(base, Colors.white, 0.75)!;
    }

    return ColorFilter.matrix(<double>[
      0, 0, 0, 0, tone.r * 255, //
      0, 0, 0, 0, tone.g * 255,
      0, 0, 0, 0, tone.b * 255,
      0, 0, 0, 2.2, 0,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final base = _parse(widget.colorHex);

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  base,
                  Color.lerp(base, Colors.white, 0.55)!,
                  Colors.white,
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
          ColorFiltered(
            colorFilter: _patternFilter(base),
            child: Image.asset(
              'assets/images/BrandPattern.png',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
          ),
        ],
      ),
    );
  }
}
