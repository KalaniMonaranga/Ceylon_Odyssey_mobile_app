import 'package:go_router/go_router.dart';

import '../../features/destinations/views/destination_details_screen.dart';
import '../../features/authentication/views/auth_screens.dart';
import '../../features/authentication/views/admin_route_gate.dart';
import '../../features/destinations/views/explore_screen.dart';
import '../../features/destinations/viewmodels/explore_view_model.dart';
import '../../features/favourites/views/favourites_screen.dart';
import '../../features/home/views/home_screen.dart';
import '../../features/my_trips/views/journey_destination_selector_screen.dart';
import '../../features/my_trips/views/journey_details_screen.dart';
import '../../features/my_trips/views/journey_editor_screen.dart';
import '../../features/my_trips/views/my_trips_screen.dart';
import '../../features/official_tours/views/tour_catalog_screen.dart';
import '../../features/official_tours/views/tour_package_details_screen.dart';
import '../../features/profile/views/profile_screen.dart';
import '../../features/tailor_made_tours/views/tailor_made_request_screen.dart';
import '../../shared/navigation/app_shell.dart';

import '../../features/enquiries/views/tour_application_screen.dart';
import '../../features/enquiries/views/my_enquiries_screen.dart';
import '../../features/admin/views/admin_tour_editor_screen.dart';

String? _resume(GoRouterState state) {
  final uri = state.extra;
  final validPath =
      uri is Uri &&
      (RegExp(r'^/tours/[A-Za-z0-9_-]+/apply$').hasMatch(uri.path) ||
          uri.path == '/tailor-made-request' ||
          uri.path == '/profile/applications');
  return uri is Uri && !uri.hasScheme && !uri.hasAuthority && validPath
      ? uri.toString()
      : null;
}

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/login',
      builder: (context, state) => LoginScreen(resume: _resume(state)),
    ),
    GoRoute(
      path: '/register',
      builder: (context, state) => RegistrationScreen(resume: _resume(state)),
    ),
    GoRoute(
      path: '/forgot-password',
      builder: (context, state) => ForgotPasswordScreen(resume: _resume(state)),
    ),
    GoRoute(
      path: '/verify-email',
      builder: (context, state) => VerifyEmailScreen(resume: _resume(state)),
    ),
    GoRoute(
      path: '/admin',
      builder: (context, state) => const AdminRouteGate(),
    ),
    GoRoute(
      path: '/admin/packages/new',
      builder: (context, state) =>
          AdminRouteGate(child: const AdminTourEditorScreen()),
    ),
    GoRoute(
      path: '/admin/packages/:packageId/edit',
      builder: (context, state) => AdminRouteGate(
        child: AdminTourEditorScreen(
          packageId: state.pathParameters['packageId']!,
        ),
      ),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          AppShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => const HomeScreen(),
              routes: [
                GoRoute(
                  path: 'tailor-made-request',
                  builder: (context, state) => const TailorMadeRequestScreen(),
                ),
                GoRoute(
                  path: 'explore',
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
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/tours',
              builder: (context, state) => const TourCatalogScreen(),
              routes: [
                GoRoute(
                  path: ':packageId',
                  builder: (context, state) => TourPackageDetailsScreen(
                    packageId: state.pathParameters['packageId']!,
                  ),
                  routes: [
                    GoRoute(
                      path: 'apply',
                      builder: (context, state) => TourApplicationScreen(
                        packageId: state.pathParameters['packageId']!,
                        location: state.uri,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/trips',
              builder: (context, state) => const MyTripsScreen(),
              routes: [
                GoRoute(
                  path: 'new',
                  builder: (context, state) => JourneyEditorScreen(
                    preselectedDestinationId:
                        state.uri.queryParameters['destinationId'],
                  ),
                ),
                GoRoute(
                  path: 'select',
                  builder: (context, state) => JourneyDestinationSelectorScreen(
                    destinationId:
                        state.uri.queryParameters['destinationId'] ?? '',
                  ),
                ),
                GoRoute(
                  path: ':journeyId',
                  builder: (context, state) => JourneyDetailsScreen(
                    journeyId: state.pathParameters['journeyId']!,
                  ),
                  routes: [
                    GoRoute(
                      path: 'edit',
                      builder: (context, state) => JourneyEditorScreen(
                        journeyId: state.pathParameters['journeyId'],
                      ),
                    ),
                  ],
                ),
              ],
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
              routes: [
                GoRoute(
                  path: 'applications',
                  builder: (context, state) => const MyEnquiriesScreen(),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
);
