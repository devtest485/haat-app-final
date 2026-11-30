import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';

import '/custom_code/access_ui.dart' show languageNow, readingDirection, tr;
import '/custom_code/api_result.dart';
import '/custom_code/auth_session.dart';
import '/custom_code/authorize_dialog.dart';
import '/custom_code/payout_api.dart' show toMinor;
import '/custom_code/transfer_api.dart';
import '/custom_code/wallet_api.dart';
import '/custom_code/widgets/wallet_balance.dart';
import '/flutter_flow/flutter_flow_util.dart' hide TextDirection;

const _ink = Color(0xFF111111);
const _muted = Color(0xFF6B6B72);
const _page = Color(0xFFF5F5F7);
const _hairline = Color(0xFFE4E4E9);
const _green = Color(0xFF00794A);
const _danger = Color(0xFFD93025);
const _statusRoute = 'PaymentStatus';

TextStyle _type(
  double size, {
  FontWeight weight = FontWeight.w500,
  Color color = _ink,
  double? height,
}) =>
    GoogleFonts.montserrat(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );

/// Opens the send screen for the person [username], read from their QR or link.
void openSendToPerson(BuildContext context, String username) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => SendToPersonScreen(username: username)),
  );
}

/// Sending money to the person whose standing QR was scanned.
///
/// The QR gave a username and nothing else. The name, the business and the end of the
/// number shown here are what HAAT holds for that username, read now; the money goes to
/// the account the server finds again when the send is made, so a QR that was swapped or
/// edited can only ever name somebody HAAT knows, and the person sees who before they
/// approve. The send is approved with the passcode or a fingerprint bound to this very
/// recipient, amount and reference.
class SendToPersonScreen extends StatefulWidget {
  const SendToPersonScreen({super.key, required this.username});

  final String username;

  @override
  State<SendToPersonScreen> createState() => _SendToPersonScreenState();
}

class _SendToPersonScreenState extends State<SendToPersonScreen> {
  final _amount = TextEditingController();
  final _note = TextEditingController();

  TransferRecipient? _recipient;
  Wallet? _wallet;
  String? _lookupError;
  bool _loading = true;
  bool _sending = false;

  /// Made once per send and kept across a refused passcode or a dropped answer, so the
  /// same send is never made twice.
  String? _reference;

