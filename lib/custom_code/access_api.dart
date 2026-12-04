import '/custom_code/api_client.dart';
import '/custom_code/api_result.dart';

/// What the signed-in person is allowed to do, as `resource:action` keys.
///
/// Read from the server's database rather than from the token, so a role changed a
/// moment ago shows up on the next read. Screens use it only to hide controls the person
/// cannot use — a courtesy, not a security measure: every route still checks the same
/// keys server-side.
///
/// Also the roles side of the same endpoints: the permission catalogue, the reaches a
/// role can have, the roles themselves, the audit trail and the refund limits.
class AccessApi {
  AccessApi(this._client);

  final ApiClient _client;

  Future<ApiResult<List<String>>> mine() => _client.get(
        '/rbac/me',
        parse: (envelope) {
          final data = envelope.data;
          final keys =
              data is Map<String, dynamic> ? data['permissions'] : null;

          return (keys is List ? keys : const []).whereType<String>().toList();
        },
      );

  /// Every permission a business can grant, already in the order to show them: by
  /// domain, then module, with View first. Platform permissions are never sent to a
  /// business, and [visiblePermissions] drops one anyway should a payload carry it.
  Future<ApiResult<List<PermissionInfo>>> permissions() => _client.get(
        '/rbac/permissions',
        parse: (envelope) => visiblePermissions(envelope.list
            .whereType<Map<String, dynamic>>()
            .map(PermissionInfo.fromData)
            .toList()),
      );

  /// The reaches a role can be given: its own records, the assigned branch, or the
  /// organization.
  Future<ApiResult<List<AccessScope>>> scopes() => _client.get(
        '/rbac/scopes',
        parse: (envelope) => envelope.list
            .whereType<Map<String, dynamic>>()
            .map(AccessScope.fromData)
            .toList(),
      );

  Future<ApiResult<List<RoleInfo>>> roles() => _client.get(
        '/rbac/roles',
        parse: (envelope) => envelope.list
            .whereType<Map<String, dynamic>>()
            .map(RoleInfo.fromData)
            .toList(),
      );

  /// Makes a custom role. Refused with 403 when it would grant more than the caller
  /// holds, and the message says so — show it as it is.
  Future<ApiResult<RoleInfo>> createRole({
    required String key,
    required String name,
    required String nameAr,
    String? description,
    required String scope,
    required List<String> permissions,
  }) =>
      _client.post(
        '/rbac/roles',
        body: {
          'key': key,
          'name': name.trim(),
          'nameAr': nameAr.trim(),
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          'scope': scope,
          'permissions': permissions,
        },
        parse: (envelope) => RoleInfo.fromData(envelope.object),
      );

  /// Replaces a custom role's permissions. Built-in roles are refused.
  Future<ApiResult<bool>> updateRolePermissions(
    String roleId,
    List<String> permissions,
  ) =>
      _client.patch(
        '/rbac/roles/$roleId/permissions',
        body: {'permissions': permissions},
        parse: (_) => true,
      );

  /// Switches a role on or off for this business. Needs `role:update`.
  Future<ApiResult<bool>> setRoleEnabled(String roleId, bool enabled) =>
      _client.patch(
        '/rbac/roles/$roleId/enabled',
        body: {'enabled': enabled},
        parse: (_) => true,
      );

  /// What the business's own team has done, newest first. Needs `audit_log:read`.
  ///
  /// [action] is an exact key from a previous page's [AuditPage.actions].
  Future<ApiResult<AuditPage>> audit({
    int page = 1,
    int pageSize = 25,
    String? action,
    String? actorId,
    DateTime? since,
    DateTime? until,
  }) =>
      _client.get(
        '/rbac/audit',
        query: {
          'page': '$page',
          'pageSize': '$pageSize',
          if (action != null && action.isNotEmpty) 'action': action,
          if (actorId != null && actorId.isNotEmpty) 'actorId': actorId,
          if (since != null) 'since': since.toUtc().toIso8601String(),
          if (until != null) 'until': until.toUtc().toIso8601String(),
        },
        parse: (envelope) => AuditPage.fromData(envelope.object),
      );

