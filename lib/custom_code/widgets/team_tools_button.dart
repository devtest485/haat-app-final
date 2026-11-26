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

import '/custom_code/access_ui.dart';
import '/custom_code/auth_session.dart';

/// The way from the Staff screen to what else managing a team involves: payout
/// approvals, the audit trail, refund limits and making a custom role.
///
/// Draws nothing but a gap until the person's access has been read, and nothing at all
/// but that gap when they hold none of the permissions behind these — so people who
/// cannot use them are never shown them. The server checks every one again.
class TeamToolsButton extends StatefulWidget {
  const TeamToolsButton({super.key, this.width, this.height, this.color});

  final double? width;
  final double? height;

  /// The icon's colour; the header's own white by default.
  final Color? color;

  @override
  State<TeamToolsButton> createState() => _TeamToolsButtonState();
}

class _Tool {
  const _Tool(this.icon, this.title, this.subtitle, this.open);

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget Function() open;
}

class _TeamToolsButtonState extends State<TeamToolsButton> {
  List<String> _mine = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await AuthSession.instance.access.mine();
    if (!mounted) return;

    setState(() => _mine = result.valueOrNull ?? const []);
  }

  List<_Tool> get _tools => [
        if (_mine.contains('payout:approve'))
          _Tool(
            Icons.task_alt_rounded,
            tr('Payout approvals', 'الموافقة على التحويلات'),
            tr('Approve or decline payouts your team asked for',
                'وافق على تحويلات طلبها فريقك أو ارفضها'),
            () => const PayoutApprovalsScreen(),
          ),
        if (_mine.contains('audit_log:read'))
          _Tool(
            Icons.history_rounded,
            tr('Audit trail', 'سجل التدقيق'),
            tr('What your team has done', 'ما قام به فريقك'),
            () => const AuditTrailScreen(),
          ),
        if (_mine.contains('role:read'))
          _Tool(
            Icons.payments_outlined,
            tr('Refund limits', 'حدود الاسترداد'),
            tr('The most each role can refund alone',
                'أقصى مبلغ يمكن لكل دور استرداده بمفرده'),
            () => const RefundLimitsScreen(),
          ),
        if (_mine.contains('role:create'))
          _Tool(
            Icons.admin_panel_settings_outlined,
            tr('New custom role', 'دور مخصص جديد'),
            tr('Choose what it can see and do', 'اختر ما يمكنه رؤيته وفعله'),
            () => const RoleEditorScreen(),
          ),
      ];

  Future<void> _show() async {
    final tools = _tools;
    final chosen = await showModalBottomSheet<_Tool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheet) => Directionality(
        textDirection: readingDirection,
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0x47000000),
                        borderRadius: BorderRadius.circular(100),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(tr('Team tools', 'أدوات الفريق'),
                      style: inter(18, weight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  for (final tool in tools)
                    InkWell(
                      onTap: () => Navigator.of(sheet).pop(tool),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: const BoxDecoration(
                                color: Color(0xFFF1F1F1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(tool.icon, size: 18),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(tool.title,
                                      style:
                                          inter(14, weight: FontWeight.w600)),
                                  Text(tool.subtitle,
                                      style: inter(12, color: mutedInk)),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded,
                                size: 20, color: Color(0x73000000)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (chosen == null || !mounted) return;

    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => chosen.open()));
  }

  @override
  Widget build(BuildContext context) {
    // The gap the header leaves for it either way, so the title does not move when the
    // access arrives.
    if (_tools.isEmpty) return const SizedBox(width: 24, height: 24);

    return InkWell(
      splashColor: Colors.transparent,
      focusColor: Colors.transparent,
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      onTap: _show,
      child: Icon(
        Icons.more_horiz_rounded,
        color: widget.color ?? FlutterFlowTheme.of(context).primaryBackground,
        size: 24,
      ),
    );
  }
}
