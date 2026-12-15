import '../models/tour_pricing.dart';
import '../models/tour_accommodation.dart';
import '../models/tour_day.dart';
import '../models/tour_model_helpers.dart';
import '../models/tour_package.dart';
import '../models/tour_stop.dart';

/// Synthetic catalogue content for demonstrations and UI development only.
/// It contains no approved prices, real hotel partnerships, bookings, or availability.
class IllustrativeTourFixtures {
  IllustrativeTourFixtures._();

  static const _knownDestinationIds = {
    'ella',
    'kandy',
    'sigiriya',
    'galle',
    'mirissa',
  };

  static final List<TourPackage> packages = immutableList([
    _package(
      id: 'demo-buddhist-heritage-pilgrimage',
      title: 'Buddhist Heritage Pilgrimage',
      summary: 'A cultural journey through sacred heritage sites.',
      description: _disclaimer,
      categories: const ['heritage', 'culture', 'pilgrimage'],
      usd: 1290,
      days: [
        _lakesideTemples,
        _firstKingdoms,
        _mihintaleAtDusk,
        _forestMonasteries,
        _stoneCities,
        _paintedCaves,
        _sacredKandy,
        _craftOfTheHighlands,
        _kelaniyaPilgrimage,
        _lagoonFarewell,
      ],
    ),
    _package(
      id: 'demo-grand-sri-lanka-discovery',
      title: 'Grand Sri Lanka Discovery',
      summary: 'An island circuit from ancient cities to the coast.',
      description: _disclaimer,
      categories: const ['classic', 'culture', 'nature'],
      usd: 2180,
      days: [
        _capitalWelcome,
        _paintedCaves,
        _theLionRock,
        _stoneCities,
        _sacredKandy,
        _craftOfTheHighlands,
        _teaAndWaterfalls,
        _highlandRailway,
        _ridgesAndRavines,
        _leopardCountry,
        _southernHeadlands,
        _insideTheFort,
        _riverAndReef,
        _lagoonFarewell,
      ],
    ),
    _package(
      id: 'demo-ancient-kingdoms-cultural-triangle',
      title: 'Cultural Triangle Tour',
      summary: 'A route through Sri Lanka’s celebrated ancient sites.',
      description: _disclaimer,
      categories: const ['heritage', 'culture', 'archaeology'],
      usd: 965,
      days: [
        _lagoonArrival,
        _firstKingdoms,
        _paintedCaves,
        _stoneCities,
        _theLionRock,
        _sacredKandy,
        _lagoonFarewell,
      ],
    ),
    _package(
      id: 'demo-hill-country-escape',
      title: 'Hill Country Escape',
      summary: 'A highland escape through tea country and Ella.',
      description: _disclaimer,
      categories: const ['hill-country', 'nature', 'rail'],
      usd: 725,
      days: [
        _gardensAndTea,
        _teaAndWaterfalls,
        _highlandRailway,
        _ridgesAndRavines,
        _returnFromTheHills,
      ],
    ),
    _package(
      id: 'demo-wildlife-adventure-expedition',
      title: 'Wildlife and Adventure Tour',
      summary: 'A nature route with trails and wildlife landscapes.',
      description: _disclaimer,
      categories: const ['wildlife', 'adventure', 'nature'],
      usd: 1480,
      days: [
        _rainforestTrails,
        _teaAndWaterfalls,
        _highlandRailway,
        _elephantPlains,
        _leopardCountry,
        _wetlandBirds,
        _coralCoast,
        _lagoonFarewell,
      ],
    ),
    _package(
      id: 'demo-tropical-beaches-sri-lanka',
      title: 'Tropical Beach Holiday',
      summary: 'A southern coast journey and relaxed beach stay.',
      description: _disclaimer,
      categories: const ['beach', 'coast', 'relaxation'],
      usd: 895,
      days: [
        _riverAndReef,
        _coralCoast,
        _southernHeadlands,
        _sandAndSurf,
        _insideTheFort,
        _fortAndPettah,
        _lagoonFarewell,
      ],
    ),
    _package(
      id: 'demo-complete-sri-lanka-experience',
      title: 'Complete Sri Lanka Experience',
      summary: 'An extended circuit through culture, hills and coast.',
      description: _disclaimer,
      categories: const ['classic', 'culture', 'nature', 'coast'],
      usd: 3190,
      days: [
        _capitalWelcome,
        _fortAndPettah,
        _firstKingdoms,
        _mihintaleAtDusk,
        _paintedCaves,
        _theLionRock,
        _stoneCities,
        _elephantCorridor,
        _sacredKandy,
        _craftOfTheHighlands,
        _teaAndWaterfalls,
        _cloudForest,
        _highlandRailway,
        _ridgesAndRavines,
        _elephantPlains,
        _leopardCountry,
        _southernHeadlands,
        _sandAndSurf,
        _insideTheFort,
        _lagoonFarewell,
      ],
    ),
  ]);

