import '/custom_code/api_client.dart';
import '/custom_code/api_result.dart';
import '/custom_code/wallet_api.dart';

/// Where a payout stands, in the words the merchant reads.
///
/// - `requested` — set aside from the available balance, waiting for HAAT to send it.
/// - `paid` — sent from the trust account; the bank's reference is on record.
/// - `rejected` — refused by HAAT, with a reason; the money went back.
/// - `cancelled` — withdrawn by the merchant before anybody decided; the money went back.
enum PayoutStatus {
  requested('Waiting'),
  paid('Sent'),
  rejected('Rejected'),
  cancelled('Cancelled');

  const PayoutStatus(this.label);

  final String label;

  static PayoutStatus parse(Object? value) => PayoutStatus.values.firstWhere(
        (status) => status.name == value,
        orElse: () => PayoutStatus.requested,
      );
}

/// Whether somebody on the team other than the requester has to say yes first.
///
/// - `notRequired` — the business does not use approval; HAAT sees the payout at once.
/// - `pending` — waiting for a person holding `payout:approve`; HAAT does not see it yet.
/// - `approved` — somebody said yes, and it is now with HAAT.
/// - `declined` — somebody said no, with a reason; the money went back.
enum PayoutApproval {
  notRequired('not_required'),
  pending('pending'),
  approved('approved'),
  declined('declined');

  const PayoutApproval(this.wire);

  /// What the server calls it.
  final String wire;

  /// An answer this app does not know reads as no approval needed: nothing is shown and
  /// nothing is blocked, which is how every payout looked before approval existed.
  static PayoutApproval parse(Object? value) =>
      PayoutApproval.values.firstWhere(
        (approval) => approval.wire == value,
        orElse: () => PayoutApproval.notRequired,
      );
}

/// A business's available money asked to go to its own bank account.
class Payout {
  const Payout({
    required this.id,
    required this.currency,
    required this.amountMinor,
    required this.feeMinor,
    required this.totalMinor,
    required this.bankName,
    required this.accountName,
    required this.accountNumber,
    required this.status,
    required this.requestedAt,
    this.bankReference,
    this.reason,
    this.requestedByUserId,
    this.approval = PayoutApproval.notRequired,
    this.approvalDecidedByUserId,
    this.approvalDecidedAt,
    this.approvalNote,
    this.approvalOverride = false,
    this.destinationMasked = '',
  });

  final String id;
  final String currency;

  /// What reaches the account.
  final BigInt amountMinor;

  /// What the platform charges for sending it, on top of the amount.
  final BigInt feeMinor;

  /// Amount and fee together — what left the available balance.
  final BigInt totalMinor;

  final String bankName;
  final String accountName;
  final String accountNumber;
  final PayoutStatus status;
  final DateTime requestedAt;

  /// The bank's reference for the transfer, once sent.
  final String? bankReference;

  /// Why HAAT refused it, when it did.
  final String? reason;

  /// Who asked for it.
  final String? requestedByUserId;

  /// Where it stands with the business's own approver.
  final PayoutApproval approval;

  /// Who approved or declined it, and when. Null while it waits.
  final String? approvalDecidedByUserId;
  final DateTime? approvalDecidedAt;

  /// The decline reason, or the reason an owner gave for approving their own request.
  final String? approvalNote;

  /// The requester approved their own payout, as the business owner may.
  final bool approvalOverride;

  /// The bank and the end of the account as an approver sees it: "Bank of Khartoum ••8901".
  final String destinationMasked;

  /// Waiting for the team's approval, and still alive: a payout withdrawn while it
  /// waited is not waiting any more.
  bool get awaitsApproval =>
      approval == PayoutApproval.pending && status == PayoutStatus.requested;

  /// Where the money goes, for somebody who may not see the whole account: the server's
  /// own masked line, or the bank and last four when an older server sent none.
  String get destinationLine => destinationMasked.isNotEmpty
      ? destinationMasked
      : '$bankName $maskedAccount'.trim();

  /// The account's last four, so a list shows which account without showing all of it.
  String get maskedAccount => accountNumber.length > 4
      ? '••${accountNumber.substring(accountNumber.length - 4)}'
      : accountNumber;

  static BigInt _minor(Object? value) =>
      BigInt.tryParse('${value ?? '0'}') ?? BigInt.zero;

