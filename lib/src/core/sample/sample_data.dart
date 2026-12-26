import 'dart:math';

import '../../features/fixture/data/models/event_model.dart';
import '../../features/fixture/data/models/fixture_details_model.dart';
import '../../features/fixture/data/models/lineups_model.dart';
import '../../features/fixture/data/models/player_model.dart';
import '../../features/fixture/data/models/statistics_model.dart';
import '../../features/fixture/domain/entities/event.dart';
import '../../features/fixture/domain/entities/statistics.dart';
import '../../features/soccer/data/models/standings_model.dart';
import '../../features/soccer/domain/entities/standings.dart';
import '../../features/soccer/domain/entities/team_rank.dart';
import '../domain/entities/league.dart';
import '../domain/entities/teams.dart';
import '../models/country_model.dart';
import '../models/league_model.dart';
import '../models/soccer_fixture_model.dart';
import '../models/teams_model.dart';
import '../utils/app_constants.dart';

/// Invented leagues, clubs, players and results for demo builds (`--dart-define=SAMPLE_DATA=true`).
///
/// Every match is generated from its id, so its score, events and statistics agree with each other and
/// with the league table. Dates are relative to the day the app is opened, so there is always something
/// live, finished and upcoming.
class SampleData {
  SampleData._(this._openedAt) {
    _addLeague(_leagues[0], _aurora, days: const [0, 0, 0, 1, 1]);
    _addLeague(_leagues[1], _solana, days: const [0, 0, -1, 1, 1]);
    _addLeague(_leagues[2], _norden, days: const [0, 0, -1, -2, 2]);
    _addCup(_leagues[3]);
  }

  static final SampleData instance = SampleData._(DateTime.now());

  final DateTime _openedAt;
  final List<_Match> _matches = [];
  final Map<int, _Story> _stories = {};

  static const _leagueRound = 12; // of 18
  static const _cupRound = 4; // of 6

  /// Kick-offs of today's matches, in minutes from when the app was opened.
  static const _todayKickOffs = [-78, -23, 90, -50, -215, -260, 150];

  List<LeagueModel> get leagues => _leagues;

  List<SoccerFixtureModel> fixturesOn(DateTime date) => _fixtures(
    _matches.where((match) => _isSameDay(match.day, date)),
  );

  List<SoccerFixtureModel> currentRound(int leagueId) {
    final round = leagueId == _cupId ? _cupRound : _leagueRound;
    return _fixtures(
      _matches.where((match) => match.league.id == leagueId && match.round == round),
    );
  }

  FixtureDetailsModel details(int fixtureId) {
    final match = _match(fixtureId);
    final minute = match.minute;
    return FixtureDetailsModel(
      fixture: _fixture(match, withLineups: minute != null),
      events: minute == null ? [] : _story(match).eventsUntil(minute),
      members:
          minute == null
              ? []
              : [..._squad(match.home), ..._squad(match.away)],
      venue: VenueModel(
        id: match.home.id,
        name: '${match.home.name} Stadium',
        shortName: match.home.name,
      ),
    );
  }

  StatisticsModel statistics(int fixtureId) {
    final match = _match(fixtureId);
    final minute = match.minute;
    if (minute == null) return const StatisticsModel(teams: null, statistics: null);
    return StatisticsModel(
      teams: _fixture(match).teams,
      statistics: _story(match).statisticsAt(minute),
    );
  }

  StandingsModel standings(int leagueId) {
    if (leagueId != _cupId) {
      final clubs = _clubsByLeague[leagueId];
      return StandingsModel(standings: clubs == null ? [] : _table(leagueId, clubs));
    }
    return StandingsModel(
      standings: [
        for (final (index, group) in _cupGroups.indexed)
          ..._table(leagueId, group, groupNum: index + 1),
      ],
      groups: [
        for (final (index, letter) in const ['A', 'B', 'C', 'D'].indexed)
          StandingsGroup(name: 'Group $letter', number: index + 1),
      ],
    );
  }

  // ─── Schedule ───

