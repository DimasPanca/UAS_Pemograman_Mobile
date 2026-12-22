/// Hasil pembacaan satu email notifikasi transaksi bank.
class ParsedBankTransaction {
  const ParsedBankTransaction({
    required this.referenceNo,
    required this.occurredAt,
    required this.amount,
    required this.channel,
    required this.title,
    required this.rawType,
    this.merchant,
    this.merchantLocation,
    this.note,
  });

  final String referenceNo;
  final DateTime occurredAt;
  final double amount;

  /// qris, transfer, virtual_account, atau other
  final String channel;
  final String title;

  /// Teks asli jenis transaksi, misalnya "QRIS Payment".
  final String rawType;
  final String? merchant;
  final String? merchantLocation;
  final String? note;

  @override
  String toString() =>
      'ParsedBankTransaction($referenceNo, $title, $amount, $occurredAt)';
}
