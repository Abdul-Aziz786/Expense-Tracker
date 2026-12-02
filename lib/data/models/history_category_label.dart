/// Pure category display data needed by a history row.
class HistoryCategoryLabel {
  const HistoryCategoryLabel({
    required this.id,
    required this.name,
    required this.iconName,
    this.colorValue,
  });

  final String id;
  final String name;
  final String iconName;
  final int? colorValue;
}
