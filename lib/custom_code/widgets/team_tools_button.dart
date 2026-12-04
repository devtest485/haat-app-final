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
  const _Tool(this.icon, this.color, this.title, this.subtitle, this.open);

  final IconData icon;
  final Color color;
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
            accentGreen,
            tr('Payout approvals', 'الموافقة على التحويلات'),
            tr('Approve or decline payouts your team asked for',
                'وافق على تحويلات طلبها فريقك أو ارفضها'),
            () => const PayoutApprovalsScreen(),
          ),
        if (_mine.contains('audit_log:read'))
          _Tool(
            Icons.history_rounded,
            const Color(0xFF2F5DA8),
            tr('Audit trail', 'سجل التدقيق'),
            tr('What your team has done', 'ما قام به فريقك'),
            () => const AuditTrailScreen(),
          ),
        if (_mine.contains('role:read'))
          _Tool(
            Icons.toggle_on_outlined,
            const Color(0xFF6B4FA0),
            tr('Roles', 'الأدوار'),
            tr('Switch roles on or off for your staff',
                'فعّل الأدوار أو عطّلها لموظفيك'),
            () => const RolesManageScreen(),
          ),
        if (_mine.contains('role:read'))
          _Tool(
            Icons.payments_outlined,
            const Color(0xFFB7791F),
            tr('Refund limits', 'حدود الاسترداد'),
            tr('The most each role can refund alone',
                'أقصى مبلغ يمكن لكل دور استرداده بمفرده'),
            () => const RefundLimitsScreen(),
          ),
        if (_mine.contains('role:create'))
          _Tool(
            Icons.admin_panel_settings_outlined,
            Colors.black,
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
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      builder: (sheet) => Directionality(
        textDirection: readingDirection,
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(28),
              topRight: Radius.circular(28),
            ),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0x1F000000),
                        borderRadius: BorderRadius.circular(100),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr('Team tools', 'أدوات الفريق'),
                            style: inter(22, weight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(
                          tr('Approvals, roles and a record of what happened.',
                              'الموافقات والأدوار وسجل لما حدث.'),
                          style: inter(13, color: mutedInk),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final tool in tools) ...[
                    _ToolRow(
                        tool: tool, onTap: () => Navigator.of(sheet).pop(tool)),
                    const SizedBox(height: 10),
                  ],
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

/// One tool in the sheet: a tinted icon tile, what it is for, and a chevron that turns
/// to face the way the page reads.
class _ToolRow extends StatelessWidget {
  const _ToolRow({required this.tool, required this.onTap});

  final _Tool tool;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final rtl = languageNow == 'ar';

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: hairline),
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: tool.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(tool.icon, size: 22, color: tool.color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tool.title, style: inter(15, weight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(tool.subtitle, style: inter(12.5, color: mutedInk)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                size: 22,
                color: const Color(0x66000000),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
