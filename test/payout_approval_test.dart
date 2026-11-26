import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haat/custom_code/api_client.dart';
import 'package:haat/custom_code/payout_api.dart';
import 'package:haat/custom_code/token_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> payout(Map<String, dynamic> extra) => {
      'id': 'p1',
      'currency': 'SDG',
      'amountMinor': '300000',
      'feeMinor': '500',
      'totalMinor': '300500',
      'destination': {
        'bankName': 'Bank of Khartoum',
        'accountName': 'Amna Fabrics',
        'accountNumber': '0012345678901',
      },
      'status': 'requested',
      'requestedAt': '2026-09-26T12:38:00.000Z',
      ...extra,
    };

PayoutApi apiAnswering(
    int status, Map<String, dynamic> body, void Function(http.Request) seen) {
  FlutterSecureStorage.setMockInitialValues({});

  return PayoutApi(ApiClient(
    tokens: TokenStore(),
    baseUrl: 'http://stub.test/api/v1',
    inner: MockClient((request) async {
      seen(request);
      return http.Response(jsonEncode(body), status,
          headers: {'content-type': 'application/json'});
    }),
  ));
}

Map<String, dynamic> envelope(dynamic data,
        {bool ok = true, String message = 'm'}) =>
    {
      'isSuccess': ok,
      'title': 't',
      'title_ar': 't',
      'message': message,
      'message_ar': message,
      'data': data,
      'responseCode': ok ? 200 : 403,
    };