  /// How much each role may refund, void or cancel an invoice for on its own.
  Future<ApiResult<List<ReversalLimit>>> limits() => _client.get(
        '/rbac/limits',
        parse: (envelope) => envelope.list
            .whereType<Map<String, dynamic>>()
            .map(ReversalLimit.fromData)
            .toList(),
      );

  /// Sets a role's ceiling, or removes it with a null [maxAmountMinor]. Needs
  /// `role:update`.
  Future<ApiResult<ReversalLimit>> setLimit({
    required String roleKey,
    required String action,
    required BigInt? maxAmountMinor,
  }) =>
      _client.put(
        '/rbac/limits',
        body: {
          'roleKey': roleKey,
          'action': action,
          'maxAmountMinor': maxAmountMinor?.toString(),
        },
        parse: (envelope) => ReversalLimit.fromData(envelope.object),
      );

  /// The reasons a reversal can be given for, in both languages.
  Future<ApiResult<List<ReversalReason>>> reversalReasons() => _client.get(
        '/rbac/reversal-reasons',
        parse: (envelope) => envelope.list
            .whereType<Map<String, dynamic>>()
            .map(ReversalReason.fromData)
            .toList(),
      );
}

String _text(Object? value) => value is String ? value : '';

/// [arabic] when the language is Arabic and the server sent one, otherwise [english].
String _pick(String languageCode, String english, String arabic) =>
    languageCode == 'ar' && arabic.isNotEmpty ? arabic : english;

/// One permission in the catalogue a role editor renders.
class PermissionInfo {
  const PermissionInfo({
    required this.key,
    required this.resource,
    required this.action,
    required this.label,
    required this.labelAr,
    required this.sensitive,
    required this.module,
    required this.moduleAr,
    required this.domain,
    required this.platform,
  });

  /// `resource:action` — what a role stores and the server checks.
  final String key;
  final String resource;
  final String action;

  /// "View payouts" — the permission in words.
  final String label;
  final String labelAr;

  /// Re-checked against the database on every use, so worth marking on screen.
  final bool sensitive;

  /// The module it is listed under, as the business names it: "KYC", "QR Code",
  /// "Stand (NFC)". Never made by capitalising [resource] — that is how "Kyc" and
  /// "Qr Code" came to be on screen.
  final String module;
  final String moduleAr;

  /// The group the module sits in: `sales`, `customers`, `compliance`, `finance`,
  /// `organization`. See [permissionDomainName].
  final String domain;

  /// The back office's own. Never offered to a business.
  final bool platform;

  String labelIn(String languageCode) => _pick(languageCode, label, labelAr);

  String moduleIn(String languageCode) => _pick(languageCode, module, moduleAr);

  factory PermissionInfo.fromData(Map<String, dynamic> data) => PermissionInfo(
        key: _text(data['key']),
        resource: _text(data['resource']),
        action: _text(data['action']),
        label: _text(data['label']),
        labelAr: _text(data['labelAr']),
        sensitive: data['sensitive'] == true,
        module: _text(data['module']),
        moduleAr: _text(data['moduleAr']),
        domain: _text(data['domain']),
        platform: data['platform'] == true,
      );
}

/// The catalogue without the back office's permissions and without anything unnamed.
///
/// The server already leaves platform permissions out for a business. This is the second
/// lock on the same door: a role made here is never given one by accident.
List<PermissionInfo> visiblePermissions(List<PermissionInfo> all) =>
    all.where((p) => !p.platform && p.key.isNotEmpty).toList();

/// What a permission domain is called on screen. The server sends the key.
const Map<String, (String, String)> _domainNames = {
  'sales': ('Sales & Payments', 'المبيعات والمدفوعات'),
  'customers': ('Customers & Catalogue', 'العملاء والكتالوج'),
  'compliance': ('Compliance (KYC)', 'الامتثال (KYC)'),
  'finance': ('Finance & Treasury', 'المالية والخزينة'),
  'organization': ('Organization & Access', 'المؤسسة والصلاحيات'),
};

/// A domain's heading in [languageCode]; a domain this app has not heard of shows as the
/// server sent it, rather than as a guess.
String permissionDomainName(String domain, String languageCode) {
  final names = _domainNames[domain];

  return names == null ? domain : (languageCode == 'ar' ? names.$2 : names.$1);
}

