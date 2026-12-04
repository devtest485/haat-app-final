// Automatic FlutterFlow imports
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/custom_code/actions/index.dart'; // Imports custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
import 'dart:ui' as ui;
import 'package:google_fonts/google_fonts.dart';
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
    if (!widget.editing) return _wizard(context);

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
        _heading(
          1,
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

  // ── Create wizard ─────────────────────────────────────────────────────────────
  //
  // Making a role is a run of short steps, laid out like adding a staff member: a progress
  // line, a back arrow, a big title, then one thing to fill in. Name first, then the
  // description and reach, then the permissions one group at a time (sales, customers
  // and on, in the order the server names them).

  int _step = 0;

  TextStyle _mont(double size, FontWeight weight, Color color,
          {double? height}) =>
      GoogleFonts.montserrat(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: 0.0,
      );

  /// The permission groups that get a step: every group the person may grant something
  /// from, or that a copied role already uses.
  List<PermissionGroup> get _stepGroups {
    final catalogue = _catalogue;
    if (catalogue == null) return const [];

    return [
      for (final group in groupPermissions(catalogue, languageNow))
        if (group.sections.any((s) => s.permissions
            .any((p) => _mayGrant(p.key) || _selected.contains(p.key))))
          group,
    ];
  }

  bool get _nameStepReady =>
      _name.text.trim().length >= 2 &&
      _nameAr.text.trim().length >= 2 &&
      _key != null;

  void _back() {
    if (_step == 0) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _step--;
        _error = null;
      });
    }
  }

  Widget _wizard(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final groups = _stepGroups;
    final total = 2 + groups.length;
    final step = _step.clamp(0, total - 1);
    final onGroup = step >= 2 ? groups[step - 2] : null;
    final last = _catalogue != null && step == total - 1;

    final canContinue = switch (step) {
      0 => _nameStepReady,
      1 => _scope != null && _catalogue != null,
      _ => !last || _ready,
    };

    final (String title, String subtitle) = switch (step) {
      0 => (
          tr('Role name', 'اسم الدور'),
          tr('Give the role a name your team will recognise, in English and Arabic.',
              'أعطِ الدور اسمًا يعرفه فريقك، بالإنجليزية والعربية.'),
        ),
      1 => (
          tr('Description', 'الوصف'),
          tr('Say what the role is for, and how far it can see.',
              'اذكر الغرض من الدور ومدى ما يمكنه رؤيته.'),
        ),
      _ => (
          onGroup!.title,
          tr('Switch on what this role may do in ${onGroup.title}.',
              'فعّل ما يُسمح لهذا الدور بفعله في ${onGroup.title}.'),
        ),
    };

    return Directionality(
      textDirection: readingDirection,
      child: PopScope(
        canPop: step == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back();
        },
        child: Scaffold(
          backgroundColor: theme.secondaryBackground,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      for (var i = 0; i < total; i++) ...[
                        if (i > 0) const SizedBox(width: 4),
                        Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            height: 3,
                            decoration: BoxDecoration(
                              color: i <= step
                                  ? theme.primaryBackground
                                  : const Color(0x26000000),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 19),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: InkWell(
                      onTap: _back,
                      child: Icon(Icons.arrow_back,
                          size: 24, color: theme.primaryBackground),
                    ),
                  ),
                  const SizedBox(height: 19),
                  Expanded(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              style: _mont(30, FontWeight.w600,
                                  theme.primaryBackground)),
                          const SizedBox(height: 9),
                          Text(subtitle,
                              style: _mont(15, FontWeight.normal,
                                  const Color(0x67000000),
                                  height: 1.4)),
                          const SizedBox(height: 24),
                          if (step == 0) ..._nameStep(theme),
                          if (step == 1) ..._descriptionStep(theme),
                          if (onGroup != null) ..._groupStep(onGroup, theme),
                          if (_loadError != null) ...[
                            const SizedBox(height: 12),
                            AccessNotice(_loadError!, theme.error),
                          ],
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    AccessNotice(_error!, theme.error),
                    const SizedBox(height: 10),
                  ],
                  if (last && _selected.isEmpty) ...[
                    Text(
                      tr('Switch on at least one permission to create the role.',
                          'فعّل صلاحية واحدة على الأقل لإنشاء الدور.'),
                      style: _mont(12.5, FontWeight.w500, mutedInk),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(106),
                      onTap: !canContinue || _saving
                          ? null
                          : () {
                              if (last) {
                                _save();
                              } else {
                                setState(() {
                                  _step = step + 1;
                                  _error = null;
                                });
                              }
                            },
                      child: Container(
                        width: double.infinity,
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: canContinue && !_saving
                              ? theme.primaryBackground
                              : const Color(0xFFD9D9D9),
                          borderRadius: BorderRadius.circular(106),
                        ),
                        child: Text(
                          _saving
                              ? tr('Saving…', 'جارٍ الحفظ…')
                              : last
                                  ? tr('Create role', 'إنشاء الدور')
                                  : tr('Continue', 'متابعة'),
                          style: _mont(18, FontWeight.w600, theme.primaryText),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// A field in the staff screens' style: a hairline box that turns black once its value
  /// is good.
  Widget _box(TextEditingController controller,
          {required String hint,
          required bool good,
          int lines = 1,
          ui.TextDirection? direction}) =>
      Container(
        constraints: BoxConstraints(minHeight: lines > 1 ? 104 : 52),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: AlignmentDirectional.centerStart,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: good
                ? FlutterFlowTheme.of(context).primaryBackground
                : const Color(0xFFD9D9D9),
          ),
        ),
        child: TextField(
          controller: controller,
          textDirection: direction,
          minLines: lines,
          maxLines: lines,
          keyboardType:
              lines > 1 ? TextInputType.multiline : TextInputType.text,
          textCapitalization: TextCapitalization.sentences,
          style: _mont(15, FontWeight.w500,
              FlutterFlowTheme.of(context).primaryBackground),
          decoration: InputDecoration(
            isDense: true,
            border: InputBorder.none,
            hintText: hint,
            hintStyle: _mont(15, FontWeight.w500, const Color(0x44000000)),
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      );

  Widget _fieldLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Text(text,
            style: _mont(13, FontWeight.w500,
                FlutterFlowTheme.of(context).primaryBackground)),
      );

  List<Widget> _nameStep(FlutterFlowTheme theme) => [
        _fieldLabel(tr('Role name', 'اسم الدور')),
        _box(_name,
            hint: 'Shift Lead',
            good: _name.text.trim().length >= 2 && _key != null),
        if (_name.text.trim().length >= 2 && _key == null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              tr('Use letters in the English name.',
                  'استخدم أحرفًا في الاسم الإنجليزي.'),
              style: _mont(12, FontWeight.w500, theme.error),
            ),
          ),
        const SizedBox(height: 24),
        _fieldLabel(tr('Role name in Arabic', 'اسم الدور بالعربية')),
        _box(_nameAr,
            hint: 'رئيس الوردية',
            good: _nameAr.text.trim().length >= 2,
            direction: ui.TextDirection.rtl),
      ];

  List<Widget> _descriptionStep(FlutterFlowTheme theme) => [
        _fieldLabel(tr('Description (optional)', 'الوصف (اختياري)')),
        _box(_description,
            hint: tr('Leads the shop floor', 'يقود العمل في المتجر'),
            good: _description.text.trim().isNotEmpty,
            lines: 3),
        const SizedBox(height: 28),
        _fieldLabel(tr('Reach', 'المدى')),
        _reachCard(),
      ];

  List<Widget> _groupStep(PermissionGroup group, FlutterFlowTheme theme) => [
        for (final section in group.sections)
          if (section.permissions.isNotEmpty) ...[
            _moduleCard(group, section, section.permissions, true),
            const SizedBox(height: 10),
          ],
      ];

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