  void _addLeague(LeagueModel league, List<SampleClub> clubs, {required List<int> days}) {
    for (final (index, pairs) in _doubleRoundRobin(clubs).indexed) {
      for (final (slot, pair) in pairs.indexed) {
        final dayOffset = (index + 1 - _leagueRound) * 7 + days[slot];
        _addMatch(league, index + 1, slot, pair, dayOffset);
      }
    }
  }

  void _addCup(LeagueModel league) {
    for (final (groupIndex, group) in _cupGroups.indexed) {
      for (final (index, pairs) in _doubleRoundRobin(group).indexed) {
        for (final (slot, pair) in pairs.indexed) {
          final dayOffset = (index + 1 - _cupRound) * 7 + (groupIndex < 2 ? 3 : 4);
          _addMatch(league, index + 1, groupIndex * 2 + slot, pair, dayOffset);
        }
      }
    }
  }

  void _addMatch(
    LeagueModel league,
    int round,
    int slot,
    (SampleClub, SampleClub) clubs,
    int dayOffset,
  ) {
    final day = DateTime(_openedAt.year, _openedAt.month, _openedAt.day + dayOffset);
    DateTime kickOff = DateTime(day.year, day.month, day.day, const [15, 17, 20][slot % 3]);
    if (dayOffset == 0) {
      final today = _matches.where((match) => match.day == day).length;
      kickOff = _openedAt.add(Duration(minutes: _todayKickOffs[today]));
      if (kickOff.isAfter(_openedAt)) {
        // Upcoming matches start on a quarter hour.
        kickOff = kickOff.subtract(
          Duration(minutes: kickOff.minute % 15, seconds: kickOff.second),
        );
      }
    }
    _matches.add(
      _Match(
        id: league.id * 10000 + round * 100 + slot,
        league: League.light(id: league.id, name: league.name),
        round: round,
        home: clubs.$1,
        away: clubs.$2,
        day: day,
        kickOff: kickOff,
      ),
    );
  }

  static List<List<(SampleClub, SampleClub)>> _doubleRoundRobin(List<SampleClub> clubs) {
    final others = clubs.sublist(1);
    final firstHalf = [
      for (var round = 0; round < others.length; round++)
        _pairs([clubs.first, ...others.sublist(round), ...others.sublist(0, round)], round),
    ];
    return [
      ...firstHalf,
      for (final pairs in firstHalf) [for (final (home, away) in pairs) (away, home)],
    ];
  }

  static List<(SampleClub, SampleClub)> _pairs(List<SampleClub> order, int round) => [
    for (var i = 0; i < order.length ~/ 2; i++)
      (i == 0 ? round.isOdd : i.isOdd)
          ? (order[order.length - 1 - i], order[i])
          : (order[i], order[order.length - 1 - i]),
  ];

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // ─── Matches ───

  _Match _match(int id) => _matches.firstWhere((match) => match.id == id);

  _Story _story(_Match match) => _stories.putIfAbsent(match.id, () => _Story(match));

  List<SoccerFixtureModel> _fixtures(Iterable<_Match> matches) =>
      (matches.toList()..sort((a, b) => a.kickOff.compareTo(b.kickOff)))
          .map(_fixture)
          .toList();

  SoccerFixtureModel _fixture(_Match match, {bool withLineups = false}) {
    final minute = match.minute;
    final (homeScore, awayScore) =
        minute == null ? (-1, -1) : _story(match).scoreAt(minute);
    return SoccerFixtureModel(
      id: match.id,
      teams: Teams(
        home: _team(match.home, homeScore, withLineups),
        away: _team(match.away, awayScore, withLineups),
      ),
      fixtureLeague: match.league,
      statusText: match.statusText,
      gameTimeAndStatusDisplayType: switch (match.phase) {
        _Phase.scheduled => 0,
        _Phase.ended => 1,
        _ => 2,
      },
      startTime: match.kickOff,
      gameTime: minute,
      gameTimeDisplay: switch (match.phase) {
        _Phase.scheduled || _Phase.ended => '',
        _Phase.halfTime => 'HT',
        _ => "$minute'",
      },
      roundNum: match.round,
    );
  }

