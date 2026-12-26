import '../../../../core/models/league_model.dart';
import '../../../../core/models/soccer_fixture_model.dart';
import '../../../../core/sample/sample_data.dart';
import '../../domain/use_cases/standings_usecase.dart';
import '../models/standings_model.dart';
import 'soccer_data_source.dart';

/// Serves [SampleData] instead of calling the score APIs.
class SampleSoccerDataSource implements SoccerDataSource {
  @override
  Future<List<LeagueModel>> getLeagues() async => SampleData.instance.leagues;

  @override
  Future<List<SoccerFixtureModel>> getCurrentRoundFixtures({
    required int competitionId,
  }) async => SampleData.instance.currentRound(competitionId);

  @override
  Future<List<SoccerFixtureModel>> getFixturesByDate({
    required DateTime date,
  }) async => SampleData.instance.fixturesOn(date);

  @override
  Future<StandingsModel> getStandings({required StandingsParams params}) async =>
      SampleData.instance.standings(params.leagueId);
}
