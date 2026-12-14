import 'package:material_ui/material_ui.dart';

import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';

class CeylonOdysseyApp extends StatelessWidget {
  const CeylonOdysseyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'Ceylon Odyssey',
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: ThemeMode.system,
    routerConfig: appRouter,
  );
}