  TeamModel _team(SampleClub club, int score, bool withLineup) => TeamModel(
    id: club.id,
    name: club.name,
    logo: AppConstants.clubImage(club.id.toString()),
    color: club.color,
    awayColor: club.awayColor,
    score: score,
    lineup:
        withLineup
            ? LineupModel(
              status: 'Confirmed',
              formation: club.formation,
              members: [
                for (final player in _squad(club))
                  LineupMemberModel(
                    id: player.id,
                    status: player.number <= 11 ? 1 : 2,
                    statusText: player.number <= 11 ? 'Starting' : 'Substitute',
                    yardInfo:
                        player.number <= 11
                            ? YardInfoModel(line: 0, fieldPosition: player.number)
                            : null,
                  ),
              ],
            )
            : null,
  );

  // ─── Table ───

  List<TeamRank> _table(int leagueId, List<SampleClub> clubs, {int? groupNum}) {
    final rows = [
      for (final club in clubs) _row(leagueId, club, groupNum),
    ]..sort((a, b) {
      if (a.points != b.points) return b.points - a.points;
      if (a.goalsDiff != b.goalsDiff) return b.goalsDiff - a.goalsDiff;
      return b.stats.scored - a.stats.scored;
    });
    return [
      for (final (index, row) in rows.indexed)
        TeamRank(
          rank: index + 1,
          team: row.team,
          points: row.points,
          goalsDiff: row.goalsDiff,
          form: row.form,
          stats: row.stats,
          groupNum: row.groupNum,
        ),
    ];
  }

  TeamRank _row(int leagueId, SampleClub club, int? groupNum) {
    final played =
        _matches
            .where(
              (match) =>
                  match.league.id == leagueId &&
                  match.phase == _Phase.ended &&
                  (match.home == club || match.away == club),
            )
            .toList()
          ..sort((a, b) => b.kickOff.compareTo(a.kickOff));
    int scored = 0, received = 0;
    final results = <int>[]; // Latest first: 1 won, 2 drawn, 0 lost
    for (final match in played) {
      final (home, away) = _story(match).scoreAt(90);
      final (own, other) = match.home == club ? (home, away) : (away, home);
      scored += own;
      received += other;
      results.add(own > other ? 1 : (own == other ? 2 : 0));
    }
    final wins = results.where((result) => result == 1).length;
    final draws = results.where((result) => result == 2).length;
    return TeamRank(
      rank: 0,
      team: _team(club, -1, false),
      points: wins * 3 + draws,
      goalsDiff: scored - received,
      form: results.take(5).toList(),
      stats: TeamRankStats(
        played: results.length,
        win: wins,
        draw: draws,
        lose: results.length - wins - draws,
        scored: scored,
        received: received,
      ),
      groupNum: groupNum,
    );
  }

  // ─── Leagues and clubs ───

  static const _cupId = 572;

  static final List<LeagueModel> _leagues = [
    for (final (id, name, country, color) in const [
      (7, 'Aurora Premier', 'Aurora', '#5B2A86'),
      (11, 'Liga Solana', 'Solana', '#B3261E'),
      (17, 'Norden League', 'Norden', '#0B6E4F'),
      (_cupId, 'Continental Cup', 'International', '#1F4FA3'),
    ])
      LeagueModel(
        id: id,
        name: name,
        logo: AppConstants.competitionImage(id),
        country: CountryModel(id: id, name: country),
        color: color,
      ),
  ];

  static const _aurora = [
    SampleClub(101, 'Northgate United', '#C8102E', '#FFFFFF', 9),
    SampleClub(102, 'Harbour City', '#1C6DD0', '#F2C14E', 8),
    SampleClub(103, 'Kestrel Rovers', '#F28C28', '#1A1A2E', 7),
    SampleClub(104, 'Silverlake FC', '#5C7C99', '#E8EEF2', 7),
    SampleClub(105, 'Redmoor Athletic', '#8E1B3A', '#F4D35E', 6),
    SampleClub(106, 'Oakmere Town', '#1E7B4B', '#FFFFFF', 5),
    SampleClub(107, 'Westhollow FC', '#6A4C93', '#FFCA3A', 5),
    SampleClub(108, 'Brightwater', '#00A6A6', '#0B3954', 4),
    SampleClub(109, 'Falcon Park', '#2B2D42', '#EF233C', 3),
    SampleClub(110, 'Eastmarch', '#F2C14E', '#14213D', 2),
  ];

