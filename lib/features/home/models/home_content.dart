class RecommendedJourney {
  const RecommendedJourney({
    required this.name,
    required this.destinations,
    required this.durationDays,
  });

  final String name;
  final List<String> destinations;
  final int durationDays;
}
