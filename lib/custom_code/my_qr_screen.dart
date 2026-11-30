import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '/app_state.dart';
import '/custom_code/access_ui.dart' show readingDirection, tr;
import '/custom_code/auth_session.dart';
import '/custom_code/pay_request_api.dart' show personLinkFor;
import '/custom_code/pay_request_flow.dart' show PayRequestQrView;
import '/custom_code/pay_request_screens.dart';

const _ink = Color(0xFF111111);
const _muted = Color(0xFF6B6B72);
const _page = Color(0xFFF5F5F7);

TextStyle _type(
  double size, {
  FontWeight weight = FontWeight.w500,
  Color color = _ink,
  double? height,
  double spacing = 0,
}) =>
    GoogleFonts.montserrat(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: spacing,
    );

/// The person's own QR, and the way to read somebody else's.
///
/// The QR carries the person's username and nothing else, so it is the same every time
/// it is opened — print it, screenshot it, pin it on the counter. It is also kept on the
/// phone once the username has been read, so it opens at once, offline too. Whoever scans
/// it is shown the name HAAT holds for that username, never one the QR claims, and then
/// chooses an amount to send.
///
/// Below it, Scan QR opens the camera and Upload QR reads one from a photo; both take a
/// person's QR or another business's payment request.
class MyQrScreen extends StatefulWidget {
  const MyQrScreen({super.key});

  @override
  State<MyQrScreen> createState() => _MyQrScreenState();
}

class _MyQrScreenState extends State<MyQrScreen> {
  String? _username;
  String _name = '';
  String _logoUrl = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  static String _cacheKey(String userId) => 'haat_my_qr_username_$userId';

  Future<void> _load() async {
    setState(() => _loading = true);
    final session = AuthSession.instance;
    final app = FFAppState();

    final profile = session.profile ?? await session.refreshProfile();
    final userId = profile?.userId ?? '';
    final prefs = await SharedPreferences.getInstance();

    String? known(String? value) {
      final text = value?.trim().toLowerCase() ?? '';
      return text.isEmpty ? null : text;
    }

    var username = known(session.username) ??
        known(app.username) ??
        (userId.isEmpty ? null : known(prefs.getString(_cacheKey(userId))));
    if (username == null) {
      await session.refreshCredentials();
      username = known(session.username);
    }
    // Kept, so the QR is there the next time without asking anyone.
    if (username != null && userId.isNotEmpty) {
      await prefs.setString(_cacheKey(userId), username);
    }

    if (!mounted) return;
    final fullName = profile?.fullName?.trim() ?? '';
    setState(() {
      _username = username;
      _name = fullName.isNotEmpty ? fullName : app.displayName.trim();
      _logoUrl = app.businessLogoUrl;
      _loading = false;
    });
  }

  Future<void> _scan() async {
    final scanned = await Navigator.of(context).push<ScanResult>(
      MaterialPageRoute(builder: (_) => const PayScannerScreen()),
    );
    if (scanned != null && mounted) openScanned(context, scanned);
  }

  Future<void> _upload() async {
    final scanned = await readQrFromPhotos(context);
    if (scanned != null && mounted) openScanned(context, scanned);
  }

  @override
  Widget build(BuildContext context) {
    final username = _username;

    return Directionality(
      textDirection: readingDirection,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: _page,
          body: Stack(
            children: [
              // The same top image as the app's other pages.
              Container(
                width: double.infinity,
                height: 162,
                decoration: const BoxDecoration(
                  image: DecorationImage(
                    fit: BoxFit.cover,
                    image: AssetImage('assets/images/GrayPageBg.png'),
                  ),
                ),
              ),
              Column(
                children: [
                  _Header(title: tr('My QR', 'رمزي')),
                  Expanded(
                    child: _loading
                        ? const Center(
                            child: SizedBox(
                              width: 26,
                              height: 26,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: _ink,
                              ),
                            ),
                          )
                        : username == null
                            ? _NoUsername(onRetry: _load)
                            : _QrBody(
                                name: _name,
                                username: username,
                                logoUrl: _logoUrl,
                              ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: _PillButton(
                              icon: Icons.qr_code_scanner_rounded,
                              label: tr('Scan QR', 'مسح الرمز'),
                              onTap: _scan,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _PillButton(
                              icon: Icons.photo_library_outlined,
                              label: tr('Upload QR', 'رفع الرمز'),
                              onTap: _upload,
                              quiet: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The back arrow and the centred title, over the page's top image.
class _Header extends StatelessWidget {
  const _Header({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(17, 67, 17, 0),
        child: Row(
          children: [
            InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Navigator.of(context).maybePop(),
              child: const SizedBox(
                width: 24,
                height: 24,
                child: Icon(Icons.arrow_back_rounded, size: 24, color: _ink),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: _type(15, weight: FontWeight.w500, spacing: -0.15),
              ),
            ),
            const SizedBox(width: 12),
            const SizedBox(width: 24),
          ],
        ),
      );
}

/// One white block of the page: a small label over a figure. Square-cornered, a few
/// pixels from the next.
class _Block extends StatelessWidget {
  const _Block({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label.toUpperCase(),
              style: _type(11, spacing: 0.55, height: 16 / 11),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                textDirection: TextDirection.ltr,
                style: _type(24,
                    weight: FontWeight.w700, spacing: -0.6, height: 1.2),
              ),
            ),
          ],
        ),
      );
}

class _QrBody extends StatelessWidget {
  const _QrBody({
    required this.name,
    required this.username,
    required this.logoUrl,
  });

  final String name;
  final String username;
  final String logoUrl;

  String get _initials {
    final words =
        name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return username.substring(0, 1).toUpperCase();
    if (words.length == 1) return words.first[0].toUpperCase();

    return '${words.first[0]}${words.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final qr = (width - 40 - 2 * 24).clamp(176.0, 216.0);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 58, 20, 16),
      child: Column(
        children: [
          SizedBox(
            width: 220,
            child: Text(
              tr('Anyone on HAAT can scan this to send you money.',
                  'يمكن لأي شخص على هات مسح هذا الرمز لإرسال المال إليك.'),
              textAlign: TextAlign.center,
              style: _type(14,
                  weight: FontWeight.w400,
                  color: const Color(0x73000000),
                  height: 18 / 14),
            ),
          ),
          const SizedBox(height: 40),
          _Block(label: tr('Username', 'اسم المستخدم'), value: '@$username'),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 36),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
            ),
            alignment: Alignment.center,
            child: PayRequestQrView(
              size: qr,
              request: {
                'link': personLinkFor(username),
                'logoUrl': logoUrl,
                'initials': _initials,
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NoUsername extends StatelessWidget {
  const _NoUsername({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.qr_code_2_rounded, size: 44, color: _muted),
              const SizedBox(height: 16),
              Text(
                tr('Your QR isn’t ready', 'رمزك غير جاهز'),
                textAlign: TextAlign.center,
                style: _type(17, weight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                tr('We couldn’t read your username. Check your connection and try again.',
                    'تعذّر قراءة اسم المستخدم. تحقق من الاتصال وحاول مرة أخرى.'),
                textAlign: TextAlign.center,
                style: _type(13, color: _muted, height: 1.5),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: onRetry,
                child: Text(tr('Try again', 'حاول مرة أخرى'),
                    style: _type(14, weight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      );
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.quiet = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// An outline rather than ink: the second of two actions.
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final onInk = quiet ? _ink : Colors.white;

    return Material(
      color: quiet ? const Color(0x0D000000) : _ink,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 50,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: onInk),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _type(15, weight: FontWeight.w500, color: onInk),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
