import 'package:flutter/material.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/utils/app_language_service.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/utils/app_localizations.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/domain/entities/catalog_filters.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/presentation/widgets/type_chip.dart';

Future<CatalogFilters?> showFilterSheet(
  BuildContext context, {
  required CatalogFilters initial,
}) {
  return showModalBottomSheet<CatalogFilters>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => FilterSheet(initial: initial),
  );
}

class FilterSheet extends StatefulWidget {
  const FilterSheet({super.key, required this.initial});

  final CatalogFilters initial;

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late CatalogFilters _draft = widget.initial;

  // Mapa: Español e Inglés
  static const Map<String, String> _typeMapEs = {
    'Normal': 'normal',
    'Fuego': 'fire',
    'Agua': 'water',
    'Eléctrico': 'electric',
    'Planta': 'grass',
    'Hielo': 'ice',
    'Lucha': 'fighting',
    'Veneno': 'poison',
    'Tierra': 'ground',
    'Volador': 'flying',
    'Psíquico': 'psychic',
    'Bicho': 'bug',
    'Roca': 'rock',
    'Fantasma': 'ghost',
    'Dragón': 'dragon',
    'Siniestro': 'dark',
    'Acero': 'steel',
    'Hada': 'fairy',
  };

  static const Map<String, String> _typeMapEn = {
    'Normal': 'normal',
    'Fire': 'fire',
    'Water': 'water',
    'Electric': 'electric',
    'Grass': 'grass',
    'Ice': 'ice',
    'Fighting': 'fighting',
    'Poison': 'poison',
    'Ground': 'ground',
    'Flying': 'flying',
    'Psychic': 'psychic',
    'Bug': 'bug',
    'Rock': 'rock',
    'Ghost': 'ghost',
    'Dragon': 'dragon',
    'Dark': 'dark',
    'Steel': 'steel',
    'Fairy': 'fairy',
  };

  void _toggleType(String englishKey) {
    final next = {..._draft.types};
    next.contains(englishKey) ? next.remove(englishKey) : next.add(englishKey);
    setState(() => _draft = _draft.copyWith(types: next));
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppLanguageService.instance.languageNotifier,
      builder: (context, lang, _) {
        final activeTypeMap = AppLanguageService.instance.isSpanish ? _typeMapEs : _typeMapEn;

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          maxChildSize: 0.95,
          builder: (context, scrollController) => Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      AppTr.filterTitle,
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 20),

                    // Sección 1: Tipo
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppTr.filterType,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          AppTr.filterSelectedCount(_draft.types.length),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final entry in activeTypeMap.entries)
                          TypeChip(
                            type: entry.key,
                            selected: _draft.types.contains(entry.value),
                            onTap: () => _toggleType(entry.value),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Sección 2: Generación
                    Text(
                      AppTr.filterGeneration,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: Text(AppTr.filterGenAll),
                          selected: _draft.generation == null,
                          onSelected: (_) => setState(
                            () => _draft = _draft.copyWith(clearGeneration: true),
                          ),
                        ),
                        for (var g = 1; g <= kGenerationLabels.length; g++)
                          ChoiceChip(
                            label: Text(kGenerationLabels[g - 1]),
                            selected: _draft.generation == g,
                            onSelected: (_) => setState(
                              () => _draft = _draft.copyWith(generation: g),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Sección 3: Ordenar por
                    Text(
                      AppTr.filterSortBy,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<CatalogSort>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(value: CatalogSort.number, label: Text(AppTr.filterSortNumber)),
                        ButtonSegment(value: CatalogSort.name, label: Text(AppTr.filterSortName)),
                        ButtonSegment(value: CatalogSort.totalBase, label: Text(AppTr.filterSortBaseTotal)),
                      ],
                      selected: {_draft.sort},
                      onSelectionChanged: (v) =>
                          setState(() => _draft = _draft.copyWith(sort: v.first)),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        AppTr.filterAscending,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        _draft.ascending ? AppTr.filterAscSubtitle : AppTr.filterDescSubtitle,
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                      ),
                      value: _draft.ascending,
                      activeThumbColor: const Color(0xFFE53935),
                      onChanged: (v) =>
                          setState(() => _draft = _draft.copyWith(ascending: v)),
                    ),
                  ],
                ),
              ),

              // Botones inferiores
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    border: Border(top: BorderSide(color: Colors.grey.shade200)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          onPressed: () => setState(
                            () => _draft = CatalogFilters(query: _draft.query),
                          ),
                          child: Text(
                            AppTr.filterClear,
                            style: const TextStyle(
                              color: Colors.black87,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFE53935),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          onPressed: () => Navigator.of(context).pop(_draft),
                          child: Text(
                            AppTr.filterApply,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
