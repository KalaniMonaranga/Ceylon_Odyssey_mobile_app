import '../models/tour_accommodation.dart';
import '../models/tour_day.dart';
import '../models/tour_model_helpers.dart';
import '../models/tour_package.dart';
import '../models/tour_stop.dart';

/// Synthetic catalogue content for demonstrations and UI development only.
/// It contains no prices, real hotel partnerships, bookings, or availability.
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
      summary:
          'An illustrative cultural journey through sacred heritage sites.',
      description: _disclaimer,
      categories: const ['heritage', 'culture', 'pilgrimage'],
      days: [
        _day('Arrival and Colombo temples', [
          _visit('Gangaramaya Temple', 'colombo'),
          _activity('Beira Lake heritage walk', 'colombo'),
        ]),
        _day('Kandy and the Temple of the Tooth', [
          _visit('Temple of the Sacred Tooth Relic', 'kandy'),
          _activity('Kandy Lake and old town walk', 'kandy'),
        ]),
        _day('Dambulla cave shrines', [
          _visit('Dambulla Cave Temple', 'sigiriya'),
          _activity('Golden Temple museum visit', 'sigiriya'),
        ]),
        _day('Anuradhapura sacred city', [
          _visit('Sri Maha Bodhi precinct', 'anuradhapura'),
          _visit('Ruwanwelisaya stupa', 'anuradhapura'),
        ]),
      ],
    ),
    _package(
      id: 'demo-grand-sri-lanka-discovery',
      title: 'Grand Sri Lanka Discovery',
      summary:
          'An illustrative island circuit from ancient cities to the coast.',
      description: _disclaimer,
      categories: const ['classic', 'culture', 'nature'],
      days: [
        _day('Colombo city introduction', [
          _visit('Galle Face Green', 'colombo'),
          _activity('Pettah market heritage walk', 'colombo'),
        ]),
        _day('Sigiriya and village life', [
          _visit('Sigiriya Rock Fortress', 'sigiriya'),
          _activity('Hiriwadunna village walk', 'sigiriya'),
        ]),
        _day('Kandy cultural centre', [
          _visit('Temple of the Sacred Tooth Relic', 'kandy'),
          _activity('Kandy cultural dance demonstration', 'kandy'),
        ]),
        _day('Hill country in Ella', [
          _visit('Nine Arch Bridge', 'ella'),
          _activity('Little Adam’s Peak trail', 'ella'),
        ]),
        _day('Galle Fort and southern shore', [
          _visit('Galle Fort ramparts', 'galle'),
          _activity('Unawatuna coastal visit', 'galle'),
        ]),
      ],
    ),
    _package(
      id: 'demo-ancient-kingdoms-cultural-triangle',
      title: 'Ancient Kingdoms and Cultural Triangle',
      summary:
          'An illustrative route through Sri Lanka’s celebrated ancient sites.',
      description: _disclaimer,
      categories: const ['heritage', 'culture', 'archaeology'],
      days: [
        _day('Dambulla and Sigiriya', [
          _visit('Dambulla Cave Temple', 'sigiriya'),
          _visit('Sigiriya Rock Fortress', 'sigiriya'),
        ]),
        _day('Polonnaruwa heritage day', [
          _visit('Polonnaruwa Vatadage', 'polonnaruwa'),
          _visit('Gal Vihara stone images', 'polonnaruwa'),
        ]),
        _day('Anuradhapura ancient city', [
          _visit('Jetavanaramaya stupa', 'anuradhapura'),
          _visit('Abhayagiri monastery complex', 'anuradhapura'),
        ]),
        _day('Mihintale and return', [
          _visit('Mihintale monastery complex', 'anuradhapura'),
          _activity('Local craft and produce stop', 'anuradhapura'),
        ]),
      ],
    ),
    _package(
      id: 'demo-hill-country-escape',
      title: 'Hill Country Escape',
      summary: 'An illustrative highland escape through tea country and Ella.',
      description: _disclaimer,
      categories: const ['hill-country', 'nature', 'rail'],
      days: [
        _day('Kandy foothills', [
          _visit('Royal Botanical Gardens, Peradeniya', 'kandy'),
          _activity('Tea museum visit', 'kandy'),
        ]),
        _day('Nuwara Eliya highlands', [
          _visit('Gregory Lake', 'nuwara-eliya'),
          _activity('Tea estate landscape walk', 'nuwara-eliya'),
        ]),
        _day('Ella mountain trails', [
          _visit('Nine Arch Bridge', 'ella'),
          _activity('Ella Rock viewpoint trail', 'ella'),
        ]),
        _day('Waterfalls and departure', [
          _visit('Ravana Falls viewpoint', 'ella'),
          _activity('Ella town free exploration', 'ella'),
        ]),
      ],
    ),
    _package(
      id: 'demo-wildlife-adventure-expedition',
      title: 'Wildlife and Adventure Expedition',
      summary:
          'An illustrative nature route with trails and wildlife landscapes.',
      description: _disclaimer,
      categories: const ['wildlife', 'adventure', 'nature'],
      days: [
        _day('Udawalawe landscape', [
          _visit('Udawalawe National Park visitor area', 'udawalawe'),
          _activity('Elephant Transit Home visit', 'udawalawe'),
        ]),
        _day('Yala region', [
          _visit('Yala National Park visitor area', 'yala'),
          _activity('Kirinda coastal viewpoint', 'yala'),
        ]),
        _day('Sinharaja rainforest edge', [
          _visit('Sinharaja Forest Reserve visitor trail', 'sinharaja'),
          _activity('Guided birdwatching walk', 'sinharaja'),
        ]),
      ],
    ),
    _package(
      id: 'demo-tropical-beaches-sri-lanka',
      title: 'Tropical Beaches of Sri Lanka',
      summary: 'An illustrative southern coast journey and relaxed beach stay.',
      description: _disclaimer,
      categories: const ['beach', 'coast', 'relaxation'],
      days: [
        _day('Galle Fort and coast', [
          _visit('Galle Fort', 'galle'),
          _activity('Unawatuna beach visit', 'galle'),
        ]),
        _day('Mirissa and Weligama', [
          _visit('Mirissa beach', 'mirissa'),
          _activity('Weligama bay coastal walk', 'weligama'),
        ]),
        _day('Matara shoreline', [
          _visit('Polhena beach', 'matara'),
          _visit('Matara Fort', 'matara'),
        ]),
      ],
    ),
    _package(
      id: 'demo-complete-sri-lanka-experience',
      title: 'Complete Sri Lanka Experience',
      summary:
          'An illustrative extended circuit through culture, hills and coast.',
      description: _disclaimer,
      categories: const ['classic', 'culture', 'nature', 'coast'],
      days: [
        _day('Colombo landmarks', [
          _visit('Gangaramaya Temple', 'colombo'),
          _activity('Independence Square visit', 'colombo'),
        ]),
        _day('Sigiriya and Dambulla', [
          _visit('Sigiriya Rock Fortress', 'sigiriya'),
          _visit('Dambulla Cave Temple', 'sigiriya'),
        ]),
        _day('Kandy cultural centre', [
          _visit('Temple of the Sacred Tooth Relic', 'kandy'),
          _activity('Peradeniya garden visit', 'kandy'),
        ]),
        _day('Nuwara Eliya tea country', [
          _visit('Gregory Lake', 'nuwara-eliya'),
          _activity('Tea estate landscape walk', 'nuwara-eliya'),
        ]),
        _day('Ella trails and bridge', [
          _visit('Nine Arch Bridge', 'ella'),
          _activity('Little Adam’s Peak trail', 'ella'),
        ]),
        _day('Yala region', [
          _visit('Yala National Park visitor area', 'yala'),
          _activity('Kirinda coastal viewpoint', 'yala'),
        ]),
        _day('Galle and southern beaches', [
          _visit('Galle Fort', 'galle'),
          _activity('Mirissa beach visit', 'mirissa'),
        ]),
      ],
    ),
  ]);

  static const _disclaimer =
      'Illustrative demonstration content only. It is not a company-confirmed '
      'tour, itinerary, hotel booking, price, departure or availability.';

  static TourPackage _package({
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
      summary: summary,
      description: description,
      days: [
        for (var index = 0; index < days.length; index++)
          TourDay(
            dayNumber: index + 1,
            title: days[index].title,
            description: days[index].description,
            stops: days[index].stops,
            overnightAccommodation: index < days.length - 1
                ? _accommodation(index + 1, id)
                : null,
          ),
      ],
      nights: days.length - 1,
      categoryIds: categories,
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

  static TourDay _day(String title, List<TourStop> stops) => TourDay(
    dayNumber: 1,
    title: title,
    description:
        'Illustrative route outline; final details require confirmation.',
    stops: [
      for (var index = 0; index < stops.length; index++)
        TourStop(
          id: stops[index].id,
          sequence: index + 1,
          type: stops[index].type,
          title: stops[index].title,
          description: stops[index].description,
          destinationId: stops[index].destinationId,
          coordinates: stops[index].coordinates,
          time: stops[index].time,
          imageReference: stops[index].imageReference,
          externalMapUrl: stops[index].externalMapUrl,
        ),
    ],
  );

  static TourStop _visit(String title, String destination) => TourStop(
    id: 'demo-${_slug(title)}',
    sequence: 1,
    type: TourStopType.destinationVisit,
    title: title,
    description:
        'Illustrative attraction visit; timings and access are unconfirmed.',
    destinationId: _knownDestinationIds.contains(destination)
        ? destination
        : null,
    imageReference: 'demo://illustrative/attractions/${_slug(title)}',
    externalMapUrl:
        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(title)}',
  );

  static TourStop _activity(String title, String destination) => TourStop(
    id: 'demo-${_slug(title)}',
    sequence: 2,
    type: TourStopType.activity,
    title: title,
    description: 'Illustrative activity; arrangements are not confirmed.',
    destinationId: _knownDestinationIds.contains(destination)
        ? destination
        : null,
    imageReference: 'demo://illustrative/activities/${_slug(title)}',
    externalMapUrl:
        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(title)}',
  );

  static TourAccommodation _accommodation(int index, String packageId) =>
      TourAccommodation(
        name: 'Illustrative sample stay $index (${_slug(packageId)})',
        address: 'Example address for demonstration only, Sri Lanka',
        imageReference: 'demo://illustrative/hotels/$packageId/$index',
        confirmation: TourAccommodationConfirmation.unconfirmed,
      );

  static String _slug(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '');
}
