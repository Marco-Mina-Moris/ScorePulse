import '../../../../core/sample/sample_data.dart';
import '../models/fixture_details_model.dart';
import '../models/statistics_model.dart';
import 'fixture_data_source.dart';

/// Serves [SampleData] instead of calling the score API.
class SampleFixtureDataSource implements FixtureDataSource {
  @override
  Future<FixtureDetailsModel> getFixtureDetails(int fixtureId) async =>
      SampleData.instance.details(fixtureId);

  @override
  Future<StatisticsModel> getStatistics(int fixtureId) async =>
      SampleData.instance.statistics(fixtureId);
}
