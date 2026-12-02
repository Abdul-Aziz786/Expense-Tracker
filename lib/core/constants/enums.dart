/// Transaction direction. Stored as lowercase text in the database.
enum TransactionType { income, expense }

enum AccountType { cash, bank, creditCard, wallet, savings }

enum Recurrence { daily, weekly, monthly, yearly }

/// Lifecycle of a local record in the synchronization pipeline.
enum SyncStatus {
  synced,
  pendingCreate,
  pendingUpdate,
  pendingDelete,
  failed;

  bool get isPending => this != SyncStatus.synced;
}

extension TransactionTypeX on TransactionType {
  String get wireValue => name;
  String get label => name[0].toUpperCase() + name.substring(1);

  static TransactionType fromWire(String value) =>
      TransactionType.values.firstWhere(
        (e) => e.name == value,
        orElse: () => TransactionType.expense,
      );
}

extension AccountTypeX on AccountType {
  String get wireValue => name;
  String get label => switch (this) {
    AccountType.cash => 'Cash',
    AccountType.bank => 'Bank Account',
    AccountType.creditCard => 'Credit Card',
    AccountType.wallet => 'Wallet',
    AccountType.savings => 'Savings Account',
  };

  static AccountType fromWire(String value) => AccountType.values.firstWhere(
    (e) => e.name == value,
    orElse: () => AccountType.cash,
  );
}

extension RecurrenceX on Recurrence {
  String get wireValue => name;
  String get label => name[0].toUpperCase() + name.substring(1);

  static Recurrence fromWire(String value) => Recurrence.values.firstWhere(
    (e) => e.name == value,
    orElse: () => Recurrence.monthly,
  );
}

extension SyncStatusX on SyncStatus {
  String get wireValue => name;

  static SyncStatus fromWire(String value) => SyncStatus.values.firstWhere(
    (e) => e.name == value,
    orElse: () => SyncStatus.pendingCreate,
  );
}
