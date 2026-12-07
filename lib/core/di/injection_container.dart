import 'package:get_it/get_it.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/database/databaseHelper.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/network/graphqlClient.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/network/sync_connectivity_service.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/dataSource/pokemonLocalDataSource.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/dataSource/pokemonRemoteSource.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/data/repositories/pokemonImpRepository.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/pokemon/domain/repositories/pokemonRepository.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/trivia/data/trivia_repository_impl.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/trivia/domain/trivia_repository.dart';

final getIt = GetIt.instance;

Future<void> initInjection() async {
  // 1. Core
  getIt.registerLazySingleton<DatabaseHelper>(() => DatabaseHelper.instance);
  getIt.registerLazySingleton<GraphqlClient>(() => GraphqlClient());

  // 2. DataSources
  getIt.registerLazySingleton<PokemonRemoteSource>(
    () => PokemonRemoteSource(getIt<GraphqlClient>()),
  );
  getIt.registerLazySingleton<PokemonLocalDataSource>(
    () => PokemonLocalDataSource(getIt<DatabaseHelper>()),
  );

  // 3. Repositorios
  getIt.registerLazySingleton<PokemonRepository>(
    () => PokemonImpRepository(
      remote: getIt<PokemonRemoteSource>(),
      local: getIt<PokemonLocalDataSource>(),
    ),
  );

  getIt.registerLazySingleton<TriviaRepository>(
    () => TriviaRepositoryImpl(
      localDataSource: getIt<PokemonLocalDataSource>(),
      dbHelper: getIt<DatabaseHelper>(),
    ),
  );

  // cargar la fecha da la ultima sincronizacion
  try {
    final lastSync = await getIt<PokemonLocalDataSource>().getLastSyncTime();
    SyncConnectivityService.instance.initLastSyncTime(lastSync);
  } catch (_) {}
}
