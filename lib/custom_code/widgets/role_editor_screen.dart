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

/// Making a custom role, or changing what one allows.
///
/// - Without a [template] it makes a role from nothing.
/// - With a built-in [template] it makes a copy to customise, since a built-in role is
///   read-only: "Duplicate it to customize".
/// - With a custom [template] and [editing] it changes that role's permissions. Its name
///   and reach are fixed once it is made; the server accepts only the permissions.
///
/// Everything a person can pick comes from the server: the permissions, grouped as the
/// server names them (never from the resource key), and the three reaches with their
/// plain-language descriptions. A role can never reach wider, or allow more, than the
/// person making it — the server refuses it, and its message is shown as it is.
class RoleEditorScreen extends StatefulWidget {
  const RoleEditorScreen({
    super.key,
    this.width,
    this.height,
    this.template,
    this.editing = false,
  });

  final double? width;
  final double? height;
  final RoleInfo? template;
  final bool editing;

  @override
  State<RoleEditorScreen> createState() => _RoleEditorScreenState();
}

class _RoleEditorScreenState extends State<RoleEditorScreen> {
  final _name = TextEditingController();
  final _nameAr = TextEditingController();
  final _description = TextEditingController();

  List<PermissionInfo>? _catalogue;
  List<AccessScope> _scopes = const [];

  /// What the person making the role holds themselves; empty when it could not be read,
  /// in which case nothing is held back and the server decides.
  List<String> _mine = const [];
  final Set<String> _selected = {};
  String? _scope;
  String? _error;
  String? _loadError;
  bool _saving = false;

  RoleInfo? get _template => widget.template;

  @override
  void initState() {
    super.initState();
    final template = _template;
    if (template != null) {
      _selected.addAll(template.permissions);
      _scope = template.scope;
      if (!widget.editing) {
        _name.text = template.name.isEmpty ? '' : '${template.name} copy';
        _nameAr.text =
            template.nameAr.isEmpty ? '' : '${template.nameAr} (نسخة)';
        _description.text = template.description;
      }
    }
    for (final field in [_name, _nameAr]) {
      field.addListener(() => setState(() {}));
    }
    _load();
  }

