/// A piece of a document that was used to answer a question.
class RagSource {
  const RagSource({
    required this.documentName,
    required this.chunkIndex,
    required this.score,
  });

  final String documentName;
  final int chunkIndex;

  /// How well the piece matches the question. 1.0 is a perfect match.
  final double score;
}

class RagQueryResult {
  const RagQueryResult({required this.answer, required this.sources});

  final String answer;
  final List<RagSource> sources;
}
