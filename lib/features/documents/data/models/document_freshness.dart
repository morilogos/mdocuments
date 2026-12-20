final class DocumentFreshness {
  const DocumentFreshness(this.now);

  static const window = Duration(days: 7);

  final DateTime now;

  bool isFresh(DateTime? arrivedAt) =>
      arrivedAt != null && now.difference(arrivedAt) < window;
}
