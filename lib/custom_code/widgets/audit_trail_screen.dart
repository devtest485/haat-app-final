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

/// What the business's own team has done, newest first: refunds, payout requests and
/// approvals, role and staff changes.
///
/// For people holding `audit_log:read`. Read-only — there is nothing here to change — and
/// it shows what this business's people did, not what HAAT staff did about the business.
/// Filter by action, and read further back with Load more.
class AuditTrailScreen extends StatefulWidget {
  const AuditTrailScreen({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  State<AuditTrailScreen> createState() => _AuditTrailScreenState();
}

class _AuditTrailScreenState extends State<AuditTrailScreen> {
  static const _pageSize = 25;

  final List<AuditEntry> _entries = [];
  List<String> _actions = const [];
  String? _action;
  int _page = 0;
  int _total = 0;
  int _lastPageSize = 0;
  bool _loading = true;
  bool _more = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  /// The first page again, or the one after the last read.
  Future<void> _load({bool reset = false}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
      });
    } else {
      setState(() => _more = true);
    }

    final page = reset ? 1 : _page + 1;
    final result = await AuthSession.instance.access
        .audit(page: page, pageSize: _pageSize, action: _action);
    if (!mounted) return;

    setState(() {
      _loading = false;
      _more = false;

      if (result is ApiSuccess<AuditPage>) {
        if (reset) _entries.clear();
        _entries.addAll(result.value.entries);
        _page = result.value.page;
        _lastPageSize = result.value.entries.length;
        _total = result.value.total;
        // Kept across filters: choosing one action must not make the others vanish
        // from the menu.
        if (_action == null || _actions.isEmpty) {
          _actions = result.value.actions;
        }
        _error = null;
      } else {
        _error = result.messageIn(languageNow);
      }
    });
  }

  /// There is more after what has been read, so long as the last page was not empty.
  bool get _hasMore => _entries.length < _total && _lastPageSize > 0;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);

    return AccessPage(
      title: tr('Audit trail', 'سجل التدقيق'),
      onRefresh: () => _load(reset: true),
      children: [
        Text(
          tr(
            'What your team has done, newest first. This is a record only; it cannot be changed.',
            'ما قام به فريقك، من الأحدث إلى الأقدم. هذا سجل للاطلاع فقط ولا يمكن تغييره.',
          ),
          style: inter(13, color: mutedInk),
        ),
        const SizedBox(height: 14),
        if (_actions.isNotEmpty) ...[_filter(), const SizedBox(height: 12)],
        if (_error != null) ...[
          AccessNotice(_error!, theme.error),
          const SizedBox(height: 12),
        ],
        if (_loading)
          Text(tr('Loading…', 'جارٍ التحميل…'), style: inter(14))
        else if (_entries.isEmpty && _error == null)
          Text(
            tr('Nothing recorded yet.', 'لا يوجد شيء مسجّل بعد.'),
            style: inter(13, color: mutedInk),
          ),
        for (final entry in _entries) ...[
          _row(entry),
          const SizedBox(height: 8),
        ],
        if (!_loading && _hasMore)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: AccessButton(
              _more
                  ? tr('Loading…', 'جارٍ التحميل…')
                  : tr('Load more', 'تحميل المزيد'),
              quiet: true,
              onTap: _more ? null : () => _load(),
            ),
          ),
      ],
    );
  }

  Widget _filter() => AccessCard(
        children: [
          AccessLabel(tr('Show', 'عرض')),
          DropdownButtonHideUnderline(
            child: DropdownButton<String?>(
              isExpanded: true,
              value: _action,
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text(tr('Everything', 'كل شيء'),
                      style: inter(14, weight: FontWeight.w500)),
                ),
                for (final action in _actions)
                  DropdownMenuItem<String?>(
                    value: action,
                    child: Text(auditActionLabel(action, languageNow),
                        style: inter(14, weight: FontWeight.w500)),
                  ),
              ],
              onChanged: (action) {
                setState(() => _action = action);
                _load(reset: true);
              },
            ),
          ),
        ],
      );

  Widget _row(AuditEntry entry) {
    final who =
        entry.actorName ?? tr('Someone on the team', 'أحد أفراد الفريق');
    final reason = entry.reason;

    return AccessCard(
      children: [
        Text(auditActionLabel(entry.action, languageNow),
            style: inter(15, weight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(
          '${tr('By', 'بواسطة')} $who'
          '${entry.targetName == null ? '' : ' · ${tr('For', 'بخصوص')} ${entry.targetName}'}',
          style: inter(13),
        ),
        if (reason != null) ...[
          const SizedBox(height: 2),
          Text('${tr('Reason', 'السبب')}: $reason',
              style: inter(13, color: mutedInk)),
        ],
        const SizedBox(height: 4),
        Text(dateTimeFormat('d MMM y · HH:mm', entry.at),
            style: inter(12, color: mutedInk)),
      ],
    );
  }
}
