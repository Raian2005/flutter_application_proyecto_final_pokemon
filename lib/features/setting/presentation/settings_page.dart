import 'package:flutter/material.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/database/databaseHelper.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/network/graphqlClient.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/network/sync_connectivity_service.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/theme/app_dimens.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/theme/app_text.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/theme/app_theme.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/utils/app_language_service.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/utils/app_localizations.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/utils/formatters.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/dataSource/pokemonLocalDataSource.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/dataSource/pokemonRemoteSource.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/repositories/pokemonImpRepository.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  int _localCount = 0;

  @override
  void initState() {
    super.initState();
    _loadLocalInfo();
  }

  Future<void> _loadLocalInfo() async {
    final localDs = PokemonLocalDataSource(DatabaseHelper.instance);
    final count = await localDs.getCachedCount();
    if (mounted) {
      setState(() {
        _localCount = count;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppLanguageService.instance.languageNotifier,
      builder: (context, currentLang, _) {
        final theme = Theme.of(context);
        final lastSync = SyncConnectivityService.instance.statusNotifier.value.lastSyncedAt;

        return Scaffold(
          backgroundColor: const Color(0xFFF7F7F7),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(Gap.page, Gap.l, Gap.page, Gap.xxl),
              children: [
                Text(
                  AppTr.settingsTitle,
                  style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: Gap.xl),

                // SECCIÓN 1: APARIENCIA (Tema Fijo Claro e Idioma)
                _GroupTitle(AppTr.settingsAppearance),
                _SettingsCard(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(Gap.l),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(AppTr.settingsTheme, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: Gap.s),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<ThemeMode>(
                              showSelectedIcon: false,
                              segments: [
                                ButtonSegment(
                                  value: ThemeMode.light,
                                  label: Text(AppTr.settingsThemeLight),
                                  icon: const Icon(Icons.light_mode_outlined),
                                ),
                              ],
                              selected: const {ThemeMode.light},
                              onSelectionChanged: (_) {}, // Fijo
                            ),
                          ),
                          const SizedBox(height: Gap.l),
                          Text(AppTr.settingsLanguage, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: Gap.s),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<String>(
                              showSelectedIcon: false,
                              segments: const [
                                ButtonSegment(value: 'es', label: Text('Español')),
                                ButtonSegment(value: 'en', label: Text('English')),
                              ],
                              selected: {currentLang},
                              onSelectionChanged: (v) {
                                AppLanguageService.instance.setLanguage(v.first);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: Gap.xl),

                // SECCIÓN 2: DATOS SIN CONEXIÓN
                _GroupTitle(AppTr.settingsOfflineData),
                _SettingsCard(
                  children: [
                    _InfoRow(
                      icon: Icons.history_rounded,
                      label: AppTr.settingsLastSync,
                      value: Fmt.syncTime(lastSync),
                    ),
                    const Divider(indent: Gap.l, endIndent: Gap.l, height: 1),
                    _InfoRow(
                      icon: Icons.storage_rounded,
                      label: AppTr.settingsSavedPokemons,
                      value: '$_localCount',
                    ),
                    Padding(
                      padding: const EdgeInsets.all(Gap.l),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFE53935),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                          ),
                          onPressed: () async {
                            final repository = PokemonImpRepository(
                              remote: PokemonRemoteSource(GraphqlClient()),
                              local: PokemonLocalDataSource(DatabaseHelper.instance),
                            );
                            await repository.syncCatalog(
                              onProgress: (currentCount) {
                                if (mounted) {
                                  setState(() {
                                    _localCount = currentCount;
                                  });
                                }
                              },
                            );
                            await _loadLocalInfo();
                          },
                          icon: const Icon(Icons.sync_rounded, color: Colors.white),
                          label: Text(
                            AppTr.settingsSyncNow,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: Gap.xs, bottom: Gap.s),
      child: Text(
        text.toUpperCase(),
        style: AppText.mono(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: PokedexTheme.of(context).inkMuted,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PokedexTheme.of(context).outline),
      ),
      child: Column(children: children),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = PokedexTheme.of(context);
    return ListTile(
      leading: Icon(icon, color: t.inkMuted),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        value,
        style: AppText.mono(fontSize: 13, color: theme.colorScheme.onSurface),
      ),
    );
  }
}