/// The permissions of one module, in the order the server sent them.
class PermissionSection {
  const PermissionSection(this.title, this.permissions);

  final String title;
  final List<PermissionInfo> permissions;
}

/// One domain's modules.
class PermissionGroup {
  const PermissionGroup(this.domain, this.title, this.sections);

  final String domain;
  final String title;
  final List<PermissionSection> sections;
}

/// The catalogue as headings a person can read: domain, then module, then permission.
///
/// Keeps the server's order — domains as they first appear, View first within a module —
/// and names everything from the fields the server sent. Platform permissions are left
/// out.
List<PermissionGroup> groupPermissions(
  List<PermissionInfo> permissions,
  String languageCode,
) {
  final domains = <String, Map<String, List<PermissionInfo>>>{};

  for (final permission in visiblePermissions(permissions)) {
    final sections = domains.putIfAbsent(permission.domain, () => {});
    sections
        .putIfAbsent(permission.moduleIn(languageCode), () => [])
        .add(permission);
  }

  return [
    for (final domain in domains.entries)
      PermissionGroup(
        domain.key,
        permissionDomainName(domain.key, languageCode),
        [
          for (final section in domain.value.entries)
            PermissionSection(section.key, section.value),
        ],
      ),
  ];
}

/// How far a role reaches, in words: "Own records", "Assigned branch", "Organization".
class AccessScope {
  const AccessScope({
    required this.key,
    required this.name,
    required this.nameAr,
    required this.description,
    required this.descriptionAr,
  });

  /// `own`, `branch` or `organization` — what a role stores.
  final String key;
  final String name;
  final String nameAr;
  final String description;
  final String descriptionAr;

  String nameIn(String languageCode) => _pick(languageCode, name, nameAr);

  String descriptionIn(String languageCode) =>
      _pick(languageCode, description, descriptionAr);

  factory AccessScope.fromData(Map<String, dynamic> data) => AccessScope(
        key: _text(data['key']),
        name: _text(data['name']),
        nameAr: _text(data['nameAr']),
        description: _text(data['description']),
        descriptionAr: _text(data['descriptionAr']),
      );
}

/// A role: a built-in one, or one this business made.
class RoleInfo {
  const RoleInfo({
    required this.id,
    required this.key,
    required this.name,
    required this.nameAr,
    required this.description,
    required this.scope,
    required this.isSystem,
    this.enabled = true,
    required this.permissions,
  });

  final String id;
  final String key;
  final String name;
  final String nameAr;
  final String description;

  /// The role's [AccessScope.key].
  final String scope;

  /// Built in: the same for every business, and read-only.
  final bool isSystem;

  /// Switched on for this business. A role that is off is not offered when giving
  /// someone a role, and the server refuses a new grant of it.
  final bool enabled;
  final List<String> permissions;

  String nameIn(String languageCode) => _pick(languageCode, name, nameAr);

  factory RoleInfo.fromData(Map<String, dynamic> data) => RoleInfo(
        id: _text(data['id']),
        key: _text(data['key']),
        name: _text(data['name']),
        nameAr: _text(data['nameAr']),
        description: _text(data['description']),
        scope: _text(data['scope']),
        isSystem: data['isSystem'] == true,
        enabled: data['enabled'] != false,
        permissions: (data['permissions'] is List
                ? data['permissions'] as List
                : const [])
            .whereType<String>()
            .toList(),
      );
}

/// Said under a built-in role, which cannot be changed.
String builtInRoleNote(String languageCode) => languageCode == 'ar'
    ? 'دور مدمج · للقراءة فقط. انسخه لتخصيصه.'
    : 'Built-in role · read-only. Duplicate it to customize.';

/// A role key made from its name: lowercase letters, digits and underscores, starting
/// with a letter — the shape the server accepts. Null when the name has none to use, as
/// an Arabic-only name does; the screen then asks for the English one.
String? roleKeyFrom(String name) {
  final slug = name
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  if (slug.isEmpty || !RegExp(r'[a-z]').hasMatch(slug)) return null;

  final key = RegExp(r'^[a-z]').hasMatch(slug) ? slug : 'role_$slug';

  return key.length > 64 ? key.substring(0, 64) : key;
}

