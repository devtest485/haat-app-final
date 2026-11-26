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

import '/backend/api_requests/api_calls.dart';
import '/custom_code/access_ui.dart';
import '/custom_code/api_result.dart';
import '/custom_code/auth_session.dart';
import '/custom_code/payout_api.dart';

/// Payouts a person on the team has asked for, waiting for somebody else to say yes.
///
/// For people holding `payout:approve`. Each payout opens a sheet with what the decision
/// needs — amount, fee, total, where it goes (masked), what the business has available
/// and set aside, and who asked — and two answers: approve, or decline with a reason.
///
/// The person who asked cannot approve their own request, except the business owner, who
/// may with a reason that is kept on the payout and in the audit trail. The screen does
/// not decide who that is: it offers the button to the requester and shows whatever the
/// server answers.
class PayoutApprovalsScreen extends StatefulWidget {
  const PayoutApprovalsScreen({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  State<PayoutApprovalsScreen> createState() => _PayoutApprovalsScreenState();
}

class _PayoutApprovalsScreenState extends State<PayoutApprovalsScreen> {
  List<Payout>? _queue;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await AuthSession.instance.payouts.awaitingApproval();
    if (!mounted) return;

    setState(() {
      if (result is ApiSuccess<List<Payout>>) {
        _queue = result.value;
        _error = null;
      } else {
        _error = result.messageIn(languageNow);
      }
    });
  }

  Future<void> _open(Payout payout) async {
    final outcome = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ApprovalSheet(payoutId: payout.id),
    );
    if (!mounted) return;

    if (outcome != null && outcome.isNotEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(outcome)));
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final queue = _queue;

    return AccessPage(
      title: tr('Payout approvals', 'الموافقة على التحويلات'),
      onRefresh: _load,
      children: [
        Text(
          tr(
            'Payouts your team has asked for. Nothing reaches HAAT until somebody other than the person who asked approves it.',
            'تحويلات طلبها فريقك. لا يصل أي تحويل إلى هات حتى يوافق عليه شخص آخر غير من طلبه.',
          ),
          style: inter(13, color: mutedInk),
        ),
        const SizedBox(height: 16),
        if (_error != null) ...[
          AccessNotice(_error!, FlutterFlowTheme.of(context).error),
          const SizedBox(height: 12),
        ],
        if (queue == null && _error == null)
          Text(tr('Loading…', 'جارٍ التحميل…'), style: inter(14)),
        if (queue != null && queue.isEmpty)
          Text(
            tr('Nothing is waiting for approval.',
                'لا يوجد ما ينتظر الموافقة.'),
            style: inter(13, color: mutedInk),
          ),
        for (final payout in queue ?? const <Payout>[]) ...[
          _row(payout),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _row(Payout payout) => AccessCard(
        onTap: () => _open(payout),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  formatMinor(payout.amountMinor.toString(), payout.currency),
                  style: inter(16, weight: FontWeight.w600),
                ),
              ),
              AccessPill(
                tr('Waiting for approval', 'بانتظار الموافقة'),
                const Color(0xFFB7791F),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${payout.destinationLine} · '
            '${dateTimeFormat('d MMM, HH:mm', payout.requestedAt)}',
            style: inter(12, color: mutedInk),
          ),
        ],
      );
}

enum _Step { choose, override, decline }

/// One payout, with what the approver needs to decide on it.
class _ApprovalSheet extends StatefulWidget {
  const _ApprovalSheet({required this.payoutId});

  final String payoutId;

  @override
  State<_ApprovalSheet> createState() => _ApprovalSheetState();
}

class _ApprovalSheetState extends State<_ApprovalSheet> {
  final _reason = TextEditingController();

  PayoutApprovalContext? _context;
  String _requester = '';
  String? _loadError;
  String? _error;
  bool _busy = false;
  _Step _step = _Step.choose;

  @override
  void initState() {
    super.initState();
    _reason.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final result =
        await AuthSession.instance.payouts.approvalContext(widget.payoutId);
    if (!mounted) return;

    if (result is! ApiSuccess<PayoutApprovalContext>) {
      setState(() => _loadError = result.messageIn(languageNow));
      return;
    }

    setState(() => _context = result.value);
    final name = await _nameOf(result.value);
    if (mounted) setState(() => _requester = name);
  }

  /// Who asked, by name when the staff list can say: the screen's own person is "You".
  Future<String> _nameOf(PayoutApprovalContext context) async {
    if (context.requestedByYou) return tr('You', 'أنت');

    final id = context.payout.requestedByUserId ?? '';
    final fallback = tr('A team member', 'أحد أعضاء الفريق');
    if (id.isEmpty) return fallback;

    try {
      final staff = await HaatAuthGroup.staffCall
          .call(accessToken: await haatAccessToken());
      final member =
          staffById(HaatAuthGroup.staffCall.staff(staff.jsonBody), id);
      final name = staffDisplayName(member);

      return name.isEmpty || member == null ? fallback : name;
    } catch (_) {
      return fallback;
    }
  }

  bool get _reasonOk => _reason.text.trim().length >= 4;

  Future<void> _decide(
      Future<ApiResult<Payout>> Function() ask, String done) async {
    setState(() {
      _busy = true;
      _error = null;
    });

    final result = await ask();
    if (!mounted) return;

    if (result is ApiSuccess<Payout>) {
      Navigator.of(context).pop(done);
      return;
    }

    // The server's own words, in the language in use: "You can't approve a payout you
    // asked for", "This payout is not waiting for approval any more".
    setState(() {
      _busy = false;
      _error = result.messageIn(languageNow);
    });
  }