  static const _solana = [
    SampleClub(201, 'Real Miraval', '#FFFFFF', '#6A4C93', 9),
    SampleClub(202, 'Atletico Montaluz', '#D62828', '#1D3557', 8),
    SampleClub(203, 'Costa Brisa', '#0077B6', '#CAF0F8', 7),
    SampleClub(204, 'Racing Olivar', '#588157', '#FFFFFF', 7),
    SampleClub(205, 'Union Arenal', '#E9C46A', '#264653', 6),
    SampleClub(206, 'Puerto Clar', '#E76F51', '#FFFFFF', 5),
    SampleClub(207, 'Deportivo Luma', '#3A0CA3', '#F72585', 5),
    SampleClub(208, 'Sierranova CF', '#2A9D8F', '#F4F1DE', 4),
    SampleClub(209, 'Vallecor', '#9D0208', '#FFBA08', 3),
    SampleClub(210, 'Campo Rosal', '#FF8FA3', '#590D22', 2),
  ];

  static const _norden = [
    SampleClub(301, 'Blauwald 09', '#1D4E89', '#FFFFFF', 9),
    SampleClub(302, 'SV Kronfeld', '#FFD100', '#1A1A1A', 8),
    SampleClub(303, 'Rotenfels SC', '#BA181B', '#F5F3F4', 7),
    SampleClub(304, 'Nordhafen', '#0A9396', '#E9D8A6', 7),
    SampleClub(305, 'Steinbruck', '#6C757D', '#FFD100', 6),
    SampleClub(306, 'Adlerhorst', '#1A1A1A', '#C1121F', 5),
    SampleClub(307, 'Grunbach 04', '#2D6A4F', '#D8F3DC', 5),
    SampleClub(308, 'Wolkenstein', '#ADB5BD', '#003566', 4),
    SampleClub(309, 'TSV Eisenau', '#7F5539', '#EDE0D4', 3),
    SampleClub(310, 'Seeheide', '#48CAE4', '#03045E', 2),
  ];

  static const _clubsByLeague = {7: _aurora, 11: _solana, 17: _norden};

  static final _cupGroups = [
    [_aurora[0], _solana[1], _norden[2], _aurora[4]],
    [_solana[0], _norden[1], _aurora[2], _solana[4]],
    [_norden[0], _aurora[1], _solana[2], _norden[4]],
    [_aurora[3], _solana[3], _norden[3], _solana[5]],
  ];

  static SampleClub club(int id) => [
    ..._aurora,
    ..._solana,
    ..._norden,
  ].firstWhere((club) => club.id == id);

  // ─── Players ───

  static final Map<int, List<PlayerModel>> _squads = {};

  /// Eleven starters (shirts 1–11, goalkeeper first) and five substitutes.
  static List<PlayerModel> _squad(SampleClub club) => _squads.putIfAbsent(club.id, () {
    final random = Random(club.id);
    final firstNames = [..._firstNames]..shuffle(random);
    final lastNames = [..._lastNames]..shuffle(random);
    return [
      for (var i = 0; i < 16; i++)
        PlayerModel(
          id: club.id * 100 + i + 1,
          competitorId: club.id,
          name: '${firstNames[i]} ${lastNames[i]}',
          shortName: lastNames[i],
          nameForURL: '',
          number: i + 1,
        ),
    ];
  });

  static const _firstNames = [
    'Aldo', 'Bram', 'Cato', 'Dario', 'Elio', 'Finn', 'Goran', 'Hugo', 'Ivo', 'Jonas', 'Kofi', 'Leo',
    'Milo', 'Nico', 'Omar', 'Pavel', 'Quin', 'Rafi', 'Sami', 'Theo', 'Ugo', 'Vito', 'Wim', 'Yan',
  ];

