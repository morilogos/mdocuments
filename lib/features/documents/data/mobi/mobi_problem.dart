enum MobiProblem { damaged, protected, unsupportedKf8 }

final class UnreadableMobiDocument implements Exception {
  const UnreadableMobiDocument(this.problem);

  final MobiProblem problem;

  @override
  String toString() => 'UnreadableMobiDocument(${problem.name})';
}
