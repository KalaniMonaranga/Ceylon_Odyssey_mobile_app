import 'tour_package.dart';

bool tourMatchesSearch(
  TourPackage package,
  String query, {
  Map<String, String> destinationNames = const {},
}) {
  final normalizedQuery = query.trim().toLowerCase();
  if (normalizedQuery.isEmpty) return true;

  final searchableText = <String>[
    package.title,
    package.summary,
    package.description,
    ...package.destinationIds.expand(
      (id) => [id, if (destinationNames[id] != null) destinationNames[id]!],
    ),
  ].join(' ').toLowerCase();

  return searchableText.contains(normalizedQuery);
}
