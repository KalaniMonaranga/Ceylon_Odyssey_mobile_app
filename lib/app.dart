import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_preference_view_model.dart';

class CeylonOdysseyApp extends ConsumerWidget {
  const CeylonOdysseyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themePreferenceViewModelProvider);
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Ceylon Odyssey',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode.asData?.value ?? ThemeMode.system,
      routerConfig: appRouter,
    );
  }
}
