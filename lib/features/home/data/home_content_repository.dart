import '../../destinations/models/destination.dart';
import '../../destinations/data/destination_repository.dart';
import '../models/home_content.dart';

class HomeContentRepository {
  const HomeContentRepository(this._destinationRepository);

  final DestinationRepository _destinationRepository;

  List<Destination> get destinations => _destinationRepository.destinations;

  Destination get featuredDestination =>
      _destinationRepository.findById('sigiriya')!;

  List<DestinationCategory> get categories => DestinationCategory.values;

  List<RecommendedJourney> get recommendedJourneys => const [
    RecommendedJourney(
      name: 'Hill Country & Heritage',
      destinations: ['Kandy', 'Ella', 'Sigiriya'],
      durationDays: 6,
    ),
    RecommendedJourney(
      name: 'Southern Coast Escape',
      destinations: ['Galle', 'Mirissa'],
      durationDays: 5,
    ),
  ];
}
