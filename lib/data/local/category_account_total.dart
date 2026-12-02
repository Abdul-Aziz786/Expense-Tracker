class CategoryAccountTotal {
  const CategoryAccountTotal(
    this.categoryId,
    this.accountId,
    this.type,
    this.amountCents,
  );

  final String categoryId;
  final String accountId;
  final String type;
  final int amountCents;
}
