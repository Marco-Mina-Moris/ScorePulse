import '../../container_injector.dart';
import '../../core/api/dio_helper.dart';
import '../../core/network/network_info.dart';
import '../../core/utils/app_constants.dart';
import 'data/data_sources/fixture_data_source.dart';
import 'data/data_sources/sample_fixture_data_source.dart';
import 'data/repositories/fixture_repository_impl.dart';
import 'domain/use_cases/fixture_details_usecase.dart';
import 'domain/use_cases/statistics_usecase.dart';
import 'presentation/cubit/fixture_cubit.dart';

void initFixture() {
  sl.registerLazySingleton<FixtureDataSource>(
    () =>
        AppConstants.useSampleData
            ? SampleFixtureDataSource()
            : FixtureDataSourceImpl(dioHelper: sl<DioHelper>()),
  );
  sl.registerLazySingleton(
    () => FixtureRepositoryImpl(
      networkInfo: sl<NetworkInfo>(),
      fixtureDataSource: sl<FixtureDataSource>(),
    ),
  );
  sl.registerLazySingleton(
    () => StatisticsUseCase(fixtureRepository: sl<FixtureRepositoryImpl>()),
  );
  sl.registerLazySingleton(
    () => FixtureDetailsUseCase(fixtureRepository: sl<FixtureRepositoryImpl>()),
  );
  sl.registerFactory(
    () => FixtureCubit(
      fixtureDetailsUseCase: sl<FixtureDetailsUseCase>(),
      statisticsUseCase: sl<StatisticsUseCase>(),
    ),
  );
}
