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

/// What the role picked in the Role & access sheet gives: the permissions it allows,
/// grouped as the server names them, one flat row each (name, the module it belongs to,
/// and a switch showing whether the role has it).
///
/// Read-only. A tap on a row opens the role editor for people who may change roles: the
/// role itself when it is custom, a copy when it is built in.
class RoleAccessDetails extends StatefulWidget {
  const RoleAccessDetails({
    super.key,
    this.width,
    this.height,
    this.role,
    this.onChanged,
  });

  final double? width;
  final double? height;

  /// One role as the roles list gives it: a map with `name`, `scope`, `isSystem` and
  /// `permissions`. Null while nothing is picked.
  final dynamic? role;

  /// Called after the role editor saved something, so the list can be read again.
  final Future Function()? onChanged;

  @override
  State<RoleAccessDetails> createState() => _RoleAccessDetailsState();
}

class _RoleAccessDetailsState extends State<RoleAccessDetails> {
  List<PermissionInfo>? _catalogue;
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
      access.mine(),
    ]);
    if (!mounted) return;

    setState(() {
      _catalogue = (results[0] as ApiResult<List<PermissionInfo>>).valueOrNull;
      _mine = (results[1] as ApiResult<List<String>>).valueOrNull ?? const [];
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
        builder: (_) =>
            RoleEditorScreen(template: widget.role, editing: editing),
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
    final granted = {...role.permissions};
    final groups =
        groupPermissions(_catalogue ?? const <PermissionInfo>[], language);
    final mayChange = role.isSystem
        ? _mine.contains('role:create')
        : _mine.contains('role:update');

    return Directionality(
      textDirection: readingDirection,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          if (_catalogue == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(tr('Loading…', 'جارٍ التحميل…'), style: inter(13)),
            )
          else if (groups.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                  tr('This role has no permissions.',
                      'ليس لهذا الدور صلاحيات.'),
                  style: inter(13, color: mutedInk)),
            ),
          for (final group in groups) ...[
            Padding(
              padding: const EdgeInsets.only(top: 18, bottom: 6),
              child: Text(group.title.toUpperCase(),
                  style: inter(11.5, weight: FontWeight.w700, color: mutedInk)
                      .copyWith(letterSpacing: 0.6)),
            ),
            const Divider(height: 1, thickness: 1, color: hairline),
            for (final section in group.sections)
              for (final permission in section.permissions) ...[
                _permissionRow(
                  permission,
                  module: section.title,
                  on: granted.contains(permission.key),
                  language: language,
                  onTap:
                      mayChange ? () => _open(editing: !role.isSystem) : null,
                ),
                const Divider(height: 1, thickness: 1, color: hairline),
              ],
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  /// One permission and whether this role has it. The switch only shows the answer: a tap
  /// goes to the editor, where a copy (built-in) or the role itself can be changed.
  Widget _permissionRow(
    PermissionInfo permission, {
    required String module,
    required bool on,
    required String language,
    required VoidCallback? onTap,
  }) =>
      InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(permission.labelIn(language),
                        style: inter(15, weight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(
                        permission.sensitive
                            ? '$module · ${tr('Sensitive', 'حساسة')}'
                            : module,
                        style: inter(12.5, color: mutedInk)),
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
}
