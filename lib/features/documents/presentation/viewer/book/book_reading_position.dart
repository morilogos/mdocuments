final class BookReadingPosition {
  const BookReadingPosition({required this.item, required this.within})
    : assert(within >= 0 && within <= 1);

  factory BookReadingPosition.fromFraction(double fraction, int itemCount) {
    if (itemCount <= 0 || !fraction.isFinite) return start;
    final scaled = fraction.clamp(0.0, 1.0) * itemCount;
    final item = scaled.floor().clamp(0, itemCount - 1);
    return BookReadingPosition(
      item: item,
      within: (scaled - item).clamp(0.0, 1.0),
    );
  }

  static const start = BookReadingPosition(item: 0, within: 0);

  final int item;
  final double within;

  double fractionOf(int itemCount) =>
      itemCount <= 0 ? 0 : ((item + within) / itemCount).clamp(0.0, 1.0);

  @override
  bool operator ==(Object other) =>
      other is BookReadingPosition &&
      other.item == item &&
      other.within == within;

  @override
  int get hashCode => Object.hash(item, within);
}
