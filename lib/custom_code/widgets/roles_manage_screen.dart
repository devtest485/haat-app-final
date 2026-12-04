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

/// Every role this business has, each with a switch.
///
/// A role that is switched off is not offered when giving someone a role, in the staff
/// role picker or in Role & access, and the server refuses a new grant of it. People who
/// already hold it keep it. Anybody who may read roles sees the list; the switches need
/// `role:update`.
class RolesManageScreen extends StatefulWidget {
  const RolesManageScreen({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  State<RolesManageScreen> createState() => _RolesManageScreenState();
}

class _RolesManageScreenState extends State<RolesManageScreen> {
  List<RoleInfo>? _roles;
  bool _mayChange = false;
  String? _error;
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final access = AuthSession.instance.access;
    final roles = await access.roles();
    final mine = await access.mine();
    if (!mounted) return;

    setState(() {
      _mayChange = (mine.valueOrNull ?? const []).contains('role:update');
      if (roles is ApiSuccess<List<RoleInfo>>) {
        // The owner role is never handed out, so it is never switched either.
        _roles = [
          for (final r in roles.value)
            if (r.key != 'business_owner') r,
        ];
        _error = null;
      } else {
        _error = roles.messageIn(languageNow);
      }
    });
  }

  Future<void> _toggle(RoleInfo role, bool enabled) async {
    setState(() => _busy.add(role.id));
    final result =
        await AuthSession.instance.access.setRoleEnabled(role.id, enabled);
    if (!mounted) return;

    _busy.remove(role.id);
    if (result is ApiSuccess<bool>) {
      await _load();
    } else {
      setState(() => _error = result.messageIn(languageNow));
    }
  }

  @override
  Widget build(BuildContext context) {
    final roles = _roles;
    final language = languageNow;

    return AccessPage(
      title: tr('Roles', 'الأدوار'),
      onRefresh: _load,
      children: [
        Text(
          tr(
            'Switch a role off to stop offering it for new staff. People who already have it keep it.',
            'عطّل دورًا لإيقاف عرضه للموظفين الجدد. ويحتفظ به من يملكه بالفعل.',
          ),
          style: inter(13, color: mutedInk),
        ),
        const SizedBox(height: 14),
        if (_error != null) ...[
          AccessNotice(_error!, FlutterFlowTheme.of(context).error),
          const SizedBox(height: 12),
        ],
        if (roles == null && _error == null)
          Text(tr('Loading…', 'جارٍ التحميل…'), style: inter(14)),
        if (roles != null)
          for (final role in roles) ...[
            AccessCard(children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(role.nameIn(language),
                            style: inter(15, weight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(
                          role.isSystem
                              ? tr('Built-in role', 'دور مدمج')
                              : tr('Custom role', 'دور مخصص'),
                          style: inter(12.5, color: mutedInk),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  AccessSwitch(
                    value: role.enabled,
                    onChanged: _mayChange && !_busy.contains(role.id)
                        ? (value) => _toggle(role, value)
                        : null,
                  ),
                ],
              ),
            ]),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}
