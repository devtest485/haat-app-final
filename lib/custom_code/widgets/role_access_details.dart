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

    final language = languageNow;
    final scope = _scopes.where((s) => s.key == role.scope).firstOrNull;
    final granted = {...role.permissions};
    final groups =
        groupPermissions(_catalogue ?? const <PermissionInfo>[], language);
    final mayCopy = _mine.contains('role:create');
    final mayEdit = _mine.contains('role:update');
    final mayChange = role.isSystem ? mayCopy : mayEdit;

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
            const SizedBox(height: 12),
            _action(tr('Edit permissions', 'تعديل الصلاحيات'),
                () => _open(editing: true)),
          ],
          const SizedBox(height: 16),
          if (_catalogue == null)
            Text(tr('Loading…', 'جارٍ التحميل…'), style: inter(13))
          else if (groups.isEmpty)
            Text(tr('This role has no permissions.', 'ليس لهذا الدور صلاحيات.'),
                style: inter(13, color: mutedInk)),
          for (final group in groups) ...[
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child:
                  Text(group.title, style: inter(16, weight: FontWeight.w700)),
            ),
            for (final section in group.sections) ...[
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 2),
                child: Text(section.title,
                    style:
                        inter(12, weight: FontWeight.w600, color: mutedInk)),
              ),
              for (var i = 0; i < section.permissions.length; i++) ...[
                if (i > 0)
                  const Divider(height: 1, thickness: 1, color: hairline),
                _permissionRow(
                  section.permissions[i],
                  on: granted.contains(section.permissions[i].key),
                  language: language,
                  onTap: mayChange ? () => _open(editing: !role.isSystem) : null,
                ),
              ],
            ],
          ],
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  /// One permission and whether this role has it. The switch only shows the answer: a tap
  /// goes to the editor, where a copy (built-in) or the role itself can be changed.
  Widget _permissionRow(
    PermissionInfo permission, {
    required bool on,
    required String language,
    required VoidCallback? onTap,
  }) =>
      InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(permission.labelIn(language),
                        style: inter(14, weight: FontWeight.w500)),
                    if (permission.sensitive)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(tr('Sensitive', 'حساسة'),
                            style: inter(11.5, color: const Color(0xFFB7791F))),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              IgnorePointer(
                child: AccessSwitch(value: on, onChanged: (_) {}),
              ),
            ],
          ),
        ),
      );

  Widget _action(String label, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.black),
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(label, style: inter(13, weight: FontWeight.w600)),
            ),
          ),
        ),
      );
}
