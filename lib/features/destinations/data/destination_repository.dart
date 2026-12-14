import '../models/destination.dart';

class DestinationRepository {
  const DestinationRepository();

  static const _destinations = <Destination>[
    Destination(
      id: 'ella',
      name: 'Ella',
      location: 'Badulla District, Uva Province',
      description: 'Highland trails and a storied railway bridge.',
      overview: 'Ella is a hill-country town surrounded by tea plantations and cloud-forest hills. Its elevated setting and the Ella Gap open views across the southern plains.',
      imageAsset: 'assets/images/ella.jpg',
      categories: {
        DestinationCategory.mountains,
        DestinationCategory.adventure,
        DestinationCategory.wildlife,
      },
      highlights: [
        DestinationHighlight(
          title: 'Nine Arch Bridge',
          description:
              'A stone railway viaduct set among the green hills near Ella.',
        ),
        DestinationHighlight(
          title: "Little Adam's Peak",
          description:
              'A hill walk with views over the surrounding highland landscape.',
        ),
        DestinationHighlight(
          title: 'Ella Gap',
          description: 'A natural opening in the hills with views towards the southern plains.',
        ),
      ],
      travelTips: [
        'Pack a light layer for cooler evenings and rain protection for the hills.',
        'Check current weather and railway information before setting out.',
      ],
      informationSources: [
        'Sri Lanka Tourism: Ella',
        'Sri Lanka Tourism: Little Adam\'s Peak',
      ],
    ),
    Destination(
      id: 'kandy',
      name: 'Kandy',
      location: 'Kandy District, Central Province',
      description: "Lake views and the island's cultural heart.",
      overview: 'Kandy is a lakeside city framed by green hills. The Temple of the Sacred Tooth Relic anchors its heritage and remains an important place of Buddhist worship.',
      imageAsset: 'assets/images/kandy.jpg',
      categories: {DestinationCategory.heritage, DestinationCategory.mountains},
      highlights: [
        DestinationHighlight(
          title: 'Temple of the Sacred Tooth Relic',
          description: 'A Buddhist temple within Kandy\'s former royal palace complex and part of the Sacred City of Kandy.',
        ),
        DestinationHighlight(
          title: 'Kandy Lake',
          description:
              'A central lake bordered by the city and the surrounding hills.',
        ),
        DestinationHighlight(
          title: 'Royal Botanic Gardens, Peradeniya',
          description: 'A botanic garden in Peradeniya, among the places featured by Sri Lanka Tourism for the Kandy area.',
        ),
      ],
      travelTips: [
        'For temple visits, cover shoulders and knees and remove footwear before entering.',
        'Check current visitor guidance and ceremony times with the temple before your visit.',
      ],
      informationSources: [
        'Sri Lanka Tourism: Sacred City of Kandy',
        'Sri Lanka Tourism: Pilgrimage',
      ],
    ),
    Destination(
      id: 'sigiriya',
      name: 'Sigiriya',
      location: 'Dambulla, Matale District, Central Province',
      description: 'Ancient stories rising above the central plains.',
      overview: 'Sigiriya is an ancient rock fortress rising above the surrounding landscape. The site includes palace ruins, gardens, reservoirs, frescoes, galleries and stairways leading towards the summit.',
      imageAsset: 'assets/images/sigiriya.jpg',
      categories: {DestinationCategory.heritage, DestinationCategory.adventure},
      highlights: [
        DestinationHighlight(
          title: "Lion's Rock",
          description: 'The granite peak and archaeological remains at the heart of the Ancient City of Sigiriya.',
        ),
        DestinationHighlight(
          title: 'Water Gardens',
          description: 'A network of landscaped gardens and water features around the rock.',
        ),
        DestinationHighlight(
          title: 'Frescoes and galleries',
          description: 'Paintings and passages form part of the historic ascent through the site.',
        ),
      ],
      travelTips: [
        'The climb is exposed; bring water, sun protection and comfortable footwear.',
        'Check current access, ticket and photography guidance with the site operator.',
      ],
      informationSources: [
        'UNESCO World Heritage Centre: Ancient City of Sigiriya',
        'Sri Lanka Tourism: Sigiriya',
      ],
    ),
    Destination(
      id: 'galle',
      name: 'Galle',
      location: 'Galle District, Southern Province',
      description: 'Coastal lanes framed by historic fort walls.',
      overview: 'Galle\'s old town and fortifications sit on a rocky promontory on Sri Lanka\'s southwest coast. The historic street plan and architecture reflect European design adapted through South Asian traditions.',
      imageAsset: 'assets/images/galle.jpg',
      categories: {DestinationCategory.heritage, DestinationCategory.beaches},
      highlights: [
        DestinationHighlight(
          title: 'Galle Fort ramparts',
          description: 'Fortifications that follow the rocky shape of the peninsula beside the sea.',
        ),
        DestinationHighlight(
          title: 'Old Town streets',
          description: 'A historic street grid with verandas, courtyards and varied architectural influences.',
        ),
        DestinationHighlight(
          title: 'Galle Lighthouse',
          description: 'A coastal landmark within the historic fort area.',
        ),
      ],
      travelTips: [
        'Explore on foot and allow time for the ramparts and narrow old-town streets.',
        'Treat the fort as a living town and follow local guidance around heritage sites.',
      ],
      bestTimeToVisit:
          'November to March for calmer conditions along the southwest coast.',
      bestTimeSource: 'Sri Lanka Tourism: Sun & Beach',
      informationSources: [
        'UNESCO World Heritage Centre: Old Town of Galle and its Fortifications',
        'Sri Lanka Tourism: Galle Port',
      ],
    ),
    Destination(
      id: 'mirissa',
      name: 'Mirissa',
      location: 'Matara District, Southern Province',
      description: 'Palm-lined shores along the southern coast.',
      overview: 'Mirissa is a small town on Sri Lanka\'s south coast, known for its beach and fishing harbour. It offers a relaxed coastal setting on the Indian Ocean.',
      imageAsset: 'assets/images/mirissa.jpg',
      categories: {DestinationCategory.beaches, DestinationCategory.adventure},
      highlights: [
        DestinationHighlight(
          title: 'Mirissa Beach',
          description: 'A south-coast beach included among Sri Lanka Tourism\'s southern beach destinations.',
        ),
        DestinationHighlight(
          title: 'Fishing harbour',
          description: 'A working harbour that reflects Mirissa\'s role as a fishing town.',
        ),
        DestinationHighlight(
          title: 'South-coast shoreline',
          description:
              'A coastal landscape for unhurried beach walks and ocean views.',
        ),
      ],
      travelTips: [
        'Sea conditions change with the season; check local conditions before swimming or going offshore.',
        'For any boat activity, confirm the operator, safety arrangements and current conditions directly.',
      ],
      bestTimeToVisit: 'November to April for beach conditions described by Sri Lanka Tourism as fine with calmer seas.',
      bestTimeSource: 'Sri Lanka Tourism: Mirissa',
      informationSources: [
        'Sri Lanka Tourism: Mirissa',
        'Sri Lanka Tourism: Sun & Beach',
      ],
    ),
  ];

  List<Destination> get destinations => _destinations;

  Destination? findById(String id) {
    for (final destination in _destinations) {
      if (destination.id == id) return destination;
    }
    return null;
  }
}
