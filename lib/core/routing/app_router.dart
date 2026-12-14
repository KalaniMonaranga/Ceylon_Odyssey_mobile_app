import 'package:go_router/go_router.dart';

import '../../features/destinations/views/destination_details_screen.dart';
import '../../features/destinations/views/explore_screen.dart';
import '../../features/destinations/viewmodels/explore_view_model.dart';
import '../../features/favourites/views/favourites_screen.dart';
import '../../features/home/views/home_screen.dart';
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
        _branch('/trips', 'My Trips'),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/favourites',
              builder: (context, state) => const FavouritesScreen(),
            ),
          ],
        ),
        _branch('/profile', 'Profile'),
      ],
    ),
  ],
);

StatefulShellBranch _branch(String path, String title) => StatefulShellBranch(
  routes: [
    GoRoute(
      path: path,
      builder: (context, state) => SectionPlaceholder(title: title),
    ),
  ],
);