/// One thing somebody on the team did, as the audit trail records it.
class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.at,
    required this.action,
    required this.actorName,
    required this.targetType,
    required this.targetName,
    required this.changes,
  });

  final String id;
  final DateTime at;

  /// The action's key — `payout.requested`. See [auditActionLabel] for the words.
  final String action;

  /// Null when the person is not one the server can name.
  final String? actorName;
  final String targetType;
  final String? targetName;
  final Map<String, dynamic> changes;

  /// The reason somebody gave, when the entry carries one.
  String? get reason {
    final value = changes['reason'] ?? changes['note'];

    return value is String && value.trim().isNotEmpty ? value.trim() : null;
  }

  factory AuditEntry.fromData(Map<String, dynamic> data) => AuditEntry(
        id: _text(data['id']),
        at: DateTime.tryParse(_text(data['at']))?.toLocal() ??
            DateTime.fromMillisecondsSinceEpoch(0),
        action: _text(data['action']),
        actorName: data['actorName'] is String &&
                (data['actorName'] as String).trim().isNotEmpty
            ? (data['actorName'] as String).trim()
            : null,
        targetType: _text(data['targetType']),
        targetName: data['targetName'] is String &&
                (data['targetName'] as String).trim().isNotEmpty
            ? (data['targetName'] as String).trim()
            : null,
        changes: data['changes'] is Map<String, dynamic>
            ? data['changes'] as Map<String, dynamic>
            : const <String, dynamic>{},
      );
}

/// One page of the audit trail, and what to filter it by.
class AuditPage {
  const AuditPage({
    required this.entries,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.actions,
  });

  final List<AuditEntry> entries;
  final int total;
  final int page;
  final int pageSize;

  /// Every action present in the log, for the filter to offer real values.
  final List<String> actions;

  factory AuditPage.fromData(Map<String, dynamic> data) {
    int number(Object? value, int fallback) =>
        value is num ? value.toInt() : fallback;

    return AuditPage(
      entries: (data['entries'] is List ? data['entries'] as List : const [])
          .whereType<Map<String, dynamic>>()
          .map(AuditEntry.fromData)
          .toList(),
      total: number(data['total'], 0),
      page: number(data['page'], 1),
      pageSize: number(data['pageSize'], 25),
      actions: (data['actions'] is List ? data['actions'] as List : const [])
          .whereType<String>()
          .toList(),
    );
  }
}

/// What the audit trail's action keys say, in words, in English and Arabic.
const Map<String, (String, String)> _auditActions = {
  'payout.requested': ('Requested a payout', 'طلب تحويلاً'),
  'payout.approved': ('Approved a payout', 'اعتمد تحويلاً'),
  'payout.approved_by_requester': (
    'Approved their own payout',
    'اعتمد تحويله بنفسه',
  ),
  'payout.declined': ('Declined a payout', 'رفض تحويلاً'),
  'payout.rejected': ('Declined a payout', 'رفض تحويلاً'),
  'payout.cancelled': ('Cancelled a payout', 'ألغى تحويلاً'),
  'payment.confirmed': ('Confirmed a payment', 'أكد دفعة'),
  'payment.invoice_created': ('Created an invoice', 'أنشأ فاتورة'),
  'payment.paid_from_wallet': ('Paid from the wallet', 'دفع من المحفظة'),
  'payment.request_created': ('Created a payment request', 'أنشأ طلب دفع'),
  'payment.request_cancelled': ('Cancelled a payment request', 'ألغى طلب دفع'),
  'payment.request_declined': ('Declined a payment request', 'رفض طلب دفع'),
  'rbac.role_created': ('Created a role', 'أنشأ دورًا'),
  'rbac.role_deleted': ('Deleted a role', 'حذف دورًا'),
  'rbac.role_permissions_changed': (
    'Changed a role’s permissions',
    'غيّر صلاحيات دور',
  ),
  'rbac.role_assigned': ('Gave someone a role', 'منح شخصًا دورًا'),
  'rbac.role_revoked': ('Took a role away', 'سحب دورًا'),
  'rbac.reversal_limit_changed': (
    'Changed a refund limit',
    'غيّر حد الاسترداد',
  ),
  'staff.created': ('Added a team member', 'أضاف عضوًا إلى الفريق'),
  'staff.password_reset': ('Reset a password', 'أعاد تعيين كلمة مرور'),
  'team.member_removed': ('Removed a team member', 'أزال عضوًا من الفريق'),
  'branch.created': ('Added a branch', 'أضاف فرعًا'),
  'branch.closed': ('Closed a branch', 'أغلق فرعًا'),
  'merchant.product_created': ('Added a product', 'أضاف منتجًا'),
  'merchant.product_changed': ('Changed a product', 'عدّل منتجًا'),
  'merchant.product_removed': ('Removed a product', 'حذف منتجًا'),
  'organization.profile_updated': (
    'Updated the business profile',
    'حدّث ملف النشاط',
  ),
  'stand.requested': ('Requested a stand', 'طلب حاملًا'),
  'stand.cancelled': ('Cancelled a stand request', 'ألغى طلب حامل'),
  'kyc.submitted': ('Submitted verification', 'قدّم التحقق'),
  'kyc.document_uploaded': ('Uploaded a document', 'رفع مستندًا'),
  'kyc.document_removed': ('Removed a document', 'حذف مستندًا'),
  'session.signed_in': ('Signed in', 'سجّل الدخول'),
  'session.signed_out': ('Signed out', 'سجّل الخروج'),
  'device.bound': ('Linked a device', 'ربط جهازًا'),
  'device.revoked': ('Removed a device', 'أزال جهازًا'),
  'user.biometric_registered': ('Turned on biometrics', 'فعّل البصمة'),
  'user.biometric_removed': ('Turned off biometrics', 'أوقف البصمة'),
};

