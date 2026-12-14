import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../features/destinations/views/destination_details_screen.dart';
import '../../features/destinations/views/explore_screen.dart';
import '../../features/destinations/viewmodels/explore_view_model.dart';
import '../../features/favourites/views/favourites_screen.dart';
import '../../features/home/views/home_screen.dart';
import '../../features/profile/views/profile_screen.dart';
import '../../shared/widgets/app_state_views.dart';
import '../../shared/navigation/app_shell.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          AppShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/explore',
              builder: (context, state) => ExploreScreen(
                initialQuery: state.uri.queryParameters['q'],
                initialCategory: destinationCategoryFromName(
                  state.uri.queryParameters['category'],
                ),
              ),
              routes: [
                GoRoute(
                  path: 'destinations/:destinationId',
                  builder: (context, state) => DestinationDetailsScreen(
                    destinationId: state.pathParameters['destinationId']!,
                  ),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/trips',
              builder: (context, state) => const MyTripsPlaceholderScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/favourites',
              builder: (context, state) => const FavouritesScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              builder: (context, state) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);

class MyTripsPlaceholderScreen extends StatelessWidget {
  const MyTripsPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('My Trips')),
    body: const AppEmptyState(
      title: 'Journey planning is coming next',
      message: 'Your saved journeys will appear here when the Journey Planner is available.',
      icon: Icons.luggage_outlined,
    ),
  );
}