  @override
  void initState() {
    super.initState();
    _amount.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  String get _currency => _wallet?.currency ?? 'SDG';

  BigInt? get _minor => toMinor(_amount.text, _currency);

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _lookupError = null;
    });
    final session = AuthSession.instance;
    final results = await Future.wait([
      session.transfers
          .findRecipient(by: TransferBy.username, value: widget.username),
      session.wallet.get(),
    ]);
    if (!mounted) return;

    final found = results[0] as ApiResult<TransferRecipient>;
    final wallet = results[1] as ApiResult<Wallet>;
    setState(() {
      _loading = false;
      _wallet = wallet.valueOrNull;
      if (found is ApiSuccess<TransferRecipient>) {
        _recipient = found.value;
      } else {
        _lookupError = found.errorCode == 'NOT_FOUND' ||
                found.errorCode == 'TRANSFER_RECIPIENT_NOT_FOUND'
            ? tr('This QR isn’t for anyone on HAAT. Ask them to show it again.',
                'هذا الرمز لا يخص أحدًا على هات. اطلب منه عرضه مرة أخرى.')
            : found.messageIn(languageNow);
      }
    });
  }

  String _money(BigInt minor) {
    final (whole, fraction) = splitMinor(minor, _currency);
    return '$_currency $whole$fraction';
  }

  /// Why the amount cannot be sent yet; null when it can, '' while nothing is typed.
  String? get _blocker {
    final minor = _minor;
    if (_amount.text.trim().isEmpty) return '';
    if (minor == null) {
      return tr('Enter an amount above zero.', 'أدخل مبلغًا أكبر من صفر.');
    }
    final wallet = _wallet;
    if (wallet != null && minor > wallet.available) {
      return tr('Not enough in your wallet.', 'الرصيد في محفظتك غير كافٍ.');
    }
    return null;
  }

  Future<void> _send() async {
    final recipient = _recipient;
    final minor = _minor;
    if (recipient == null || minor == null || _sending) return;

    final session = AuthSession.instance;
    final fingerprint = await session.biometrics.availability() == null;
    final note = _note.text.trim();
    String? refusal;

    while (mounted) {
      final reference = _reference ??= const Uuid().v4();
      if (!mounted) return;
      final credential = await showAuthorizeDialog(
        context,
        amount: _money(minor),
        name: recipient.name,
        fingerprint: fingerprint,
        error: refusal,
        // Read when the fingerprint is used, so it signs the reference then in force.
        challenge: () => session.transfers.challenge(
          by: TransferBy.username,
          value: widget.username,
          amountMinor: minor,
          currency: _currency,
          reference: reference,
        ),
      );
      if (!mounted || credential == null) return;

      setState(() => _sending = true);
      final result = await session.transfers.send(
        by: TransferBy.username,
        value: widget.username,
        amountMinor: minor,
        currency: _currency,
        reference: reference,
        passcode: credential.passcode,
        biometricSignature: credential.signature,
        note: note,
      );
      if (!mounted) return;
      setState(() => _sending = false);

      if (result is ApiSuccess<TransferReceipt>) {
        _reference = null;
        HapticFeedback.mediumImpact();
        WalletBalance.refreshNow();
        _showStatus(_outcomeOf(result.value), leave: true);
        return;
      }

      if (result is ApiFailure<TransferReceipt>) {
        final field = result.data['field'];
        // A refused credential keeps the reference: nothing moved.
        if (field == 'passcode' || field == 'biometric') {
          refusal = result.messageIn(languageNow);
          continue;
        }
        // Refused for any other reason: nothing was sent, so the next try is new.
        _reference = null;
      }
      // A dropped connection keeps the reference, so a retry cannot send twice.
      HapticFeedback.heavyImpact();
      final offline = result is ApiUnreachable<TransferReceipt>;
      final reason = offline
          ? 'You’re offline. Nothing was sent twice — try again once you’re connected.'
          : result.messageIn(languageNow);
      _showStatus(_failed(minor, reference, reason));
      return;
    }
  }

  void _showStatus(Map<String, dynamic> outcome, {bool leave = false}) {
    final root = appNavigatorKey.currentState;
    if (root == null) return;
    final target = root.context;
    if (leave) Navigator.of(context).pop();

    target.pushNamed(
      _statusRoute,
      queryParameters: {
        'paymentStatus':
            serializeParam(outcome['paymentStatus'], ParamType.String),
        'outcome': serializeParam(outcome, ParamType.JSON),
      }.withoutNulls,
    );
  }

  static String _short(String id) => id.split('-').first.toUpperCase();

  static String _when(DateTime at) => DateFormat('d MMM y · HH:mm').format(at);

  String _plain(BigInt minor, String currency) {
    final (whole, fraction) = splitMinor(minor, currency);
    return '$whole$fraction';
  }

  Map<String, dynamic> _outcome(
    String paymentStatus,
    List<(String, String)> lines, {
    required String share,
    String? title,
    String? amount,
    String? currency,
    String? subtitle,
    String? status,
    String? transactionId,
  }) =>
      {
        'paymentStatus': paymentStatus,
        if (title != null) 'title': title,
        if (amount != null) 'amount': amount,
        if (currency != null) 'currency': currency,
        if (subtitle != null) 'subtitle': subtitle,
        if (status != null) 'status': status,
        if (transactionId != null) 'transactionId': transactionId,
        if (paymentStatus == 'Pending') ...{
          'approvedTitle': 'Money sent',
          'failedTitle': 'Transfer failed',
        },
        'details': [
          for (final (label, value) in lines) {'label': label, 'value': value},
        ],
        'shareText': [
          share,
          for (final (label, value) in lines) '$label: $value',
        ].join('\n'),
      };

  Map<String, dynamic> _failed(BigInt minor, String reference, String reason) =>
      _outcome(
        'Error',
        [
          ('Amount', _money(minor)),
          ('Reference number', _short(reference)),
          ('Date & Time', _when(DateTime.now())),
          if (reason.trim().isNotEmpty) ('Reason', reason.trim()),
        ],
        title: 'Transfer failed',
        amount: _plain(minor, _currency),
        currency: _currency,
        subtitle: reason,
        status: 'failed',
        share: 'HAAT transfer, not sent',
      );

  Map<String, dynamic> _outcomeOf(TransferReceipt receipt) {
    final code = receipt.currency;
    final when = _when(receipt.occurredAt);
    final amount = _plain(receipt.amountMinor, code);
    final money = '$code $amount';

    if (receipt.isRejected) {
      return _outcome(
        'Error',
        [
          ('Amount', money),
          ('Reference number', _short(receipt.transactionId)),
          ('Date & Time', when),
          if (receipt.reason != null && receipt.reason!.trim().isNotEmpty)
            ('Reason', receipt.reason!.trim()),
        ],
        title: 'Transfer failed',
        amount: amount,
        currency: code,
        subtitle: receipt.reason,
        status: 'rejected',
        share: 'HAAT transfer, not sent',
      );
    }

    final lines = <(String, String)>[
      if (receipt.recipientUsername != null)
        ('Username', '@${receipt.recipientUsername}'),
      if (receipt.recipientMobileMasked != null)
        ('Mobile number', receipt.recipientMobileMasked!),
      if (receipt.feeMinor > BigInt.zero) ...[
        ('Fee', '$code ${_plain(receipt.feeMinor, code)}'),
        ('Total from wallet', '$code ${_plain(receipt.totalMinor, code)}'),
      ],
      if (receipt.note != null && receipt.note!.isNotEmpty)
        ('Note', receipt.note!),
      ('Reference number', _short(receipt.transactionId)),
      ('Date & time', when),
    ];

    if (receipt.isHeld) {
      return _outcome(
        'Pending',
        [('Amount', money), ('From', 'HAAT wallet'), ...lines],
        title: 'Waiting for approval',
        amount: amount,
        currency: code,
        subtitle: '${receipt.recipientName} · HAAT transfer',
        transactionId: receipt.transactionId,
        share: 'HAAT transfer, waiting for approval',
      );
    }

    return _outcome(
      'Success',
      lines,
      title: 'Money sent',
      amount: amount,
      currency: code,
      subtitle: '${receipt.recipientName} · HAAT transfer',
      share: 'HAAT transfer\nSent $money to ${receipt.recipientName}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final recipient = _recipient;
    final blocker = _blocker;
    final ready = recipient != null && blocker == null && !_sending;
    final minor = _minor;

    return Directionality(
      textDirection: readingDirection,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: _page,
          resizeToAvoidBottomInset: true,
          body: SafeArea(
            child: Column(
              children: [
                _Bar(title: tr('Send money', 'إرسال الأموال')),
                Expanded(
                  child: _loading
                      ? const Center(
                          child: SizedBox(
                            width: 26,
                            height: 26,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: _ink,
                            ),
                          ),
                        )
                      : recipient == null
                          ? _LookupProblem(
                              message: _lookupError ?? '',
                              onRetry: _load,
                            )
                          : GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onTap: () => FocusScope.of(context).unfocus(),
                              child: ListView(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 16, 20, 24),
                                children: [
                                  _RecipientCard(recipient: recipient),
                                  const SizedBox(height: 12),
                                  _AmountCard(
                                    controller: _amount,
                                    currency: _currency,
                                    available: _wallet == null
                                        ? null
                                        : _money(_wallet!.available),
                                    problem: (blocker ?? '').isEmpty
                                        ? null
                                        : blocker,
                                  ),
                                  const SizedBox(height: 12),
                                  _NoteField(controller: _note),
                                ],
                              ),
                            ),
                ),
                if (recipient != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: _SendButton(
                      label: minor != null && blocker == null
                          ? '${tr('Send', 'إرسال')} ${_money(minor)}'
                          : tr('Send', 'إرسال'),
                      busy: _sending,
                      onTap: ready ? _send : null,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Row(
          children: [
            Material(
              color: Colors.white,
              shape: const CircleBorder(side: BorderSide(color: _hairline)),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.of(context).maybePop(),
                child: const SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(Icons.arrow_back_rounded, size: 20, color: _ink),
                ),
              ),
            ),
            Expanded(
              child: Text(title,
                  textAlign: TextAlign.center,
                  style: _type(16, weight: FontWeight.w600)),
            ),
            const SizedBox(width: 40),
          ],
        ),
      );
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _hairline),
        ),
        child: child,
      );
}