  Future<void> _approve({String? overrideReason}) => _decide(
        () => AuthSession.instance.payouts
            .approve(widget.payoutId, overrideReason: overrideReason),
        tr('Payout approved', 'تمت الموافقة على التحويل'),
      );

  Future<void> _decline() => _decide(
        () => AuthSession.instance.payouts
            .decline(widget.payoutId, reason: _reason.text),
        tr('Payout declined', 'تم رفض التحويل'),
      );

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);

    return Directionality(
      textDirection: readingDirection,
      child: Padding(
        padding: MediaQuery.viewInsetsOf(context),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.88,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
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
                  Text(tr('Approve payout', 'الموافقة على التحويل'),
                      style: inter(18, weight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  if (_loadError != null)
                    AccessNotice(_loadError!, theme.error)
                  else if (_context == null)
                    Text(tr('Loading…', 'جارٍ التحميل…'), style: inter(14))
                  else
                    ..._body(_context!, theme),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _body(PayoutApprovalContext approval, FlutterFlowTheme theme) {
    final payout = approval.payout;
    final code = payout.currency;
    String money(BigInt minor) => formatMinor(minor.toString(), code);

    return [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: fieldFill,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            AccessRow(tr('Amount', 'المبلغ'), money(payout.amountMinor)),
            AccessRow(tr('Fee', 'الرسوم'), money(payout.feeMinor)),
            AccessRow(tr('Total', 'الإجمالي'), money(payout.totalMinor),
                strong: true),
            const Divider(height: 18),
            AccessRow(tr('To', 'إلى'), approval.destinationMasked),
            AccessRow(
              tr('Requested by', 'طلبه'),
              _requester.isEmpty ? '…' : _requester,
            ),
            AccessRow(
              tr('Requested', 'وقت الطلب'),
              dateTimeFormat('d MMM y, HH:mm', payout.requestedAt),
            ),
            const Divider(height: 18),
            AccessRow(tr('Available balance', 'الرصيد المتاح'),
                money(approval.availableMinor)),
            AccessRow(tr('Set aside for payouts', 'المبلغ المحجوز للتحويلات'),
                money(approval.heldMinor)),
          ],
        ),
      ),
      if (approval.requestedByYou) ...[
        const SizedBox(height: 12),
        AccessNotice(
          tr(
            'You asked for this payout, so somebody else has to approve it. If you own the business you can approve it yourself, with a reason that is kept on the record.',
            'أنت من طلب هذا التحويل، لذا يجب أن يوافق عليه شخص آخر. إذا كنت مالك النشاط فيمكنك الموافقة عليه بنفسك مع ذكر السبب الذي يُحفظ في السجل.',
          ),
          mutedInk,
        ),
      ],
      if (_step != _Step.choose) ...[
        const SizedBox(height: 14),
        AccessLabel(_step == _Step.decline
            ? tr('Why are you declining it? (the requester will see this)',
                'ما سبب الرفض؟ (سيراه من طلب التحويل)')
            : tr('Why are you approving your own request?',
                'لماذا توافق على طلبك بنفسك؟')),
        AccessField(
          controller: _reason,
          lines: 2,
          hint: _step == _Step.decline
              ? tr('Amount does not match the invoice',
                  'المبلغ لا يطابق الفاتورة')
              : tr('Supplier is waiting at the bank', 'المورد ينتظر في البنك'),
        ),
        if (_reason.text.isNotEmpty && !_reasonOk)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              tr('At least 4 characters.', '4 أحرف على الأقل.'),
              style: inter(12, color: theme.error),
            ),
          ),
      ],
      if (_error != null) ...[
        const SizedBox(height: 12),
        AccessNotice(_error!, theme.error),
      ],
      const SizedBox(height: 16),
      ..._buttons(approval, theme),
    ];
  }

  List<Widget> _buttons(
      PayoutApprovalContext approval, FlutterFlowTheme theme) {
    switch (_step) {
      case _Step.override:
        return [
          AccessButton(
            _busy
                ? tr('Approving…', 'جارٍ الموافقة…')
                : tr('Approve my own request', 'الموافقة على طلبي'),
            onTap: _busy || !_reasonOk
                ? null
                : () => _approve(overrideReason: _reason.text),
          ),
          const SizedBox(height: 10),
          AccessButton(tr('Back', 'رجوع'),
              quiet: true, onTap: _busy ? null : _back),
        ];
      case _Step.decline:
        return [
          AccessButton(
            _busy
                ? tr('Declining…', 'جارٍ الرفض…')
                : tr('Decline payout', 'رفض التحويل'),
            color: theme.error,
            onTap: _busy || !_reasonOk ? null : _decline,
          ),
          const SizedBox(height: 10),
          AccessButton(tr('Back', 'رجوع'),
              quiet: true, onTap: _busy ? null : _back),
        ];
      case _Step.choose:
        return [
          if (approval.requestedByYou)
            AccessButton(
              tr('Approve my own request', 'الموافقة على طلبي'),
              onTap: _busy ? null : () => _go(_Step.override),
            )
          else
            AccessButton(
              _busy
                  ? tr('Approving…', 'جارٍ الموافقة…')
                  : tr('Approve', 'موافقة'),
              onTap: _busy ? null : () => _approve(),
            ),
          const SizedBox(height: 10),
          AccessButton(
            tr('Decline', 'رفض'),
            quiet: true,
            color: theme.error,
            onTap: _busy ? null : () => _go(_Step.decline),
          ),
        ];
    }
  }

  void _go(_Step step) => setState(() {
        _step = step;
        _error = null;
        _reason.clear();
      });

  void _back() => _go(_Step.choose);
}
