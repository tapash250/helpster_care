import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/features/hospitals/screens/hospital_detail_screen.dart';
import 'package:helpster_care/features/hospitals/screens/hospital_form_screen.dart';
import 'package:helpster_care/features/hospitals/screens/hospital_list_screen.dart';

/// Route path constants for the hospitals feature.
class HospitalRoutes {
  const HospitalRoutes._();

  /// /hospitals — hospital list.
  static const String list = '/hospitals';

  /// /hospitals/:id — hospital detail.
  static const String detail = '/hospitals/:id';

  /// /hospitals/new — create hospital form.
  static const String create = '/hospitals/new';

  /// /hospitals/:id/edit — edit hospital form.
  static const String edit = '/hospitals/:id/edit';

  /// Build the detail route path for a specific hospital ID.
  static String detailPath(String id) => '/hospitals/$id';

  /// Build the edit route path for a specific hospital ID.
  static String editPath(String id) => '/hospitals/$id/edit';
}

/// Builds hospital feature routes, pushing full-screen detail/create/edit routes
/// over [rootNavigatorKey] to prevent nested double AppBars.
List<RouteBase> buildHospitalGoRoutes({
  GlobalKey<NavigatorState>? rootNavigatorKey,
}) {
  return <RouteBase>[
    GoRoute(
      path: HospitalRoutes.list,
      name: 'hospitals',
      builder: (context, state) => const HospitalListScreen(),
      routes: <RouteBase>[
        GoRoute(
          path: 'new',
          name: 'hospital-create',
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) => const HospitalFormScreen(),
        ),
        GoRoute(
          path: ':id',
          name: 'hospital-detail',
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) {
            final id = state.pathParameters['id']!;
            return HospitalDetailScreen(hospitalId: id);
          },
          routes: <RouteBase>[
            GoRoute(
              path: 'edit',
              name: 'hospital-edit',
              parentNavigatorKey: rootNavigatorKey,
              builder: (context, state) {
                final id = state.pathParameters['id']!;
                return HospitalFormScreen(hospitalId: id);
              },
            ),
          ],
        ),
      ],
    ),
  ];
}

/// Backwards-compatible default getter for hospital routes.
List<RouteBase> get hospitalFeatureRoutes => buildHospitalGoRoutes();