  factory Payout.fromData(Map<String, dynamic> data) {
    final destination = data['destination'] is Map<String, dynamic>
        ? data['destination'] as Map<String, dynamic>
        : const <String, dynamic>{};

    return Payout(
      id: data['id'] as String? ?? '',
      currency: data['currency'] as String? ?? 'SDG',
      amountMinor: _minor(data['amountMinor']),
      feeMinor: _minor(data['feeMinor']),
      totalMinor: _minor(data['totalMinor']),
      bankName: destination['bankName'] as String? ?? '',
      accountName: destination['accountName'] as String? ?? '',
      accountNumber: destination['accountNumber'] as String? ?? '',
      status: PayoutStatus.parse(data['status']),
      requestedAt:
          DateTime.tryParse(data['requestedAt'] as String? ?? '')?.toLocal() ??
              DateTime.now(),
      bankReference: data['bankReference'] as String?,
      reason: data['reason'] as String?,
      requestedByUserId: data['requestedByUserId'] as String?,
      approval: PayoutApproval.parse(data['approvalStatus']),
      approvalDecidedByUserId: data['approvalDecidedByUserId'] as String?,
      approvalDecidedAt: DateTime.tryParse(
        data['approvalDecidedAt'] as String? ?? '',
      )?.toLocal(),
      approvalNote: data['approvalNote'] as String?,
      approvalOverride: data['approvalOverride'] == true,
      destinationMasked: data['destinationMasked'] as String? ?? '',
    );
  }
}

/// What the list shows beside a payout's status about its approval, or null when there is
/// nothing to say: "Waiting for approval", "Approved", "Declined — <reason>".
///
/// A payout that no longer waits (withdrawn, say) says nothing about approval, and a
/// payout the business never needed approved says nothing either.
String? approvalBadge(Payout payout, String languageCode) {
  final ar = languageCode == 'ar';

  switch (payout.approval) {
    case PayoutApproval.pending:
      if (!payout.awaitsApproval) return null;

      return ar ? 'بانتظار الموافقة' : 'Waiting for approval';
    case PayoutApproval.approved:
      return ar ? 'تمت الموافقة' : 'Approved';
    case PayoutApproval.declined:
      final head = ar ? 'مرفوض' : 'Declined';
      final why = (payout.approvalNote ?? payout.reason ?? '').trim();

      return why.isEmpty ? head : '$head — $why';
    case PayoutApproval.notRequired:
      return null;
  }
}

/// What a payout of a given size would cost, from `POST /payouts/quote`, before the person
/// confirms it. Nothing is set aside by asking.
class PayoutQuote {
  const PayoutQuote({
    required this.currency,
    required this.amountMinor,
    required this.feeMinor,
    required this.totalMinor,
  });

  final String currency;
  final BigInt amountMinor;
  final BigInt feeMinor;

  /// Amount and fee together — what would leave the available balance.
  final BigInt totalMinor;

  factory PayoutQuote.fromData(Map<String, dynamic> data) => PayoutQuote(
        currency: data['currency'] as String? ?? 'SDG',
        amountMinor: Payout._minor(data['amountMinor']),
        feeMinor: Payout._minor(data['feeMinor']),
        totalMinor: Payout._minor(data['totalMinor']),
      );
}

/// Everything an approver is shown before deciding, from `GET /payouts/:id/approval`.
///
/// A branch manager can approve a payout without being allowed to view bank accounts or
/// the ledger, so this is all they see of the destination and the balances.
class PayoutApprovalContext {
  const PayoutApprovalContext({
    required this.payout,
    required this.destinationMasked,
    required this.availableMinor,
    required this.heldMinor,
    required this.requestedByYou,
  });

  final Payout payout;
  final String destinationMasked;

  /// What the business can spend now.
  final BigInt availableMinor;

  /// What is set aside for payouts, this one included.
  final BigInt heldMinor;

  /// The person looking is the one who asked. They cannot approve it unless they own the
  /// business, and then only with a reason — the server decides which.
  final bool requestedByYou;

  factory PayoutApprovalContext.fromData(Map<String, dynamic> data) {
    final balance = data['balance'] is Map<String, dynamic>
        ? data['balance'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final payout = Payout.fromData(
      data['payout'] is Map<String, dynamic>
          ? data['payout'] as Map<String, dynamic>
          : const <String, dynamic>{},
    );
    final masked = data['destinationMasked'] as String? ?? '';

    return PayoutApprovalContext(
      payout: payout,
      destinationMasked: masked.isNotEmpty ? masked : payout.destinationLine,
      availableMinor: Payout._minor(balance['availableMinor']),
      heldMinor: Payout._minor(balance['heldMinor']),
      requestedByYou: data['requestedByYou'] == true,
    );
  }
}

/// What a person typed, as whole minor units — `"125.5"` in SDG is `125 50` — or null.
///
/// Joined as digits, never multiplied, so `0.1` is ten piastres and not a float's guess.
/// Refuses rather than rounds a figure with more places than the currency has, and
/// refuses zero, since nothing is not an amount to send.
BigInt? toMinor(String typed, String currency) {
  final places = placesOf(currency);
  final cleaned = typed.trim().replaceAll(',', '');
  final shape = places == 0
      ? RegExp(r'^(\d+)$')
      : RegExp('^(\\d+)(?:\\.(\\d{1,$places}))?\$');
  final match = shape.firstMatch(cleaned);
  if (match == null) return null;

  final minor =
      BigInt.parse('${match[1]}${(match[2] ?? '').padRight(places, '0')}');

  return minor == BigInt.zero ? null : minor;
}

/// The business's own payouts.
class PayoutApi {
  PayoutApi(this._client);

