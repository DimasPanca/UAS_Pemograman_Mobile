/// Kategori bawaan yang dibuat otomatis untuk pengguna baru.
class DefaultCategory {
  const DefaultCategory(this.name, this.type, this.icon, this.color);

  final String name;
  final String type;
  final String icon;
  final String color;
}

class DefaultCategories {
  DefaultCategories._();

  static const expense = <DefaultCategory>[
    DefaultCategory('Makan & Minum', 'expense', 'restaurant', '#F97316'),
    DefaultCategory('Belanja Harian', 'expense', 'shopping_basket', '#6366F1'),
    DefaultCategory('Transportasi', 'expense', 'directions_car', '#0EA5E9'),
    DefaultCategory('Tagihan & Pulsa', 'expense', 'receipt_long', '#F59E0B'),
    DefaultCategory('Top-up E-Wallet', 'expense', 'account_balance_wallet', '#8B5CF6'),
    DefaultCategory('Transfer Keluar', 'expense', 'swap_horiz', '#64748B'),
    DefaultCategory('Hiburan', 'expense', 'movie', '#EC4899'),
    DefaultCategory('Kesehatan', 'expense', 'local_hospital', '#10B981'),
    DefaultCategory('Pendidikan', 'expense', 'school', '#14B8A6'),
    DefaultCategory('Lainnya', 'expense', 'category', '#A855F7'),
  ];

  static const income = <DefaultCategory>[
    DefaultCategory('Gaji', 'income', 'payments', '#10B981'),
    DefaultCategory('Uang Saku', 'income', 'savings', '#14B8A6'),
    DefaultCategory('Freelance', 'income', 'work', '#0EA5E9'),
    DefaultCategory('Transfer Masuk', 'income', 'call_received', '#84CC16'),
    DefaultCategory('Lainnya', 'income', 'category', '#6366F1'),
  ];

  static const all = [...expense, ...income];
}