/// An audit action in plain words. A key this app has no wording for is made readable
/// instead — `ledger.bank_account_linked` is "Ledger bank account linked" — rather than
/// shown as it is stored.
String auditActionLabel(String action, String languageCode) {
  final known = _auditActions[action];
  if (known != null) return languageCode == 'ar' ? known.$2 : known.$1;

  final words = action
      .replaceAll(RegExp(r'[._\-]+'), ' ')
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return action;

  final sentence = words.join(' ');

  return sentence[0].toUpperCase() + sentence.substring(1);
}

/// The most one role may reverse alone, for one kind of reversal.
class ReversalLimit {
  const ReversalLimit({
    required this.roleKey,
    required this.roleName,
    required this.roleNameAr,
    required this.action,
    required this.maxAmountMinor,
  });

  final String roleKey;
  final String roleName;
  final String roleNameAr;

  /// `refund`, `void` or `invoice_cancel`.
  final String action;

  /// Null is no limit, which is where every role starts.
  final BigInt? maxAmountMinor;

  String roleNameIn(String languageCode) =>
      _pick(languageCode, roleName, roleNameAr);

  factory ReversalLimit.fromData(Map<String, dynamic> data) => ReversalLimit(
        roleKey: _text(data['roleKey']),
        roleName: _text(data['roleName']),
        roleNameAr: _text(data['roleNameAr']),
        action: _text(data['action']),
        maxAmountMinor: data['maxAmountMinor'] == null
            ? null
            : BigInt.tryParse('${data['maxAmountMinor']}'),
      );
}

/// What a kind of reversal is called.
String reversalActionLabel(String action, String languageCode) {
  final ar = languageCode == 'ar';

  return switch (action) {
    'refund' => ar ? 'استرداد' : 'Refund',
    'void' => ar ? 'إبطال' : 'Void',
    'invoice_cancel' => ar ? 'إلغاء فاتورة' : 'Cancel an invoice',
    _ => action,
  };
}

/// A reason a refund, void or cancellation can be given for.
class ReversalReason {
  const ReversalReason({
    required this.code,
    required this.label,
    required this.labelAr,
    required this.needsNote,
  });

  final String code;
  final String label;
  final String labelAr;

  /// Wants a sentence of explanation as well as the code.
  final bool needsNote;

  String labelIn(String languageCode) => _pick(languageCode, label, labelAr);

  factory ReversalReason.fromData(Map<String, dynamic> data) => ReversalReason(
        code: _text(data['code']),
        label: _text(data['label']),
        labelAr: _text(data['labelAr']),
        needsNote: data['needsNote'] == true,
      );
}
