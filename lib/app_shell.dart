import 'package:flutter/material.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/theme/app_dimens.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/theme/app_theme.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/utils/app_language_service.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/utils/app_localizations.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.child,
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.connectivityIndicator,
  });

  final Widget child;
  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget connectivityIndicator;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppLanguageService.instance.languageNotifier,
      builder: (context, lang, _) {
        return Scaffold(
          backgroundColor: PokedexTheme.of(context).background,
          body: Column(
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Gap.page, Gap.s, Gap.page, 0),
                  child: connectivityIndicator,
                ),
              ),
              Expanded(child: child),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: currentIndex,
            onDestinationSelected: onDestinationSelected,
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.catching_pokemon_outlined),
                selectedIcon: const Icon(Icons.catching_pokemon),
                label: AppTr.navPokedex,
              ),
              NavigationDestination(
                icon: const Icon(Icons.favorite_border_rounded),
                selectedIcon: const Icon(Icons.favorite_rounded),
                label: AppTr.navFavorites,
              ),
              NavigationDestination(
                icon: const Icon(Icons.quiz_outlined),
                selectedIcon: const Icon(Icons.quiz_rounded),
                label: AppTr.navTrivia,
              ),
              NavigationDestination(
                icon: const Icon(Icons.settings_outlined),
                selectedIcon: const Icon(Icons.settings_rounded),
                label: AppTr.navSettings,
              ),
            ],
          ),
        );
      },
    );
  }
}
