import 'package:flutter_test/flutter_test.dart';
import 'package:haat/custom_code/pay_request_api.dart';
import 'package:haat/custom_code/transfer_api.dart';

void main() {
  test('a request carries its own number, and no reference until it is paid', () {
    final open = PaymentRequest.fromData({
      'id': 'r1',
      'code': 'AbC123xyz',
      'invoiceNumber': '1000000042',
      'invoiceReference': 'Table 4',
      'completionReference': null,
      'amountMinor': '2500',
      'status': 'open',
    });

    expect(open.number, '1000000042');
    expect(open.invoiceReference, 'Table 4');
    expect(open.completionReference, isNull);

    final paid = PaymentRequest.fromData({
      'id': 'r1',
      'code': 'AbC123xyz',
      'invoiceNumber': '1000000042',
      'completionReference': 'HT8F2K9Q',
      'amountMinor': '2500',
      'status': 'paid',
    });

    expect(paid.completionReference, 'HT8F2K9Q');
  });

  test('a server that predates the number falls back to the code', () {
    final request = PaymentRequest.fromData({'id': 'r1', 'code': 'AbC123xyz'});
    final preview = PaymentRequestPreview.fromData({'code': 'AbC123xyz'});

    expect(request.number, 'AbC123xyz');
    expect(preview.number, 'AbC123xyz');
  });

  test('a receipt reads the number and the reference it was paid under', () {
    final receipt = TransferReceipt.fromData({
      'transactionId': 't1',
      'status': 'completed',
      'invoiceNumber': '1000000042',
      'completionReference': 'HT8F2K9Q',
    });
    final held = TransferReceipt.fromData({
      'transactionId': 't2',
      'status': 'held',
      'invoiceNumber': '1000000043',
      'completionReference': null,
    });

    expect(receipt.invoiceNumber, '1000000042');
    expect(receipt.completionReference, 'HT8F2K9Q');
    expect(held.completionReference, isNull);
  });
}
