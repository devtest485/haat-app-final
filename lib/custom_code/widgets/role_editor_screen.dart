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

  /// The role to copy or change, as the roles list gives it (a map), or null.
  final dynamic template;
  final bool editing;

  @override
  State<RoleEditorScreen> createState() => _RoleEditorScreenState();
}

class _RoleEditorScreenState extends State<RoleEditorScreen> {
  final _name = TextEditingController();
  final _nameAr = TextEditingController();
  final _description = TextEditingController();
  final _query = TextEditingController();

  /// The modules folded open in the permission list.
  final Set<String> _opened = {};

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

  RoleInfo? get _template => widget.template is Map
      ? RoleInfo.fromData(Map<String, dynamic>.from(widget.template as Map))
      : widget.template is RoleInfo
          ? widget.template as RoleInfo
          : null;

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
    for (final field in [_name, _nameAr, _query]) {
      field.addListener(() => setState(() {}));
    }
    _load();
  }

  @override
  void dispose() {
    for (final field in [_name, _nameAr, _description, _query]) {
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
        _summaryCard(),
        const SizedBox(height: 24),
        if (!widget.editing) ...[
          _heading(1, tr('Details', 'التفاصيل'),
              tr('How the role is named.', 'كيف يُسمّى الدور.')),
          _detailsCard(theme),
          const SizedBox(height: 28),
          _heading(
              2,
              tr('Reach', 'المدى'),
              tr('What people with this role can see.',
                  'ما يمكن لأصحاب هذا الدور رؤيته.')),
          _reachCard(),
          const SizedBox(height: 28),
        ],
        _heading(
          widget.editing ? 1 : 3,
          tr('Permissions', 'الصلاحيات'),
          tr('Switch on what this role may do.',
              'فعّل ما يُسمح لهذا الدور بفعله.'),
        ),
        if (_loadError != null)
          AccessNotice(_loadError!, theme.error)
        else if (catalogue == null)
          Padding(
            padding: const EdgeInsets.all(4),
            child: Text(tr('Loading…', 'جارٍ التحميل…'), style: inter(14)),
          )
        else ...[
          _searchField(),
          const SizedBox(height: 14),
          ..._permissionGroups(catalogue, theme),
        ],
      ],
    );
  }

  /// A black card that shows the role as it is being made: its name as typed, how far it
  /// reaches and how many permissions it holds. It is the page's one dark block.
  Widget _summaryCard() {
    final template = _template;
    final typed = _name.text.trim();
    final name = widget.editing
        ? (template?.nameIn(languageNow) ?? '')
        : (typed.isEmpty ? tr('Untitled role', 'دور بلا اسم') : typed);
    final scope = _scopes.where((s) => s.key == _scope).firstOrNull;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0x1FFFFFFF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.shield_outlined,
                    size: 22, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      inter(20, weight: FontWeight.w700, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            widget.editing
                ? tr(
                    'Change what this role may do. Its name and reach stay as they are.',
                    'غيّر ما يُسمح لهذا الدور بفعله. يبقى اسمه ومداه كما هما.')
                : template == null
                    ? tr(
                        'Name it, choose how far it reaches, then switch on what it may do.',
                        'سمِّه، واختر مداه، ثم فعّل ما يُسمح له بفعله.')
                    : tr('A copy of ${template.name} that you can change.',
                        'نسخة من ${template.nameIn(languageNow)} يمكنك تغييرها.'),
            style: inter(13, color: const Color(0xB3FFFFFF)),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (scope != null)
                _chip(Icons.visibility_outlined, scope.nameIn(languageNow)),
              _chip(
                  Icons.check_circle_outline_rounded,
                  tr('${_selected.length} permissions',
                      '${_selected.length} صلاحية')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0x1FFFFFFF),
          borderRadius: BorderRadius.circular(100),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 6),
            Text(text,
                style: inter(12, weight: FontWeight.w600, color: Colors.white)),
          ],
        ),
      );

  /// A numbered section title with one line under it saying what it is for.
  Widget _heading(int step, String title, String hint) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 0, 2, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Colors.black,
                shape: BoxShape.circle,
              ),
              child: Text('$step',
                  style:
                      inter(13, weight: FontWeight.w700, color: Colors.white)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: inter(17, weight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(hint, style: inter(12.5, color: mutedInk)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _detailsCard(FlutterFlowTheme theme) => AccessCard(children: [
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
      ]);

  /// The reaches as one card, a choice on each row.
  Widget _reachCard() {
    if (_scopes.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(4),
        child: Text(tr('Loading…', 'جارٍ التحميل…'), style: inter(14)),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < _scopes.length; i++) ...[
            if (i > 0) const Divider(height: 1, thickness: 1, color: hairline),
            _scopeOption(_scopes[i]),
          ],
        ],
      ),
    );
  }

  IconData _scopeIcon(String key) => switch (key) {
        'own' => Icons.person_outline_rounded,
        'branch' => Icons.storefront_outlined,
        _ => Icons.apartment_rounded,
      };

  Widget _scopeOption(AccessScope scope) {
    final picked = scope.key == _scope;

    return InkWell(
      onTap: () => setState(() => _scope = scope.key),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: picked ? Colors.black : fieldFill,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(_scopeIcon(scope.key),
                  size: 20, color: picked ? Colors.white : Colors.black),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(scope.nameIn(languageNow),
                      style: inter(15, weight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(scope.descriptionIn(languageNow),
                      style: inter(12.5, color: mutedInk)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AnimatedContainer(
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
          ],
        ),
      ),
    );
  }

  Widget _searchField() => TextField(
        controller: _query,
        style: inter(14.5, weight: FontWeight.w500),
        decoration: InputDecoration(
          isDense: true,
          hintText: tr('Search permissions', 'ابحث في الصلاحيات'),
          hintStyle: inter(14.5, color: const Color(0x44000000)),
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          suffixIcon: _query.text.isEmpty
              ? null
              : IconButton(
                  onPressed: _query.clear,
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: hairline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: hairline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Colors.black, width: 1.4),
          ),
        ),
      );

  bool _matches(PermissionInfo p, String module) {
    final q = _query.text.trim().toLowerCase();
    if (q.isEmpty) return true;

    return p.labelIn(languageNow).toLowerCase().contains(q) ||
        module.toLowerCase().contains(q);
  }

  List<Widget> _permissionGroups(
      List<PermissionInfo> catalogue, FlutterFlowTheme theme) {
    final searching = _query.text.trim().isNotEmpty;
    final widgets = <Widget>[];

    for (final group in groupPermissions(catalogue, languageNow)) {
      final cards = <Widget>[];
      for (final section in group.sections) {
        final shown = [
          for (final p in section.permissions)
            if (_matches(p, section.title)) p,
        ];
        if (shown.isEmpty) continue;
        cards.add(_moduleCard(group, section, shown, searching));
        cards.add(const SizedBox(height: 10));
      }
      if (cards.isEmpty) continue;

      widgets.add(Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
        child: Row(
          children: [
            Expanded(
              child: Text(group.title.toUpperCase(),
                  style: inter(11.5, weight: FontWeight.w700, color: mutedInk)
                      .copyWith(letterSpacing: 0.6)),
            ),
            Text(
              tr('${_countOn(group)} of ${_countAll(group)}',
                  '${_countOn(group)} من ${_countAll(group)}'),
              style: inter(12, weight: FontWeight.w600, color: mutedInk),
            ),
          ],
        ),
      ));
      widgets.addAll(cards);
    }

    if (widgets.isEmpty) {
      widgets.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
              tr('No permission matches that.', 'لا توجد صلاحية مطابقة.'),
              style: inter(14, color: mutedInk)),
        ),
      ));
    }

    return widgets;
  }

  int _countAll(PermissionGroup group) =>
      group.sections.fold(0, (sum, s) => sum + s.permissions.length);

  int _countOn(PermissionGroup group) => group.sections.fold(
      0,
      (sum, s) =>
          sum + s.permissions.where((p) => _selected.contains(p.key)).length);

  /// One module as a card that folds open: its name, how many of its permissions are on,
  /// and one switch for the lot (everything in it the person may grant).
  Widget _moduleCard(PermissionGroup group, PermissionSection section,
      List<PermissionInfo> shown, bool searching) {
    final id = '${group.domain}/${section.title}';
    final open = searching || _opened.contains(id);
    final grantable = [
      for (final p in section.permissions)
        if (_mayGrant(p.key)) p.key,
    ];
    final allOn = grantable.isNotEmpty && grantable.every(_selected.contains);
    final on =
        section.permissions.where((p) => _selected.contains(p.key)).length;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: searching
                ? null
                : () => setState(() {
                      open ? _opened.remove(id) : _opened.add(id);
                    }),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(section.title,
                            style: inter(15, weight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(
                          tr('$on of ${section.permissions.length} on',
                              '$on من ${section.permissions.length} مفعّلة'),
                          style: inter(12.5,
                              color: on > 0 ? Colors.black : mutedInk),
                        ),
                      ],
                    ),
                  ),
                  if (grantable.length > 1)
                    AccessSwitch(
                      value: allOn,
                      onChanged: _saving
                          ? null
                          : (value) => setState(() {
                                value
                                    ? _selected.addAll(grantable)
                                    : _selected.removeAll(grantable);
                              }),
                    ),
                  if (!searching)
                    Icon(
                      open
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: mutedInk,
                    ),
                ],
              ),
            ),
          ),
          if (open)
            for (final p in shown) ...[
              const Divider(height: 1, thickness: 1, color: hairline),
              _permissionRow(p),
            ],
        ],
      ),
    );
  }

  Widget _permissionRow(PermissionInfo permission) {
    final theme = FlutterFlowTheme.of(context);
    final on = _selected.contains(permission.key);
    final may = _mayGrant(permission.key);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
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
          AccessSwitch(
            value: on,
            onChanged: may && !_saving
                ? (value) => setState(() {
                      value
                          ? _selected.add(permission.key)
                          : _selected.remove(permission.key);
                    })
                : null,
          ),
        ],
      ),
    );
  }
}