  static const _lastNames = [
    'Ardane', 'Belvor', 'Corvane', 'Dalmer', 'Estorn', 'Fenrow', 'Galdin', 'Harlen', 'Isarro', 'Jorvik',
    'Kelmar', 'Lunders', 'Marrow', 'Nervo', 'Orlane', 'Pravik', 'Quorra', 'Rensol', 'Sorvino', 'Tavlin',
    'Umbert', 'Varenne', 'Wexley', 'Yarrow', 'Zelmar', 'Brannow', 'Castrel', 'Dorvan',
  ];
}

class SampleClub {
  final int id;
  final String name;
  final String color;
  final String awayColor;
  final int strength;

  const SampleClub(this.id, this.name, this.color, this.awayColor, this.strength);

  String get formation => const ['4-3-3', '4-4-2', '4-2-3-1'][id % 3];
}

enum _Phase { scheduled, firstHalf, halfTime, secondHalf, ended }

class _Match {
  final int id;
  final League league;
  final int round;
  final SampleClub home;
  final SampleClub away;
  final DateTime day;
  final DateTime kickOff;

  const _Match({
    required this.id,
    required this.league,
    required this.round,
    required this.home,
    required this.away,
    required this.day,
    required this.kickOff,
  });

  int get _elapsed => DateTime.now().difference(kickOff).inMinutes;

  _Phase get phase {
    if (DateTime.now().isBefore(kickOff)) return _Phase.scheduled;
    return switch (_elapsed) {
      <= 45 => _Phase.firstHalf,
      < 60 => _Phase.halfTime,
      < 105 => _Phase.secondHalf,
      _ => _Phase.ended,
    };
  }

  /// Minute on the match clock, or null before kick-off.
  int? get minute => switch (phase) {
    _Phase.scheduled => null,
    _Phase.firstHalf => max(_elapsed, 1),
    _Phase.halfTime => 45,
    _Phase.secondHalf => _elapsed - 14,
    _Phase.ended => 90,
  };

  String get statusText => switch (phase) {
    _Phase.scheduled => 'Scheduled',
    _Phase.firstHalf => '1st Half',
    _Phase.halfTime => 'Half Time',
    _Phase.secondHalf => '2nd Half',
    _Phase.ended => 'Ended',
  };
}

/// Everything that happens over the 90 minutes of a match, worked out from the match id.
class _Story {
  final _Match match;
  final Random _random;
  final List<EventModel> _events = [];

  _Story(this.match) : _random = Random(match.id) {
    _play();
  }

  List<EventModel> eventsUntil(int minute) =>
      _events.where((event) => event.gameTime <= minute).toList();

  (int, int) scoreAt(int minute) => (
    _count(EventId.goal, match.home, minute),
    _count(EventId.goal, match.away, minute),
  );

  int _count(EventId type, SampleClub club, int minute) =>
      eventsUntil(minute)
          .where((event) => event.type.id == type && event.teamId == club.id)
          .length;

