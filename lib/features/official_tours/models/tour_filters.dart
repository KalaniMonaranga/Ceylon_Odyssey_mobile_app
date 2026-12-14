import 'tour_model_helpers.dart';
import 'tour_package.dart';

/// Optional catalogue facets. Budget values are inclusive USD cents.
class TourFilters {
  TourFilters({
    this.minimumDurationDays,
    this.maximumDurationDays,
    this.minimumBudgetCents,
    this.maximumBudgetCents,
    Iterable<String> categoryIds = const [],
    Iterable<String> destinationIds = const [],
  }) : categoryIds = immutableList(categoryIds.toSet()),
       destinationIds = immutableList(destinationIds.toSet()) {
    validate();
  }

  final int? minimumDurationDays;
  final int? maximumDurationDays;
  final int? minimumBudgetCents;
  final int? maximumBudgetCents;
  final List<String> categoryIds;
  final List<String> destinationIds;

  void validate() {
    if (minimumDurationDays != null && minimumDurationDays! < 1) {
      throw const TourValidationException(
        'Minimum duration must be at least one day.',
      );
    }
    if (maximumDurationDays != null && maximumDurationDays! < 1) {
      throw const TourValidationException(
        'Maximum duration must be at least one day.',
      );
    }
    if (minimumDurationDays != null &&
        maximumDurationDays != null &&
        minimumDurationDays! > maximumDurationDays!) {
      throw const TourValidationException(
        'Minimum duration cannot exceed maximum duration.',
      );
    }
    if (minimumBudgetCents != null && minimumBudgetCents! < 0 ||
        maximumBudgetCents != null && maximumBudgetCents! < 0) {
      throw const TourValidationException('Budget filters cannot be negative.');
    }
    if (minimumBudgetCents != null &&
        maximumBudgetCents != null &&
        minimumBudgetCents! > maximumBudgetCents!) {
      throw const TourValidationException(
        'Minimum budget cannot exceed maximum budget.',
      );
    }
    if (categoryIds.any((id) => id.trim().isEmpty) ||
        destinationIds.any((id) => id.trim().isEmpty)) {
      throw const TourValidationException('Filter IDs cannot be empty.');
    }
  }

  bool matches(TourPackage package) {
    if (minimumDurationDays != null &&
        package.durationDays < minimumDurationDays!) {
      return false;
    }
    if (maximumDurationDays != null &&
        package.durationDays > maximumDurationDays!) {
      return false;
    }
    final pricing = package.pricing;
    if (minimumBudgetCents != null || maximumBudgetCents != null) {
      if (pricing == null) return false;
      if (minimumBudgetCents != null &&
          pricing.samplePricePerTravellerCents < minimumBudgetCents!) {
        return false;
      }
      if (maximumBudgetCents != null &&
          pricing.samplePricePerTravellerCents > maximumBudgetCents!) {
        return false;
      }
    }
    if (categoryIds.isNotEmpty &&
        !categoryIds.any(package.categoryIds.contains)) {
      return false;
    }
    if (destinationIds.isNotEmpty &&
        !destinationIds.every(package.destinationIds.contains)) {
      return false;
    }
    return true;
  }
}