class _RecipientCard extends StatelessWidget {
  const _RecipientCard({required this.recipient});

  final TransferRecipient recipient;

  @override
  Widget build(BuildContext context) {
    final handle = recipient.username;
    final lines = [
      if (handle != null && handle.isNotEmpty) '@$handle',
      if (recipient.mobileMasked != null) recipient.mobileMasked!,
    ].join('  ·  ');
    final business = recipient.businessName.trim();

    return _Card(
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: _ink, shape: BoxShape.circle),
            child: Text(
              recipient.initials,
              style: _type(17, weight: FontWeight.w700, color: Colors.white),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('Sending to', 'الإرسال إلى'),
                    style: _type(11, weight: FontWeight.w600, color: _muted)),
                const SizedBox(height: 2),
                Text(
                  recipient.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _type(17, weight: FontWeight.w700),
                ),
                if (business.isNotEmpty && business != recipient.name)
                  Text(business,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _type(12, color: _muted)),
                if (lines.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(lines, style: _type(12, color: _muted)),
                  ),
              ],
            ),
          ),
          const Icon(Icons.verified_rounded, color: _green, size: 22),
        ],
      ),
    );
  }
}

class _AmountCard extends StatelessWidget {
  const _AmountCard({
    required this.controller,
    required this.currency,
    required this.available,
    required this.problem,
  });

