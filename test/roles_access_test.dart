import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haat/custom_code/access_api.dart';
import 'package:haat/custom_code/api_client.dart';
import 'package:haat/custom_code/token_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

AccessApi apiAnswering(int status, Map<String, dynamic> body,
    {void Function(http.Request)? seen}) {
  FlutterSecureStorage.setMockInitialValues({});

  return AccessApi(ApiClient(
    tokens: TokenStore(),
    baseUrl: 'http://stub.test/api/v1',
    inner: MockClient((request) async {
      seen?.call(request);
      return http.Response(jsonEncode(body), status,
          headers: {'content-type': 'application/json'});
    }),
  ));
}

Map<String, dynamic> envelope(dynamic data,
        {bool ok = true, String message = 'm', String messageAr = 'م'}) =>
    {
      'isSuccess': ok,
      'title': 't',
      'title_ar': 't',
      'message': message,
      'message_ar': messageAr,
      'data': data,
      'responseCode': ok ? 200 : 403,
    };

Map<String, dynamic> permission(
  String key,
  String label,
  String module,
  String domain, {
  String? moduleAr,
  bool platform = false,
  bool sensitive = false,
}) {
  final parts = key.split(':');

  return {
    'key': key,
    'resource': parts.first,
    'action': parts.last,
    'label': label,
    'labelAr': 'ع $label',
    'sensitive': sensitive,
    'module': module,
    'moduleAr': moduleAr ?? 'ع $module',
    'domain': domain,
    'platform': platform,
  };
}

/// The catalogue as the server orders it: by domain, then module, View first.
final catalogue = [
  permission('payment:read', 'View payments', 'Payment', 'sales'),
  permission('payment:create', 'Take a payment', 'Payment', 'sales'),
  permission('qr_code:read', 'View QR codes', 'QR Code', 'sales'),
  permission('stand:read', 'View stands', 'Stand (NFC)', 'customers'),
  permission('kyc:read', 'View KYC', 'KYC', 'compliance'),
  permission('payout:read', 'View payouts', 'Payout', 'finance'),
  permission('payout:approve', 'Approve a payout', 'Payout', 'finance',
      sensitive: true),
  permission('platform_kyc:approve', 'Approve KYC cases', 'Compliance cases',
      'platform',
      platform: true),
];

