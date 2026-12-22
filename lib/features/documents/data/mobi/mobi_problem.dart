enum MobiProblem { damaged, protected, unsupportedKf8 }

final class UnreadableMobiDocument implements Exception {
  const UnreadableMobiDocument(this.problem);

  static const damaged = UnreadableMobiDocument(MobiProblem.damaged);

  final MobiProblem problem;

  @override
  String toString() => 'UnreadableMobiDocument(${problem.name})';
}