  @override
  void dispose() {
    for (final field in [_name, _nameAr, _description]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final access = AuthSession.instance.access;
    final results = await Future.wait([
      access.permissions(),
      access.scopes(),
      access.mine(),
    ]);
    if (!mounted) return;

    final permissions = results[0] as ApiResult<List<PermissionInfo>>;
    final scopes = results[1] as ApiResult<List<AccessScope>>;
    final mine = results[2] as ApiResult<List<String>>;

    setState(() {
      if (permissions is ApiSuccess<List<PermissionInfo>>) {
        _catalogue = permissions.value;
        // A role never keeps a permission the catalogue does not offer a business.
        final offered = {for (final p in permissions.value) p.key};
        _selected.retainWhere(offered.contains);
      } else {
        _loadError = permissions.messageIn(languageNow);
      }
      _scopes = scopes.valueOrNull ?? const [];
      _mine = mine.valueOrNull ?? const [];
      if (_scope == null || !_scopes.any((s) => s.key == _scope)) {
        if (!widget.editing) {
          _scope = _scopes.isEmpty ? null : _scopes.first.key;
        }
      }
    });
  }

  String? get _key => roleKeyFrom(_name.text);

  bool get _ready =>
      !_saving &&
      _catalogue != null &&
      _selected.isNotEmpty &&
      (widget.editing ||
          (_name.text.trim().length >= 2 &&
              _nameAr.text.trim().length >= 2 &&
              _key != null &&
              _scope != null));

  /// Held by the person making the role, or already in it: the server refuses a grant
  /// beyond what the grantor holds, so the switch is not offered for it.
  bool _mayGrant(String key) =>
      _mine.isEmpty || _mine.contains(key) || _selected.contains(key);

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });

    final offered = {
      for (final p in _catalogue ?? const <PermissionInfo>[]) p.key
    };
    final keys = [
      for (final p in _catalogue ?? const <PermissionInfo>[])
        if (_selected.contains(p.key) && offered.contains(p.key)) p.key,
    ];
    final access = AuthSession.instance.access;

    final ApiResult<Object> result = widget.editing
        ? await access.updateRolePermissions(_template!.id, keys)
        : await access.createRole(
            key: _key!,
            name: _name.text,
            nameAr: _nameAr.text,
            description: _description.text,
            scope: _scope!,
            permissions: keys,
          );
    if (!mounted) return;

    if (result is ApiSuccess<Object>) {
      Navigator.of(context).pop(result.messageIn(languageNow));
      return;
    }

    // A 403 here is the server saying the role would grant more than the person making
    // it holds — "You can only grant permissions you hold yourself" — and its own words
    // are the explanation.
    setState(() {
      _saving = false;
      _error = result.messageIn(languageNow);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final catalogue = _catalogue;

    return AccessPage(
      title: widget.editing
          ? tr('Edit permissions', 'تعديل الصلاحيات')
          : tr('New custom role', 'دور مخصص جديد'),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_error != null) ...[
            AccessNotice(_error!, theme.error),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('${_selected.length} permissions',
                          '${_selected.length} صلاحية'),
                      style: inter(15, weight: FontWeight.w700),
                    ),
                    Text(
                      _selected.isEmpty
                          ? tr('Choose at least one', 'اختر واحدة على الأقل')
                          : tr('selected', 'محددة'),
                      style: inter(12, color: mutedInk),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(
                width: 168,
                child: AccessButton(
                  _saving
                      ? tr('Saving…', 'جارٍ الحفظ…')
                      : widget.editing
                          ? tr('Save', 'حفظ')
                          : tr('Create role', 'إنشاء الدور'),
                  onTap: _ready ? _save : null,
                ),
              ),
            ],
          ),
        ],
      ),
      children: [
        if (widget.editing)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
            child: Text(
              _template?.nameIn(languageNow) ?? '',
              style: inter(22, weight: FontWeight.w700),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
            child: Text(
              _template == null
                  ? tr(
                      'Choose what this role is called, how far it reaches and what it can do.',
                      'اختر اسم الدور ومداه وما يمكنه فعله.')
                  : tr('A copy of ${_template!.name} that you can change.',
                      'نسخة من ${_template!.nameIn(languageNow)} يمكنك تغييرها.'),
              style: inter(13.5, color: mutedInk),
            ),
          ),
        const SizedBox(height: 16),
        if (!widget.editing) ...[
          _heading(tr('Details', 'التفاصيل')),
          AccessCard(children: [
            AccessLabel(tr('Name', 'الاسم')),
            AccessField(controller: _name, hint: 'Shift Lead'),
            if (_name.text.trim().length >= 2 && _key == null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  tr('Use letters in the English name.',
                      'استخدم أحرفًا في الاسم الإنجليزي.'),
                  style: inter(12, color: theme.error),
                ),
              ),
            const SizedBox(height: 14),
            AccessLabel(tr('Name in Arabic', 'الاسم بالعربية')),
            AccessField(controller: _nameAr, hint: 'رئيس الوردية'),
            const SizedBox(height: 14),
            AccessLabel(tr('Description (optional)', 'الوصف (اختياري)')),
            AccessField(
              controller: _description,
              lines: 2,
              hint: tr('Leads the shop floor', 'يقود العمل في المتجر'),
            ),
          ]),
          const SizedBox(height: 20),
          _heading(tr('What this role can see', 'ما يمكن لهذا الدور رؤيته')),
          if (_scopes.isEmpty)
            Padding(
              padding: const EdgeInsets.all(4),
              child: Text(tr('Loading…', 'جارٍ التحميل…'), style: inter(14)),
            )
          else
            for (final scope in _scopes) _scopeOption(scope),
          const SizedBox(height: 12),
        ],
        if (_loadError != null)
          AccessNotice(_loadError!, theme.error)
        else if (catalogue == null)
          Padding(
            padding: const EdgeInsets.all(4),
            child: Text(tr('Loading…', 'جارٍ التحميل…'), style: inter(14)),
          )
        else
          ..._permissionGroups(catalogue, theme),
      ],
    );
  }

  Widget _heading(String text, {String? trailing}) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
        child: Row(
          children: [
            Expanded(
              child: Text(text, style: inter(16, weight: FontWeight.w700)),
            ),
            if (trailing != null)
              Text(trailing,
                  style: inter(12, weight: FontWeight.w600, color: mutedInk)),
          ],
        ),
      );

  Widget _scopeOption(AccessScope scope) {
    final picked = scope.key == _scope;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: picked ? Colors.black : hairline,
            width: picked ? 1.6 : 1,
          ),
        ),
        child: InkWell(
          customBorder:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          onTap: () => setState(() => _scope = scope.key),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: picked ? Colors.black : Colors.transparent,
                      border: Border.all(
                        color: picked ? Colors.black : const Color(0x40000000),
                        width: 1.6,
                      ),
                    ),
                    child: picked
                        ? const Icon(Icons.check_rounded,
                            size: 14, color: Colors.white)
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(scope.nameIn(languageNow),
                          style: inter(15, weight: FontWeight.w600)),
                      const SizedBox(height: 3),
                      Text(scope.descriptionIn(languageNow),
                          style: inter(12.5, color: mutedInk)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _permissionGroups(
      List<PermissionInfo> catalogue, FlutterFlowTheme theme) {
    return [
      for (final group in groupPermissions(catalogue, languageNow)) ...[
        const SizedBox(height: 8),
        _heading(
          group.title,
          trailing: tr(
            '${_countOn(group)} of ${_countAll(group)}',
            '${_countOn(group)} من ${_countAll(group)}',
          ),
        ),
        for (final section in group.sections) ...[
          AccessCard(children: [
            _sectionHeader(section),
            for (var i = 0; i < section.permissions.length; i++) ...[
              if (i > 0)
                const Divider(height: 1, thickness: 1, color: hairline),
              _permissionRow(section.permissions[i], theme),
            ],
          ]),
          const SizedBox(height: 10),
        ],
      ],
    ];
  }

  int _countAll(PermissionGroup group) =>
      group.sections.fold(0, (sum, s) => sum + s.permissions.length);

  int _countOn(PermissionGroup group) => group.sections.fold(
      0,
      (sum, s) =>
          sum + s.permissions.where((p) => _selected.contains(p.key)).length);

  /// The module's name, and one tap to turn on everything in it the person may grant, or
  /// to clear it again.
  Widget _sectionHeader(PermissionSection section) {
    final grantable = [
      for (final p in section.permissions)
        if (_mayGrant(p.key)) p.key,
    ];
    final allOn = grantable.isNotEmpty && grantable.every(_selected.contains);

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(section.title,
                style: inter(13, weight: FontWeight.w600, color: mutedInk)),
          ),
          if (grantable.length > 1 && !_saving)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() {
                allOn
                    ? _selected.removeAll(grantable)
                    : _selected.addAll(grantable);
              }),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  allOn ? tr('Clear', 'مسح') : tr('Select all', 'تحديد الكل'),
                  style:
                      inter(12.5, weight: FontWeight.w600, color: accentGreen),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _permissionRow(PermissionInfo permission, FlutterFlowTheme theme) {
    final on = _selected.contains(permission.key);
    final may = _mayGrant(permission.key);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(permission.labelIn(languageNow),
                    style: inter(14.5, weight: FontWeight.w500)),
                if (permission.sensitive || !may)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      !may
                          ? tr('You do not hold this yourself',
                              'أنت لا تملك هذه الصلاحية بنفسك')
                          : tr('Sensitive', 'حساسة'),
                      style: inter(11.5,
                          color: !may ? theme.error : const Color(0xFFB7791F)),
                    ),
                  ),
              ],
            ),
          ),
          Switch.adaptive(
            value: on,
            onChanged: may && !_saving
                ? (value) => setState(() {
                      value
                          ? _selected.add(permission.key)
                          : _selected.remove(permission.key);
                    })
                : null,
            activeTrackColor: accentGreen,
          ),
        ],
      ),
    );
  }
}
