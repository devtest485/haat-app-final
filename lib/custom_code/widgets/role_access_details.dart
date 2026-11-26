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

/// What the role picked in the Role & access sheet gives: how far it reaches, in plain
/// words, and the permissions it allows, grouped as the server names them.
///
/// Read-only. A built-in role says so and offers a copy to customise; a custom role
/// offers to change its permissions, to people who may. Both open the role editor.
class RoleAccessDetails extends StatefulWidget {
  const RoleAccessDetails({
    super.key,
    this.width,
    this.height,
    required this.role,
    this.onChanged,
  });

  final double? width;
  final double? height;

  /// One role as the roles list gives it: a map with `name`, `scope`, `isSystem` and
  /// `permissions`. Null while nothing is picked.
  final dynamic role;

  /// Called after the role editor saved something, so the list can be read again.
  final VoidCallback? onChanged;

  @override
  State<RoleAccessDetails> createState() => _RoleAccessDetailsState();
}

class _RoleAccessDetailsState extends State<RoleAccessDetails> {
  List<PermissionInfo>? _catalogue;
  List<AccessScope> _scopes = const [];
  List<String> _mine = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final access = AuthSession.instance.access;
    final results = await Future.wait([
      access.permissions(),
      access.scopes(),
      access.mine(),
    ]);
    if (!mounted) return;

    setState(() {
      _catalogue = (results[0] as ApiResult<List<PermissionInfo>>).valueOrNull;
      _scopes =
          (results[1] as ApiResult<List<AccessScope>>).valueOrNull ?? const [];
      _mine = (results[2] as ApiResult<List<String>>).valueOrNull ?? const [];
    });
  }

  RoleInfo? get _role => widget.role is Map
      ? RoleInfo.fromData(Map<String, dynamic>.from(widget.role as Map))
      : null;

  Future<void> _open({required bool editing}) async {
    final role = _role;
    if (role == null) return;

    final done = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => RoleEditorScreen(template: role, editing: editing),
      ),
    );
    if (done == null || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
    widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final role = _role;
    if (role == null) return const SizedBox.shrink();

    final theme = FlutterFlowTheme.of(context);
    final language = languageNow;
    final scope = _scopes.where((s) => s.key == role.scope).firstOrNull;
    final granted = {...role.permissions};
    final groups = groupPermissions(
      (_catalogue ?? const <PermissionInfo>[])
          .where((p) => granted.contains(p.key))
          .toList(),
      language,
    );
    final mayCopy = _mine.contains('role:create');
    final mayEdit = _mine.contains('role:update');

    return Directionality(
      textDirection: readingDirection,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          if (role.description.isNotEmpty)
            Text(role.description, style: inter(13, color: mutedInk)),
          if (scope != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: fieldFill,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AccessLabel(tr('Sees', 'يرى')),
                  Text(scope.nameIn(language),
                      style: inter(14, weight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(scope.descriptionIn(language),
                      style: inter(12, color: mutedInk)),
                ],
              ),
            ),
          ],
          if (role.isSystem) ...[
            const SizedBox(height: 12),
            Text(builtInRoleNote(language), style: inter(12, color: mutedInk)),
            if (mayCopy)
              _action(tr('Duplicate', 'نسخ'), () => _open(editing: false)),
          ] else if (mayEdit) ...[
            _action(tr('Edit permissions', 'تعديل الصلاحيات'),
                () => _open(editing: true)),
          ],
          const SizedBox(height: 14),
          if (_catalogue == null)
            Text(tr('Loading…', 'جارٍ التحميل…'), style: inter(13))
          else if (groups.isEmpty)
            Text(tr('This role has no permissions.', 'ليس لهذا الدور صلاحيات.'),
                style: inter(13, color: mutedInk)),
          for (final group in groups) ...[
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 6),
              child:
                  Text(group.title, style: inter(14, weight: FontWeight.w700)),
            ),
            for (final section in group.sections)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(section.title,
                        style: inter(12,
                            weight: FontWeight.w600, color: mutedInk)),
                    const SizedBox(height: 2),
                    for (final permission in section.permissions)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.check_rounded,
                                size: 16, color: theme.success),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(permission.labelIn(language),
                                  style: inter(13, weight: FontWeight.w500)),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _action(String label, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: GestureDetector(
          onTap: onTap,
          child: Text(label,
              style: inter(13, weight: FontWeight.w700, color: Colors.black)
                  .copyWith(decoration: TextDecoration.underline)),
        ),
      );
}