  void _play() {
    final edge = (match.home.strength - match.away.strength) * 0.15;
    final plan = <(int, EventId, SampleClub)>[
      for (final (club, goals) in [(match.home, 1.5 + edge), (match.away, 1.1 - edge)]) ...[
        for (var i = _goals(goals); i > 0; i--) (_minute(2, 90), EventId.goal, club),
        for (var i = _random.nextInt(3); i > 0; i--) (_minute(12, 88), EventId.cardYellow, club),
        for (var i = 0; i < 3; i++) (_minute(56, 86), EventId.substitute, club),
        if (_random.nextInt(25) == 0) (_minute(50, 88), EventId.cardRed, club),
      ],
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    final onPitch = {
      for (final club in [match.home, match.away])
        club: SampleData._squad(club).take(11).toList(),
    };
    final bench = {
      for (final club in [match.home, match.away])
        club: SampleData._squad(club).skip(11).toList(),
    };
    final booked = <int>{};

    for (final (minute, type, club) in plan) {
      final players = onPitch[club]!;
      final outfield = players.where((player) => player.number != 1).toList();
      switch (type) {
        case EventId.goal:
          // Forwards wear the higher shirt numbers, so they score most of the goals.
          final scorer = outfield[max(_random.nextInt(outfield.length), _random.nextInt(outfield.length))];
          final helpers = outfield.where((player) => player != scorer).toList();
          final assist = _random.nextInt(4) == 0 ? null : helpers[_random.nextInt(helpers.length)];
          _add(minute, type, 'Goal', club, scorer, assist);
        case EventId.cardYellow:
          final player = outfield[_random.nextInt(outfield.length)];
          if (booked.add(player.id)) _add(minute, type, 'Yellow Card', club, player);
        case EventId.cardRed:
          final player = outfield[_random.nextInt(outfield.length)];
          players.remove(player);
          _add(minute, type, 'Red Card', club, player);
        case EventId.substitute:
          final off = outfield[_random.nextInt(outfield.length)];
          final on = bench[club]!.removeAt(0);
          players[players.indexOf(off)] = on;
          _add(minute, type, 'Substitution', club, off, on);
        case EventId.missedPenalty || EventId.none:
          break;
      }
    }
  }

  void _add(
    int minute,
    EventId type,
    String name,
    SampleClub club,
    PlayerModel player, [
    PlayerModel? other,
  ]) => _events.add(
    EventModel(
      teamId: club.id,
      playerId: player.id,
      order: _events.length,
      gameTime: minute,
      addedTime: 0,
      gameTimeDisplay: "$minute'",
      gameTimeAndStatusDisplayType: 1,
      type: EventTypeModel(id: type, name: name, subTypeId: type == EventId.goal ? 1 : -1),
      extraPlayers: [if (other != null) other.id],
    ),
  );

  int _minute(int from, int to) => from + _random.nextInt(to - from + 1);

  /// Poisson-distributed goal count, capped at five.
  int _goals(double average) {
    final limit = exp(-average.clamp(0.3, 3.0));
    var goals = 0;
    for (var p = _random.nextDouble(); p > limit && goals < 5; p *= _random.nextDouble()) {
      goals++;
    }
    return goals;
  }

  List<Statistic> statisticsAt(int minute) {
    final random = Random(match.id + 1);
    final played = minute / 90;
    int soFar(int min, int spread) => ((min + random.nextInt(spread)) * played).round();

    final edge = match.home.strength - match.away.strength;
    final possession = 50 + edge + random.nextInt(9) - 4;
    final (homeGoals, awayGoals) = scoreAt(minute);
    final onTarget = (homeGoals + soFar(2, 4), awayGoals + soFar(1, 4));

    final rows = <(String, String, bool, Object, Object)>[
      ('Possession', 'Ball Possession', true, '$possession%', '${100 - possession}%'),
      ('Attack', 'Total Shots', true, onTarget.$1 + soFar(5, 6), onTarget.$2 + soFar(4, 6)),
      ('Attack', 'Shots On Target', true, onTarget.$1, onTarget.$2),
      ('Attack', 'Corners', false, soFar(3, 6), soFar(2, 6)),
      ('Attack', 'Offsides', false, soFar(0, 5), soFar(0, 5)),
      (
        'Possession',
        'Passes Completed',
        false,
        (possession * 8 * played).round(),
        ((100 - possession) * 8 * played).round(),
      ),
      ('Defence', 'Saves', false, onTarget.$2 - awayGoals, onTarget.$1 - homeGoals),
      ('Defence', 'Fouls', false, soFar(7, 7), soFar(8, 7)),
      (
        'Defence',
        'Yellow Cards',
        false,
        _count(EventId.cardYellow, match.home, minute),
        _count(EventId.cardYellow, match.away, minute),
      ),
    ];

    const categories = ['Attack', 'Possession', 'Defence'];
    return [
      for (final (index, (category, name, isTop, home, away)) in rows.indexed)
        for (final (club, value) in [(match.home, home), (match.away, away)])
          StatisticModel(
            id: index + 1,
            competitorId: club.id,
            name: name,
            value: '$value',
            valuePercentage: 0,
            order: index,
            categoryId: categories.indexOf(category) + 1,
            categoryName: category,
            isTop: isTop,
          ),
    ];
  }
}