  final ApiClient _client;

  /// Newest first. Empty is the ordinary answer before the first payout.
  Future<ApiResult<List<Payout>>> list() => _client.get(
        '/payouts',
        parse: (envelope) => envelope.list
            .whereType<Map<String, dynamic>>()
            .map(Payout.fromData)
            .toList(),
      );

  /// The fee [amountMinor] would be charged, for the review screen. Refused the way
  /// asking would be — below the minimum, past the daily cap — with the reason in the
  /// message, so the person reads it before sending.
  Future<ApiResult<PayoutQuote>> quote({
    required String institutionId,
    required String currency,
    required BigInt amountMinor,
  }) =>
      _client.post(
        '/payouts/quote',
        body: {
          'institutionId': institutionId,
          'currency': currency,
          'amountMinor': amountMinor.toString(),
        },
        parse: (envelope) => PayoutQuote.fromData(envelope.object),
      );

  /// Asks for [amountMinor] to be sent to the account given.
  ///
  /// [reference] is the caller's own, made once per payout and kept across retries: the
  /// platform answers a repeated reference with the payout it already made, rather than
  /// setting the money aside twice.
  Future<ApiResult<Payout>> request({
    required String institutionId,
    required String currency,
    required BigInt amountMinor,
    required String bankName,
    required String accountName,
    required String accountNumber,
    String? note,
    required String reference,

    /// The six-digit passcode the Review Details screen asked for; checked by the server
    /// before any money is set aside.
    String? passcode,

    /// Or a fingerprint signature over the [challenge] for this same payout.
    String? biometricSignature,
  }) =>
      _client.post(
        '/payouts',
        idempotencyKey: reference,
        body: {
          'institutionId': institutionId,
          'currency': currency,
          'amountMinor': amountMinor.toString(),
          'destination': {
            'bankName': bankName.trim(),
            'accountName': accountName.trim(),
            'accountNumber': accountNumber.trim(),
          },
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
          'reference': reference,
          if (biometricSignature != null && biometricSignature.isNotEmpty)
            'biometricSignature': biometricSignature
          else if (passcode != null && passcode.isNotEmpty)
            'passcode': passcode,
        },
        parse: (envelope) => Payout.fromData(envelope.object),
      );

  /// A value for this phone's biometric key to sign, approving exactly this payout: the
  /// server binds it to the account, amount, currency and [reference].
  Future<ApiResult<String>> challenge({
    required String accountNumber,
    required BigInt amountMinor,
    required String currency,
    required String reference,
  }) =>
      _client.post(
        '/payouts/challenge',
        body: {
          'accountNumber': accountNumber.trim(),
          'amountMinor': amountMinor.toString(),
          'currency': currency,
          'reference': reference,
        },
        parse: (envelope) => envelope.object['challenge'] as String? ?? '',
      );

  /// The approver's queue: payouts waiting on somebody to say yes or no.
  Future<ApiResult<List<Payout>>> awaitingApproval() => _client.get(
        '/payouts',
        query: {'approvalStatus': PayoutApproval.pending.wire},
        parse: (envelope) => envelope.list
            .whereType<Map<String, dynamic>>()
            .map(Payout.fromData)
            .where((payout) => payout.awaitsApproval)
            .toList(),
      );

  /// What an approver sees before deciding. Needs `payout:approve`.
  Future<ApiResult<PayoutApprovalContext>> approvalContext(String id) =>
      _client.get(
        '/payouts/$id/approval',
        parse: (envelope) => PayoutApprovalContext.fromData(envelope.object),
      );

  /// Says yes, so the payout reaches HAAT. Needs `payout:approve`.
  ///
  /// The person who asked cannot approve it — 403, with the reason in the message —
  /// unless they own the business, and then [overrideReason] (four characters at least)
  /// is required and is kept on the payout and in the audit trail. A payout nobody is
  /// waiting on any more answers 409.
  Future<ApiResult<Payout>> approve(String id, {String? overrideReason}) =>
      _client.post(
        '/payouts/$id/approve',
        body: {
          if (overrideReason != null && overrideReason.trim().isNotEmpty)
            'overrideReason': overrideReason.trim(),
        },
        parse: (envelope) => Payout.fromData(envelope.object),
      );

  /// Says no, with a [reason] the requester will read. The money returns to the
  /// available balance. Needs `payout:approve`.
  Future<ApiResult<Payout>> decline(String id, {required String reason}) =>
      _client.post(
        '/payouts/$id/decline',
        body: {'reason': reason.trim()},
        parse: (envelope) => Payout.fromData(envelope.object),
      );

  /// Withdraws a payout HAAT has not decided yet. The money comes back.
  Future<ApiResult<Payout>> cancel(String id) => _client.post(
        '/payouts/$id/cancel',
        parse: (envelope) => Payout.fromData(envelope.object),
      );
}
