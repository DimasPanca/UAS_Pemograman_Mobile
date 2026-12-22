import 'package:dompet_sync/app/data/parsers/bca_email_parser.dart';
import 'package:flutter_test/flutter_test.dart';

/// Contoh diambil dari email notifikasi myBCA asli (data pribadi disamarkan).
const _virtualAccountHtml = '''
<html><head><style>td{font-family:Arial}</style></head><body>
<p>Hello DIMAS PANCA PAMUNGKAS,</p>
<p>You just made a transaction through myBCA.<br>Here are the details of your transaction :</p>
<table>
<tr><td>Status</td><td>: Successful</td></tr>
<tr><td>Transaction Date</td><td>: 30 Nov 2026 15:59:40</td></tr>
<tr><td>Transfer Type</td><td>: Transfer to BCA Virtual Account</td></tr>
<tr><td>Source of Fund</td><td>: 2453xxxx11</td></tr>
<tr><td>BCA Virtual Account No.</td><td>: 3901080000000000</td></tr>
<tr><td>Name</td><td>: DNID DIMXX PANXX PAMXXXXXX</td></tr>
<tr><td>Company/Product Name</td><td>: PT ESPAY DEBIT INDONESIA KOE / DANA</td></tr>
<tr><td>Pay Amount</td><td>: IDR 65,000.00</td></tr>
<tr><td>Total Payment</td><td>: IDR 65,000.00</td></tr>
<tr><td>Description</td><td>:</td></tr>
<tr><td>Reference No.</td><td>: 9527120261130155940888TVA0000000001</td></tr>
</table>
<p>Note(s):<br>Fees Include VAT (if any)<br>NPWP: 0013084496091000</p>
</body></html>
''';

const _qrisHtml = '''
<div>Hello DIMAS PANCA PAMUNGKAS,<br>You just made a transaction through myBCA.</div>
<table><tbody>
<tr><td>Status</td><td>:&nbsp;Successful</td></tr>
<tr><td>Transaction Date</td><td>: 03 Dec 2026 17:01:33</td></tr>
<tr><td>Transaction Type</td><td>: QRIS Payment</td></tr>
<tr><td>Payment to</td><td>: IDM INDOMARET D</td></tr>
<tr><td>Merchant Location</td><td>: JAKARTA UTARA, 14470, ID</td></tr>
<tr><td>Acquirer</td><td>: BCA</td></tr>
<tr><td>Total Payment</td><td>: IDR 3,900.00</td></tr>
<tr><td>RRN</td><td>: 100000001</td></tr>
<tr><td>Reference No.</td><td>: 300000000003</td></tr>
</tbody></table>
''';

const _transferPlain = '''
Hi DIMAS PANCA PAMUNGKAS,
You just made a transaction through myBCA.
Status
: Successful
Transaction Date            : 08 Dec 2026 10:09:40
Transfer Type               : Transfer to BCA Account
Beneficiary Account         : 1234567890
Beneficiary Name            : BUDI
Transfer Amount             : IDR 20,000.00
Remarks                     : -
Reference No.               : 9527120261208100940663TRF0000000002
''';

void main() {
  const parser = BcaEmailParser();

  test('membaca pembayaran Virtual Account', () {
    final r = parser.parse(_virtualAccountHtml)!;
    expect(r.channel, 'virtual_account');
    expect(r.amount, 65000);
    expect(r.merchant, 'DANA');
    expect(r.title, 'Bayar VA Dana');
    expect(r.referenceNo, '9527120261130155940888TVA0000000001');
    // 15:59:40 WIB = 08:59:40 UTC
    expect(r.occurredAt, DateTime.utc(2026, 11, 30, 8, 59, 40));
    expect(r.note, isNull);
  });

  test('membaca pembayaran QRIS', () {
    final r = parser.parse(_qrisHtml)!;
    expect(r.channel, 'qris');
    expect(r.amount, 3900);
    expect(r.merchant, 'IDM INDOMARET D');
    expect(r.title, 'QRIS IDM Indomaret D');
    expect(r.merchantLocation, 'JAKARTA UTARA, 14470, ID');
    expect(r.referenceNo, '300000000003');
  });

  test('membaca HTML yang selnya ditulis dalam beberapa baris', () {
    final html = _qrisHtml.replaceAllMapped(
      RegExp(r'<td>(:?)(?:&nbsp;| )?([^<]*)</td>'),
      (m) => m.group(1)!.isEmpty
          ? '<td>\r\n      ${m.group(2)}\r\n    </td>'
          : '<td>\r\n :\r\n </td>\r\n<td>\r\n <span>${m.group(2)}</span>\r\n</td>',
    );
    final r = parser.parse(html)!;
    expect(r.channel, 'qris');
    expect(r.amount, 3900);
    expect(r.merchant, 'IDM INDOMARET D');
    expect(r.referenceNo, '300000000003');
  });

  test('membaca teks yang nilainya ada di baris berikutnya', () {
    final r = parser.parse(
      'Status :\nSuccessful\nTransaction Date :\n03 Dec 2026 17:01:33\n'
      'Transaction Type :\nQRIS Payment\nPayment to :\nIDM INDOMARET D\n'
      'Total Payment :\nIDR 3,900.00\nRemarks :\nReference No. :\n300000000003\n',
    )!;
    expect(r.amount, 3900);
    expect(r.note, isNull);
    expect(r.referenceNo, '300000000003');
  });

  test('membaca transfer antar rekening BCA (format teks)', () {
    final r = parser.parse(_transferPlain)!;
    expect(r.channel, 'transfer');
    expect(r.amount, 20000);
    expect(r.title, 'Transfer ke Budi');
    expect(r.note, isNull);
  });

  test('mengabaikan transaksi yang gagal', () {
    final failed = _qrisHtml.replaceFirst('Successful', 'Failed');
    expect(parser.parse(failed), isNull);
  });

  test('mengabaikan email yang bukan notifikasi transaksi', () {
    expect(parser.parse('<p>Promo akhir tahun myBCA!</p>'), isNull);
  });

  group('parseAmount', () {
    test('berbagai format angka', () {
      expect(BcaEmailParser.parseAmount('IDR 65,000.00'), 65000);
      expect(BcaEmailParser.parseAmount('Rp 65.000,50'), 65000.5);
      expect(BcaEmailParser.parseAmount('IDR 1,250,000.00'), 1250000);
      expect(BcaEmailParser.parseAmount('Rp 1.000'), 1000);
      expect(BcaEmailParser.parseAmount('-'), isNull);
    });
  });
}