void main() {
  group('Payout approval fields', () {
    test('reads the approval fields the platform now sends', () {
      final read = Payout.fromData(payout({
        'requestedByUserId': 'u1',
        'approvalStatus': 'approved',
        'approvalDecidedByUserId': 'u2',
        'approvalDecidedAt': '2026-09-26T13:00:00.000Z',
        'approvalNote': 'Supplier is waiting at the bank',
        'approvalOverride': true,
        'destinationMasked': 'Bank of Khartoum ••8901',
      }));

      expect(read.approval, PayoutApproval.approved);
      expect(read.requestedByUserId, 'u1');
      expect(read.approvalDecidedByUserId, 'u2');
      expect(read.approvalDecidedAt, isNotNull);
      expect(read.approvalNote, 'Supplier is waiting at the bank');
      expect(read.approvalOverride, isTrue);
      expect(read.destinationMasked, 'Bank of Khartoum ••8901');
      expect(read.destinationLine, 'Bank of Khartoum ••8901');
    });

    // A payout from a server that knows nothing of approval reads as it always did.
    test('a payout without approval fields needs none', () {
      final read = Payout.fromData(payout({}));

      expect(read.approval, PayoutApproval.notRequired);
      expect(read.approvalOverride, isFalse);
      expect(read.approvalNote, isNull);
      expect(read.awaitsApproval, isFalse);
      expect(read.destinationLine, 'Bank of Khartoum ••8901');
      expect(approvalBadge(read, 'en'), isNull);
    });

    test('an approval state this app does not know reads as none needed', () {
      expect(PayoutApproval.parse('something_new'), PayoutApproval.notRequired);
      expect(PayoutApproval.parse(null), PayoutApproval.notRequired);
      expect(PayoutApproval.parse('pending'), PayoutApproval.pending);
    });
  });

  group('approvalBadge', () {
    test('labels a payout waiting for approval, in both languages', () {
      final waiting = Payout.fromData(payout({'approvalStatus': 'pending'}));

      expect(waiting.awaitsApproval, isTrue);
      expect(approvalBadge(waiting, 'en'), 'Waiting for approval');
      expect(approvalBadge(waiting, 'ar'), 'بانتظار الموافقة');
    });

    // The requester can still cancel, and a cancelled payout is not waiting any more.
    test('a payout withdrawn while it waited says nothing of approval', () {
      final withdrawn = Payout.fromData(
          payout({'approvalStatus': 'pending', 'status': 'cancelled'}));

      expect(withdrawn.awaitsApproval, isFalse);
      expect(approvalBadge(withdrawn, 'en'), isNull);
    });

    test('labels an approved payout', () {
      final approved = Payout.fromData(payout({'approvalStatus': 'approved'}));

      expect(approvalBadge(approved, 'en'), 'Approved');
      expect(approvalBadge(approved, 'ar'), 'تمت الموافقة');
    });

    test('labels a declined payout with the reason', () {
      final declined = Payout.fromData(payout({
        'status': 'rejected',
        'approvalStatus': 'declined',
        'approvalNote': 'Amount does not match the invoice',
      }));

      expect(approvalBadge(declined, 'en'),
          'Declined — Amount does not match the invoice');
      expect(approvalBadge(declined, 'ar'),
          'مرفوض — Amount does not match the invoice');
    });

    test('a declined payout with no reason on it is still declined', () {
      final declined = Payout.fromData(
          payout({'status': 'rejected', 'approvalStatus': 'declined'}));

      expect(approvalBadge(declined, 'en'), 'Declined');
    });
  });

  group('PayoutApprovalContext', () {
    test('reads what an approver is shown before deciding', () {
      final context = PayoutApprovalContext.fromData({
        'payout': payout({'approvalStatus': 'pending'}),
        'destinationMasked': 'Bank of Khartoum ••8901',
        'balance': {'availableMinor': '1250000', 'heldMinor': '300500'},
        'requestedByYou': true,
      });

      expect(context.payout.id, 'p1');
      expect(context.payout.totalMinor, BigInt.from(300500));
      expect(context.destinationMasked, 'Bank of Khartoum ••8901');
      expect(context.availableMinor, BigInt.from(1250000));
      expect(context.heldMinor, BigInt.from(300500));
      expect(context.requestedByYou, isTrue);
    });

    test('a missing balance reads as zero, and the destination falls back', () {
      final context = PayoutApprovalContext.fromData({'payout': payout({})});

      expect(context.availableMinor, BigInt.zero);
      expect(context.heldMinor, BigInt.zero);
      expect(context.requestedByYou, isFalse);
      expect(context.destinationMasked, 'Bank of Khartoum ••8901');
    });
  });

  group('PayoutApi approval routes', () {
    test('asks for the pending queue', () async {
      late http.Request sent;
      final api = apiAnswering(
        200,
        envelope([
          {
            'id': 'p1',
            'status': 'requested',
            'approvalStatus': 'pending',
            'amountMinor': '100',
          },
          {
            'id': 'p2',
            'status': 'cancelled',
            'approvalStatus': 'pending',
            'amountMinor': '100',
          },
        ]),
        (r) => sent = r,
      );

      final queue = (await api.awaitingApproval()).valueOrNull!;

      expect(sent.url.path, '/api/v1/payouts');
      expect(sent.url.queryParameters, {'approvalStatus': 'pending'});
      // The one withdrawn while it waited is no longer anybody's to decide.
      expect(queue.map((p) => p.id), ['p1']);
    });

    test('approves with the reason an owner gives for their own request',
        () async {
      late http.Request sent;
      final api = apiAnswering(
        200,
        envelope({'id': 'p1', 'approvalStatus': 'approved'}),
        (r) => sent = r,
      );

      final result =
          await api.approve('p1', overrideReason: '  Supplier waits ');

      expect(result.valueOrNull?.approval, PayoutApproval.approved);
      expect(sent.method, 'POST');
      expect(sent.url.path, '/api/v1/payouts/p1/approve');
      expect(jsonDecode(sent.body), {'overrideReason': 'Supplier waits'});
    });

    test('approves without a reason when somebody else asked', () async {
      late http.Request sent;
      final api = apiAnswering(200, envelope({'id': 'p1'}), (r) => sent = r);

      await api.approve('p1');

      expect(jsonDecode(sent.body), isEmpty);
    });

    test('declines with the reason', () async {
      late http.Request sent;
      final api = apiAnswering(200, envelope({'id': 'p1'}), (r) => sent = r);

      await api.decline('p1', reason: ' Not on the invoice ');

      expect(sent.url.path, '/api/v1/payouts/p1/decline');
      expect(jsonDecode(sent.body), {'reason': 'Not on the invoice'});
    });

    test('a refusal carries the server message, to be shown as it is',
        () async {
      final api = apiAnswering(
        403,
        envelope(null, ok: false, message: 'You asked for this payout.'),
        (_) {},
      );

      final result = await api.approve('p1');

      expect(result.isSuccess, isFalse);
      expect(result.messageIn('en'), 'You asked for this payout.');
    });

    test('reads the approver view of one payout', () async {
      late http.Request sent;
      final api = apiAnswering(
        200,
        envelope({
          'payout': {'id': 'p1', 'amountMinor': '100'},
          'destinationMasked': 'Bank of Khartoum ••8901',
          'balance': {'availableMinor': '900', 'heldMinor': '100'},
          'requestedByYou': false,
        }),
        (r) => sent = r,
      );

      final context = (await api.approvalContext('p1')).valueOrNull!;

      expect(sent.url.path, '/api/v1/payouts/p1/approval');
      expect(context.availableMinor, BigInt.from(900));
      expect(context.requestedByYou, isFalse);
    });
  });
}