  final TextEditingController controller;
  final String currency;
  final String? available;
  final String? problem;

  @override
  Widget build(BuildContext context) => _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('Amount', 'المبلغ'),
                style: _type(12, weight: FontWeight.w600, color: _muted)),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    autofocus: true,
                    textDirection: TextDirection.ltr,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    cursorColor: _ink,
                    style: _type(34, weight: FontWeight.w700, height: 1.2),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: '0.00',
                      hintStyle: _type(34,
                          weight: FontWeight.w700,
                          color: const Color(0xFFC9C9D0),
                          height: 1.2),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: _page,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child:
                      Text(currency, style: _type(13, weight: FontWeight.w700)),
                ),
              ],
            ),
            const Divider(height: 24, color: _hairline),
            if (problem != null)
              Row(
                children: [
                  const Icon(Icons.error_outline_rounded,
                      size: 16, color: _danger),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(problem!,
                        style: _type(12, weight: FontWeight.w600, color: _danger)),
                  ),
                ],
              )
            else if (available != null)
              Text(
                '${tr('Available', 'المتاح')} $available',
                style: _type(12, color: _muted),
              ),
          ],
        ),
      );
}

class _NoteField extends StatelessWidget {
  const _NoteField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => _Card(
        child: TextField(
          controller: controller,
          maxLength: 140,
          maxLines: 1,
          textInputAction: TextInputAction.done,
          cursorColor: _ink,
          style: _type(14),
          decoration: InputDecoration(
            isDense: true,
            border: InputBorder.none,
            counterText: '',
            contentPadding: EdgeInsets.zero,
            icon: const Icon(Icons.notes_rounded, size: 20, color: _muted),
            hintText: tr('Add a note (optional)', 'أضف ملاحظة (اختياري)'),
            hintStyle: _type(14, color: _muted),
          ),
        ),
      );
}

class _SendButton extends StatelessWidget {
  const _SendButton({
    required this.label,
    required this.busy,
    required this.onTap,
  });

  final String label;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: onTap == null && !busy ? const Color(0x33111111) : _ink,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            height: 54,
            width: double.infinity,
            child: Center(
              child: busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Text(label,
                      style: _type(15, weight: FontWeight.w600, color: Colors.white)),
            ),
          ),
        ),
      );
}

class _LookupProblem extends StatelessWidget {
  const _LookupProblem({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.person_search_rounded, size: 44, color: _muted),
              const SizedBox(height: 16),
              Text(
                tr('We couldn’t find them', 'تعذّر العثور عليه'),
                textAlign: TextAlign.center,
                style: _type(17, weight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: _type(13, color: _muted, height: 1.5),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: onRetry,
                child: Text(tr('Try again', 'حاول مرة أخرى'),
                    style: _type(14, weight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      );
}