  static const _disclaimer =
      'Illustrative demonstration only. Suggested hotels imply no reservation or partnership.';

  static TourPackage _package({
    required int usd,
    required String id,
    required String title,
    required String summary,
    required String description,
    required List<String> categories,
    required List<TourDay> days,
  }) {
    final timestamp = DateTime.utc(2026, 1, 1);
    return TourPackage(
      id: id,
      title: title,
      coverImageReference:
          'assets/images/${switch (id) {
            'demo-grand-sri-lanka-discovery' => 'galle',
            'demo-tropical-beaches-sri-lanka' => 'mirissa',
            'demo-hill-country-escape' || 'demo-wildlife-adventure-expedition' => 'ella',
            'demo-complete-sri-lanka-experience' => 'kandy',
            _ => 'sigiriya',
          }}.jpg',
      summary: summary,
      description: description,
      transportation: 'Private car and driver, airport transfers',
      inclusions: 'Private car and driver, airport transfers, twin-share rooms and breakfast.',
      exclusions: 'Flights, visas, insurance, other meals, entrance fees, guides, boats, rail tickets and safari jeeps.',
      days: [
        for (var index = 0; index < days.length; index++)
          TourDay(
            dayNumber: index + 1,
            title: days[index].title,
            description: days[index].description,
            stops: days[index].stops,
            overnightAccommodation: index < days.length - 1
                ? days[index].overnightAccommodation
                : null,
          ),
      ],
      nights: days.length - 1,
      categoryIds: categories,
      pricing: TourPricing(samplePricePerTravellerCents: usd * 100),
      version: 1,
      status: TourPackageStatus.published,
      contentProvenance: TourContentProvenance.illustrativeDemo,
      archiveStatus: TourArchiveStatus.active,
      createdAt: timestamp,
      updatedAt: timestamp,
      publishedAt: timestamp,
      whatsAppEnquiryContext: 'Enquiry about the illustrative demo: $title',
    )..validate();
  }

  static final _lakesideTemples = _day(
    'Colombo',
    'Cinnamon Red',
    'Lakeside temples',
    'Walk the shaded lakefront between two contrasting Buddhist sanctuaries.',
    [
      "Gangaramaya Temple",
      "Seema Malaka meditation hall",
      "Beira Lake promenade",
    ],
  );
  static final _fortAndPettah = _day(
    'Colombo',
    'Cinnamon Red',
    'Fort and Pettah',
    'Trace colonial arcades before tasting fresh fruit in the bazaar.',
    ["Old Dutch Hospital", "Pettah Market", "Galle Face Green"],
  );
  static final _firstKingdoms = _day(
    'Anuradhapura',
    'The Lakeside at Nuwarawewa',
    'First kingdoms',
    'Follow the ancient processional paths from the sacred fig tree to the white dome.',
    ["Jaya Sri Maha Bodhi", "Ruwanwelisaya", "Brazen Palace ruins"],
  );
  static final _mihintaleAtDusk = _day(
    'Anuradhapura',
    'The Lakeside at Nuwarawewa',
    'Mihintale at dusk',
    'Explore monastic life in the morning and climb the pilgrimage steps in the cooler afternoon.',
    ["Abhayagiri Monastery", "Samadhi Buddha", "Mihintale"],
  );
  static final _paintedCaves = _day(
    'Sigiriya',
    'Hotel Sigiriya',
    'Painted caves',
    'Drive through Dambulla and study the ceiling murals by the soft light of the shrines.',
    ["Dambulla Cave Temple", "Golden Temple Dambulla", "Kandalama Lake"],
  );
  static final _theLionRock = _day(
    'Sigiriya',
    'Hotel Sigiriya',
    'The lion rock',
    'Climb early through the water gardens and finish with a village cooking lesson.',
    [
      "Sigiriya Rock Fortress",
      "Sigiriya Museum",
      "Hiriwadunna village kitchen",
    ],
  );
  static final _stoneCities = _day(
    'Sigiriya',
    'Hotel Sigiriya',
    'Stone cities',
    'Cycle between the old royal quarters and the reclining Buddha carved into granite.',
    ["Polonnaruwa Royal Palace", "Polonnaruwa Vatadage", "Gal Vihara"],
  );
  static final _sacredKandy = _day(
    'Kandy',
    'The Grand Kandyan Hotel',
    'Sacred Kandy',
    'Join the temple procession route and watch drummers introduce Kandyan dance.',
    [
      "Sri Dalada Maligawa",
      "Kandy View Point",
      "Kandyan dance at Kandy Lake Club",
    ],
  );
  static final _craftOfTheHighlands = _day(
    'Kandy',
    'The Grand Kandyan Hotel',
    'Craft of the highlands',
    'Compare intricate timber carvings with the painted interiors of a hilltop shrine.',
    ["Embekke Devalaya", "Lankatilaka Vihara", "Peradeniya Botanical Gardens"],
  );
  static final _kelaniyaPilgrimage = _day(
    'Colombo',
    'Cinnamon Red',
    'Kelaniya pilgrimage',
    'Return by road for a quiet afternoon among temple murals and devotional lamps.',
    ["Kelaniya Raja Maha Vihara", "Kelani River bank", "Independence Square"],
  );
  static final _lagoonFarewell = _day(
    'Negombo',
    'Jetwing Blue',
    'Lagoon farewell',
    'Stroll the canal and stop for a final coastal lunch before an evening flight.',
    [
      "Hamilton Canal Negombo",
      "Negombo Beach",
      "Bandaranaike International Airport",
    ],
  );
  static final _teaAndWaterfalls = _day(
    'Nuwara Eliya',
    'Grand Hotel',
    'Tea and waterfalls',
    'Follow the winding road past cascades to learn how black tea is rolled and graded.',
    ["Ramboda Falls", "Damro Labookellie Tea Centre", "Gregory Lake"],
  );
  static final _highlandRailway = _day(
    'Ella',
    '98 Acres Resort',
    'Highland railway',
    'Board the mountain train if seats are available and walk to a forest viewpoint above the arches.',
    ["Nanu Oya Station", "Ella Station", "Nine Arch Bridge"],
  );
  static final _ridgesAndRavines = _day(
    'Ella',
    '98 Acres Resort',
    'Ridges and ravines',
    'Start with a sunrise hike and cool down beside the roadside cascades.',
    ["Little Adam’s Peak", "Ravana Falls", "Ella town market"],
  );
  static final _leopardCountry = _day(
    'Tissamaharama',
    'EKHO Safari Tissa',
    'Leopard country',
    'Look for waterbirds by the reservoir before a late afternoon jeep drive through scrub forest.',
    ["Tissa Wewa Tissamaharama", "Yala National Park", "Kirinda Beach"],
  );
  static final _southernHeadlands = _day(
    'Mirissa',
    'Mandara Resort',
    'Southern headlands',
    'Follow the south coast by car and watch fishing boats returning to the bay.',
    ["Dondra Head Lighthouse", "Mirissa Harbour", "Mirissa Beach"],
  );
  static final _insideTheFort = _day(
    'Galle',
    'Jetwing Lighthouse',
    'Inside the fort',
    'Walk the ramparts at low light and browse the narrow lanes behind the lighthouse.',
    [
      "Galle Fort Clock Tower",
      "Dutch Reformed Church Galle",
      "Galle Lighthouse",
    ],
  );
  static final _lagoonArrival = _day(
    'Negombo',
    'Jetwing Blue',
    'Lagoon arrival',
    'Ease into island time on a short boat ride and a sunset walk on the sand.',
    ["Negombo Lagoon", "St Mary’s Church Negombo", "Negombo Beach Park"],
  );
  static final _riverAndReef = _day(
    'Bentota',
    'Taj Bentota',
    'River and reef',
    'Glide through mangrove channels by boat and explore the coastal gardens.',
    ["Madu Ganga Balapitiya", "Brief Garden", "Bentota Beach"],
  );
  static final _sandAndSurf = _day(
    'Mirissa',
    'Mandara Resort',
    'Sand and surf',
    'Try a beginner surf lesson in the bay before a slow afternoon on the headland.',
    ["Weligama Beach", "Taprobane Island viewpoint", "Coconut Tree Hill"],
  );
  static final _coralCoast = _day(
    'Galle',
    'Jetwing Lighthouse',
    'Coral coast',
    'Swim when sea conditions permit and climb through the trees to the white pagoda.',
    ["Unawatuna Beach", "Japanese Peace Pagoda", "Jungle Beach"],
  );
  static final _rainforestTrails = _day(
    'Kitulgala',
    'Kitulgala Rest House',
    'Rainforest trails',
    'Cross the river with a local guide and listen for endemic birds under the canopy.',
    ["Makandawa Forest Reserve", "Kelani River Kitulgala", "Kitulgala village"],
  );
  static final _elephantPlains = _day(
    'Udawalawe',
    'Grand Udawalawe Safari Resort',
    'Elephant plains',
    'Ride by jeep through open grassland and scan the reservoir margins for eagles.',
    ["Udawalawe National Park", "Udawalawe Reservoir", "Elephant Transit Home"],
  );
  static final _cloudForest = _day(
    'Nuwara Eliya',
    'Grand Hotel',
    'Cloud forest',
    'Leave before dawn for the plateau circuit and a picnic beside the falls.',
    [
      "Horton Plains National Park",
      "World’s End Horton Plains",
      "Baker’s Falls",
    ],
  );
  static final _forestMonasteries = _day(
    'Sigiriya',
    'Hotel Sigiriya',
    'Forest monasteries',
    'Wander the shaded ruins at the mountain foot and pause beside a historic irrigation tank.',
    ["Ritigala Monastery", "Habarana Lake", "Aukana Buddha"],
  );
  static final _gardensAndTea = _day(
    'Kandy',
    'The Grand Kandyan Hotel',
    'Gardens and tea',
    'Follow the palm avenue before tracing the history of tea production in the hills.',
    ["Royal Botanical Gardens Peradeniya", "Ceylon Tea Museum", "Kandy Lake"],
  );
  static final _returnFromTheHills = _day(
    'Colombo',
    'Cinnamon Red',
    'Return from the hills',
    'Break the long drive west with lunch overlooking the river before a final seafront walk.',
    [
      "Kitulgala Rest House",
      "Galle Face Green",
      "Bandaranaike International Airport",
    ],
  );
  static final _elephantCorridor = _day(
    'Sigiriya',
    'Hotel Sigiriya',
    'Elephant corridor',
    'Walk through an ancient woodland and take a guided jeep drive near the tank at dusk.',
    ["Habarana forest trail", "Minneriya National Park", "Minneriya tank"],
  );
  static final _wetlandBirds = _day(
    'Galle',
    'Jetwing Lighthouse',
    'Wetland birds',
    'Follow the southern highway after a morning of birdwatching and end on the fort walls.',
    ["Bundala National Park", "Hambantota salt pans", "Galle Fort"],
  );
  static final _capitalWelcome = _day(
    'Colombo',
    'Cinnamon Red',
    'Capital welcome',
    'Meet your driver at arrivals and spend the evening sampling street food by the sea.',
    [
      "Bandaranaike International Airport",
      "Independence Memorial Hall",
      "Galle Face Green",
    ],
  );
  static TourDay _day(
    String town,
    String hotel,
    String title,
    String story,
    List<String> stops,
  ) {
    final id = town.toLowerCase();
    return TourDay(
      dayNumber: 1,
      title: title,
      description: '$town · $story',
      overnightAccommodation: TourAccommodation(
        name: hotel,
        address: '$town, Sri Lanka',
        confirmation: TourAccommodationConfirmation.unconfirmed,
      ),
      stops: [
        for (var i = 0; i < stops.length; i++)
          TourStop(
            id: 'demo-${title.toLowerCase().replaceAll(" ", "-")}-$i',
            sequence: i + 1,
            type: i == 0
                ? TourStopType.destinationVisit
                : TourStopType.activity,
            title: stops[i],
            imageReference: _knownDestinationIds.contains(id)
                ? "assets/images/$id.jpg"
                : null,
            destinationId: _knownDestinationIds.contains(id) ? id : null,
            externalMapUrl:
                'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent("${stops[i]}, Sri Lanka")}',
          ),
      ],
    );
  }
}