void main() {
  group('groupPermissions', () {
    final permissions = catalogue.map(PermissionInfo.fromData).toList();

    test('groups by the domain and module the server named', () {
      final groups = groupPermissions(permissions, 'en');

      expect(groups.map((g) => g.title), [
        'Sales & Payments',
        'Customers & Catalogue',
        'Compliance (KYC)',
        'Finance & Treasury',
      ]);
      expect(groups.first.sections.map((s) => s.title), ['Payment', 'QR Code']);
    });

    // "Kyc" and "Qr Code" came from capitalising the resource key.
    test('names modules as the server does, never from the resource key', () {
      final titles = groupPermissions(permissions, 'en')
          .expand((g) => g.sections)
          .map((s) => s.title)
          .toList();

      expect(titles, containsAll(['KYC', 'QR Code', 'Stand (NFC)']));
      expect(titles, isNot(contains('Kyc')));
      expect(titles, isNot(contains('Qr Code')));
      expect(titles, isNot(contains('Qr_code')));
    });

    test('keeps the order the server sent, View first', () {
      final payment = groupPermissions(permissions, 'en')
          .first
          .sections
          .first
          .permissions
          .map((p) => p.key);

      expect(payment, ['payment:read', 'payment:create']);

      final finance = groupPermissions(permissions, 'en')
          .last
          .sections
          .single
          .permissions
          .map((p) => p.key);

      expect(finance, ['payout:read', 'payout:approve']);
    });

    test('never lists a platform permission', () {
      final keys = groupPermissions(permissions, 'en')
          .expand((g) => g.sections)
          .expand((s) => s.permissions)
          .map((p) => p.key);

      expect(keys, isNot(contains('platform_kyc:approve')));
      expect(groupPermissions(permissions, 'en').map((g) => g.domain),
          isNot(contains('platform')));
    });

    test('reads in Arabic when asked to', () {
      final groups = groupPermissions(permissions, 'ar');

      expect(groups.first.title, 'المبيعات والمدفوعات');
      expect(groups.first.sections.first.title, 'ع Payment');
      expect(groups.first.sections.first.permissions.first.labelIn('ar'),
          'ع View payments');
    });

    // The server's own word is shown for a domain this app was not built with.
    test('shows an unknown domain as the server sent it', () {
      expect(permissionDomainName('treasury', 'en'), 'treasury');
      expect(permissionDomainName('finance', 'ar'), 'المالية والخزينة');
    });
  });

  group('AccessApi.permissions', () {
    test('drops a platform permission even if one arrives', () async {
      late http.Request sent;
      final api = apiAnswering(200, envelope(catalogue), seen: (r) => sent = r);

      final result = (await api.permissions()).valueOrNull!;

      expect(sent.url.path, '/api/v1/rbac/permissions');
      expect(result.length, catalogue.length - 1);
      expect(result.any((p) => p.platform), isFalse);
      expect(result.first.sensitive, isFalse);
      expect(result.last.sensitive, isTrue);
    });
  });

  group('scopes and roles', () {
    test('reads the three reaches with their words', () async {
      final api = apiAnswering(
        200,
        envelope([
          {
            'key': 'own',
            'name': 'Own records',
            'nameAr': 'سجلاته الخاصة',
            'description': 'Only the sales and records this person created.',
            'descriptionAr': 'المبيعات والسجلات التي أنشأها هذا الشخص فقط.',
          },
          {
            'key': 'branch',
            'name': 'Assigned branch',
            'nameAr': 'الفرع المعيّن',
            'description': 'Everything inside the assigned branch.',
            'descriptionAr': '',
          },
        ]),
      );

      final scopes = (await api.scopes()).valueOrNull!;

      expect(scopes.map((s) => s.key), ['own', 'branch']);
      expect(scopes.first.nameIn('en'), 'Own records');
      expect(scopes.first.nameIn('ar'), 'سجلاته الخاصة');
      // Falls back to English rather than showing nothing.
      expect(scopes.last.descriptionIn('ar'),
          'Everything inside the assigned branch.');
    });

    test('reads a role, built in or custom', () {
      final role = RoleInfo.fromData({
        'id': 'r1',
        'key': 'cashier',
        'name': 'Cashier',
        'nameAr': 'أمين الصندوق',
        'description': null,
        'scope': 'own',
        'isSystem': true,
        'permissions': ['payment:create', 7, 'payment:read'],
      });

      expect(role.isSystem, isTrue);
      expect(role.scope, 'own');
      expect(role.description, '');
      expect(role.permissions, ['payment:create', 'payment:read']);
      expect(role.nameIn('ar'), 'أمين الصندوق');
    });

    test('creating a role sends its scope, and shows the 403 as it is',
        () async {
      late http.Request sent;
      final api = apiAnswering(
        403,
        envelope(
          null,
          ok: false,
          message: 'You can only grant permissions you hold yourself.',
          messageAr: 'لا يمكنك منح إلا الصلاحيات التي تملكها بنفسك.',
        ),
        seen: (r) => sent = r,
      );

      final result = await api.createRole(
        key: 'shift_lead',
        name: ' Shift Lead ',
        nameAr: 'رئيس الوردية',
        scope: 'branch',
        permissions: ['payment:read'],
      );

      expect(sent.method, 'POST');
      expect(sent.url.path, '/api/v1/rbac/roles');
      expect(jsonDecode(sent.body), {
        'key': 'shift_lead',
        'name': 'Shift Lead',
        'nameAr': 'رئيس الوردية',
        'scope': 'branch',
        'permissions': ['payment:read'],
      });
      expect(result.isSuccess, isFalse);
      expect(result.messageIn('en'),
          'You can only grant permissions you hold yourself.');
      expect(result.messageIn('ar'),
          'لا يمكنك منح إلا الصلاحيات التي تملكها بنفسك.');
    });
  });

  group('roleKeyFrom', () {
    test('makes a key the server accepts', () {
      expect(roleKeyFrom('Shift Lead'), 'shift_lead');
      expect(roleKeyFrom('  Cashier (Night) copy '), 'cashier_night_copy');
      expect(roleKeyFrom('2nd shift'), 'role_2nd_shift');
    });

    test('has none for a name with no letters to use', () {
      expect(roleKeyFrom('رئيس الوردية'), isNull);
      expect(roleKeyFrom('123'), isNull);
      expect(roleKeyFrom(''), isNull);
    });

    test('is never longer than the server allows', () {
      expect(roleKeyFrom('a' * 100)!.length, 64);
    });
  });

  group('built-in role note', () {
    test('says what a built-in role is, in both languages', () {
      expect(builtInRoleNote('en'),
          'Built-in role · read-only. Duplicate it to customize.');
      expect(builtInRoleNote('ar'), contains('للقراءة فقط'));
    });
  });

  group('audit trail', () {
    test('reads a page of entries and the actions to filter by', () async {
      late http.Request sent;
      final api = apiAnswering(
        200,
        envelope({
          'entries': [
            {
              'id': 'a1',
              'at': '2026-11-20T09:15:00.000Z',
              'action': 'payout.requested',
              'actorName': 'Amna Hassan',
              'targetType': 'organization',
              'targetName': 'Amna Fabrics',
              'changes': {'reason': 'Supplier payment'},
            },
            {
              'id': 'a2',
              'at': '2026-11-19T09:15:00.000Z',
              'action': 'rbac.role_assigned',
              'actorName': null,
              'targetType': 'user',
              'targetName': '',
              'changes': null,
            },
          ],
          'total': 40,
          'page': 2,
          'pageSize': 25,
          'actions': ['payout.requested', 'rbac.role_assigned'],
        }),
        seen: (r) => sent = r,
      );

      final page =
          (await api.audit(page: 2, action: 'payout.requested')).valueOrNull!;

      expect(sent.url.path, '/api/v1/rbac/audit');
      expect(sent.url.queryParameters,
          {'page': '2', 'pageSize': '25', 'action': 'payout.requested'});
      expect(page.total, 40);
      expect(page.page, 2);
      expect(page.actions, ['payout.requested', 'rbac.role_assigned']);
      expect(page.entries.first.actorName, 'Amna Hassan');
      expect(page.entries.first.targetName, 'Amna Fabrics');
      expect(page.entries.first.reason, 'Supplier payment');
      expect(page.entries.last.actorName, isNull);
      expect(page.entries.last.targetName, isNull);
      expect(page.entries.last.reason, isNull);
    });

    test('puts an action in plain words, in both languages', () {
      expect(auditActionLabel('payout.requested', 'en'), 'Requested a payout');
      expect(auditActionLabel('payout.requested', 'ar'), 'طلب تحويلاً');
      expect(auditActionLabel('payout.approved_by_requester', 'en'),
          'Approved their own payout');
    });

    // Not shown as it is stored.
    test('makes an action without wording readable', () {
      expect(auditActionLabel('ledger.bank_account_linked', 'en'),
          'Ledger bank account linked');
      expect(auditActionLabel('', 'en'), '');
    });
  });

  group('refund limits', () {
    test('reads the limits, none being null', () async {
      final api = apiAnswering(
        200,
        envelope([
          {
            'roleKey': 'supervisor',
            'roleName': 'Supervisor',
            'roleNameAr': 'مشرف',
            'action': 'refund',
            'maxAmountMinor': '50000',
          },
          {
            'roleKey': 'supervisor',
            'roleName': 'Supervisor',
            'roleNameAr': 'مشرف',
            'action': 'void',
            'maxAmountMinor': null,
          },
        ]),
      );

      final limits = (await api.limits()).valueOrNull!;

      expect(limits.first.maxAmountMinor, BigInt.from(50000));
      expect(limits.last.maxAmountMinor, isNull);
      expect(limits.first.roleNameIn('ar'), 'مشرف');
      expect(reversalActionLabel('invoice_cancel', 'en'), 'Cancel an invoice');
    });

    test('sets a limit, and removes one with null', () async {
      late http.Request sent;
      final api = apiAnswering(
        200,
        envelope({
          'roleKey': 'supervisor',
          'roleName': 'Supervisor',
          'roleNameAr': 'مشرف',
          'action': 'refund',
          'maxAmountMinor': '50000',
        }),
        seen: (r) => sent = r,
      );

      await api.setLimit(
          roleKey: 'supervisor',
          action: 'refund',
          maxAmountMinor: BigInt.from(50000));

      expect(sent.method, 'PUT');
      expect(sent.url.path, '/api/v1/rbac/limits');
      expect(jsonDecode(sent.body), {
        'roleKey': 'supervisor',
        'action': 'refund',
        'maxAmountMinor': '50000',
      });

      await api.setLimit(
          roleKey: 'supervisor', action: 'refund', maxAmountMinor: null);

      expect(jsonDecode(sent.body)['maxAmountMinor'], isNull);
    });

    test('reads the reasons a reversal can be given for', () async {
      final api = apiAnswering(
        200,
        envelope([
          {
            'code': 'customer_request',
            'label': 'Customer asked for it',
            'labelAr': 'طلب العميل ذلك',
            'needsNote': false,
          },
          {
            'code': 'other',
            'label': 'Something else',
            'labelAr': 'سبب آخر',
            'needsNote': true,
          },
        ]),
      );

      final reasons = (await api.reversalReasons()).valueOrNull!;

      expect(reasons.map((r) => r.code), ['customer_request', 'other']);
      expect(reasons.last.needsNote, isTrue);
      expect(reasons.first.labelIn('ar'), 'طلب العميل ذلك');
    });
  });
}
