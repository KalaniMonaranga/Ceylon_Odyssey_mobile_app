import 'destination.dart';

enum DestinationActionOutcome { completed, unavailable }

abstract interface class DestinationTripActions {
  Future<DestinationActionOutcome> addToMyTrips(Destination destination);
}

class UnavailableDestinationTripActions implements DestinationTripActions {
  const UnavailableDestinationTripActions();

  @override
  Future<DestinationActionOutcome> addToMyTrips(
    Destination destination,
  ) async => DestinationActionOutcome.unavailable;
}
