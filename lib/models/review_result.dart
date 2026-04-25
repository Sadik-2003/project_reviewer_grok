class CategoryScore {
  final String name;
  final String emoji;
  final double score;
  final String summary;
  final List<String> suggestions;

  CategoryScore({
    required this.name,
    required this.emoji,
    required this.score,
    required this.summary,
    required this.suggestions,
  });

  factory CategoryScore.fromMap(Map<String, dynamic> map) {
    return CategoryScore(
      name: map['name'] ?? '',
      emoji: map['emoji'] ?? '📊',
      score: (map['score'] as num?)?.toDouble() ?? 0.0,
      summary: map['summary'] ?? '',
      suggestions: List<String>.from(map['suggestions'] ?? []),
    );
  }
}

class ReviewResult {
  final double overallScore;
  final String overallVerdict;
  final String projectName;
  final List<CategoryScore> categories;
  final List<String> topStrengths;
  final String focusArea;

  ReviewResult({
    required this.overallScore,
    required this.overallVerdict,
    required this.projectName,
    required this.categories,
    required this.topStrengths,
    required this.focusArea,
  });

  factory ReviewResult.fromMap(Map<String, dynamic> map) {
    return ReviewResult(
      overallScore: (map['overallScore'] as num?)?.toDouble() ?? 0.0,
      overallVerdict: map['overallVerdict'] ?? '',
      projectName: map['projectName'] ?? 'Unknown Project',
      categories: (map['categories'] as List<dynamic>? ?? [])
          .map((c) => CategoryScore.fromMap(c as Map<String, dynamic>))
          .toList(),
      topStrengths: List<String>.from(map['topStrengths'] ?? []),
      focusArea: map['focusArea'] ?? '',
    );
  }
}
