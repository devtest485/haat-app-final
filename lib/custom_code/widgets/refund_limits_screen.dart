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

import '/custom_code/access_api.dart';
import '/custom_code/access_ui.dart';
import '/custom_code/api_result.dart';
import '/custom_code/auth_session.dart';
import '/custom_code/payout_api.dart' show toMinor;
import '/custom_code/wallet_api.dart' show splitMinor;

/// The currency limits are set in: the one the business trades in.
const _limitCurrency = 'SDG';

/// How much each role may refund, void or cancel an invoice for on its own.
///
/// Above its limit a role has to hand the reversal to somebody senior. A limit only
/// narrows what a role can already do; it never grants the refund. Roles start with none.
/// Anybody who may read roles sees the figures; changing one needs `role:update`.
///
/// Amounts are in Sudanese pounds, the currency the business trades in; the server keeps
/// them as whole minor units.
class RefundLimitsScreen extends StatefulWidget {
  const RefundLimitsScreen({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  State<RefundLimitsScreen> createState() => _RefundLimitsScreenState();
}

class _RefundLimitsScreenState extends State<RefundLimitsScreen> {
  List<ReversalLimit>? _limits;
  bool _mayChange = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final access = AuthSession.instance.access;
    final limits = await access.limits();
    final mine = await access.mine();
    if (!mounted) return;

    setState(() {
      _mayChange = (mine.valueOrNull ?? const []).contains('role:update');
      if (limits is ApiSuccess<List<ReversalLimit>>) {
        _limits = limits.value;
        _error = null;
      } else {
        _error = limits.messageIn(languageNow);
      }
    });
  }

  String _figure(ReversalLimit limit) {
    final max = limit.maxAmountMinor;

    return max == null
        ? tr('No limit', 'بلا حد')
        : formatMinor(max.toString(), _limitCurrency);
  }

  Future<void> _edit(ReversalLimit limit) async {
    final change = await showDialog<_Change>(
      context: context,
      builder: (_) => _LimitDialog(limit: limit),
    );
    if (change == null || !mounted) return;

    final result = await AuthSession.instance.access.setLimit(
      roleKey: limit.roleKey,
      action: limit.action,
      maxAmountMinor: change.maxMinor,
    );
    if (!mounted) return;

    if (result is ApiSuccess<ReversalLimit>) {
      setState(() => _error = null);
      await _load();
    } else {
      setState(() => _error = result.messageIn(languageNow));
    }
  }

  @override
  Widget build(BuildContext context) {
    final limits = _limits;
    final language = languageNow;

    // One card per role, its reversals underneath, in the order the server sent them.
    final roles = <String, List<ReversalLimit>>{};
    for (final limit in limits ?? const <ReversalLimit>[]) {
      roles.putIfAbsent(limit.roleKey, () => []).add(limit);
    }

    return AccessPage(
      title: tr('Refund limits', 'حدود الاسترداد'),
      onRefresh: _load,
      children: [
        Text(
          tr(
            'The most each role can refund, void or cancel on its own. Above it, somebody more senior has to do it.',
            'أقصى مبلغ يمكن لكل دور استرداده أو إبطاله أو إلغاؤه بمفرده. وما فوقه يتولاه شخص أعلى صلاحية.',
          ),
          style: inter(13, color: mutedInk),
        ),
        const SizedBox(height: 14),
        if (_error != null) ...[
          AccessNotice(_error!, FlutterFlowTheme.of(context).error),
          const SizedBox(height: 12),
        ],
        if (limits == null && _error == null)
          Text(tr('Loading…', 'جارٍ التحميل…'), style: inter(14)),
        if (limits != null && limits.isEmpty)
          Text(
            tr('No role can make these yet.', 'لا يوجد دور يمكنه ذلك بعد.'),
            style: inter(13, color: mutedInk),
          ),
        for (final role in roles.values) ...[
          AccessCard(children: [
            Text(role.first.roleNameIn(language),
                style: inter(15, weight: FontWeight.w600)),
            const SizedBox(height: 6),
            for (final limit in role)
              InkWell(
                onTap: _mayChange ? () => _edit(limit) : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(reversalActionLabel(limit.action, language),
                            style: inter(14)),
                      ),
                      Text(_figure(limit),
                          style: inter(14, weight: FontWeight.w600)),
                      if (_mayChange)
                        const Icon(Icons.chevron_right_rounded,
                            size: 20, color: Color(0x73000000)),
                    ],
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

/// What the dialog decided: a new ceiling, or none.
class _Change {
  const _Change(this.maxMinor);

  final BigInt? maxMinor;
}

class _LimitDialog extends StatefulWidget {
  const _LimitDialog({required this.limit});

  final ReversalLimit limit;

  @override
  State<_LimitDialog> createState() => _LimitDialogState();
}

class _LimitDialogState extends State<_LimitDialog> {
  final _amount = TextEditingController();

  @override
  void initState() {
    super.initState();
    final max = widget.limit.maxAmountMinor;
    if (max != null) {
      final (whole, fraction) = splitMinor(max, _limitCurrency);
      _amount.text = '${whole.replaceAll(',', '')}$fraction';
    }
    _amount.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  BigInt? get _minor => toMinor(_amount.text, _limitCurrency);

  @override
  Widget build(BuildContext context) {
    final language = languageNow;

    return Directionality(
      textDirection: readingDirection,
      child: AlertDialog(
        backgroundColor: Colors.white,
        title: Text(
          '${widget.limit.roleNameIn(language)} · '
          '${reversalActionLabel(widget.limit.action, language)}',
          style: inter(16, weight: FontWeight.w600),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AccessLabel(tr('Most it can do alone ($_limitCurrency)',
                'أقصى مبلغ بمفرده ($_limitCurrency)')),
            AccessField(controller: _amount, hint: '500.00', number: true),
          ],
        ),
        actions: [
          if (widget.limit.maxAmountMinor != null)
            TextButton(
              onPressed: () => Navigator.of(context).pop(const _Change(null)),
              child: Text(tr('Remove limit', 'إزالة الحد'),
                  style: inter(14, weight: FontWeight.w600)),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(tr('Cancel', 'إلغاء'), style: inter(14)),
          ),
          TextButton(
            onPressed: _minor == null
                ? null
                : () => Navigator.of(context).pop(_Change(_minor)),
            child: Text(tr('Save', 'حفظ'),
                style: inter(14, weight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
