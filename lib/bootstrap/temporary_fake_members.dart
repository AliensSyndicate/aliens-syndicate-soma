import 'dart:async';
import 'dart:math' as math;

import '../core/utils/geo.dart';
import '../data/models/circle_member.dart';
import '../data/models/member_location.dart';
import '../data/models/member_role.dart';
import '../data/models/app_user.dart';
import '../data/models/circle.dart';
import '../data/repositories/circle_repository.dart';

/// TEMPORARY, for layout checks. Adds fictional members to the real circle
/// list on this phone only, with states that cover the map (sharing, paused,
/// no location, low battery, stale, far away). They are kept in memory: nothing
/// is written to the backend for them, and writes aimed at them are ignored.
///
/// Remove this file and its wrapper in `production_bootstrap.dart` when the
/// layout is validated.
class FakeMembersCircleRepository implements CircleRepository {
  FakeMembersCircleRepository(this._inner);

  final CircleRepository _inner;

  static const String _prefix = 'fake-';
  static const String movingMemberUid = 'fake-duda';
  static const Duration _standardTick = Duration(seconds: 15);
  static const Duration _liveTick = Duration(seconds: 2);
  static const double _dudaSpeedMps = 13.9; // ~50 km/h along real streets
  static bool isFake(String uid) => uid.startsWith(_prefix);

  static const GeoCoordinate _home = GeoCoordinate(-23.5505, -46.6333);

  final DateTime _startedAt = DateTime.now();
  final Map<String, DateTime> _fakeLiveWatch = <String, DateTime>{};
  final Map<String, void Function()> _refreshers = <String, void Function()>{};

  bool _isMovingMemberLive(DateTime now) {
    final DateTime? until = _fakeLiveWatch[movingMemberUid];
    return until != null && until.isAfter(now);
  }

  @override
  Stream<List<Circle>> watchCircles(String uid) => _inner.watchCircles(uid);

  @override
  Stream<List<CircleMember>> watchMembers(String circleId) {
    late StreamController<List<CircleMember>> controller;
    StreamSubscription<List<CircleMember>>? innerSub;
    Timer? tickTimer;
    List<CircleMember>? latestReal;

    void scheduleNextTick() {
      tickTimer?.cancel();
      if (controller.isClosed) return;
      final Duration delay =
          _isMovingMemberLive(DateTime.now()) ? _liveTick : _standardTick;
      tickTimer = Timer(delay, () {
        if (controller.isClosed || latestReal == null) return;
        controller.add(<CircleMember>[
          ...latestReal!,
          ..._fakeMembers(circleId, _anchorOf(latestReal!)),
        ]);
        scheduleNextTick();
      });
    }

    void emitNow() {
      if (controller.isClosed || latestReal == null) return;
      controller.add(<CircleMember>[
        ...latestReal!,
        ..._fakeMembers(circleId, _anchorOf(latestReal!)),
      ]);
      scheduleNextTick();
    }

    controller = StreamController<List<CircleMember>>(
      onListen: () {
        _refreshers[circleId] = emitNow;
        innerSub = _inner.watchMembers(circleId).listen(
          (List<CircleMember> real) {
            latestReal = real;
            emitNow();
          },
          onError: controller.addError,
          onDone: controller.close,
        );
      },
      onCancel: () async {
        _refreshers.remove(circleId);
        tickTimer?.cancel();
        await innerSub?.cancel();
      },
    );
    return controller.stream;
  }

  /// Where the fictional people are centred. It is taken from the first real
  /// location seen and then kept: pausing sharing clears the real location, and
  /// without this the fictional people would jump to the default home.
  GeoCoordinate? _anchor;

  /// Fictional people are placed around the first real member who has a
  /// location (so they show up near the person using the app), else around
  /// the default home until one appears.
  GeoCoordinate _anchorOf(List<CircleMember> real) {
    if (_anchor != null) return _anchor!;
    for (final CircleMember m in real) {
      if (m.location != null) return _anchor = m.location!.coordinate;
    }
    return _home;
  }

  List<CircleMember> _fakeMembers(
    String circleId,
    GeoCoordinate anchor,
  ) {
    final DateTime now = DateTime.now();
    final double elapsedSeconds =
        now.difference(_startedAt).inMilliseconds / 1000.0;
    return <CircleMember>[
      for (final _Person p in _people)
        p.id == 'duda'
            ? _movingDuda(p, circleId, anchor, now, elapsedSeconds)
            : p.toMember(circleId, anchor, now),
    ];
  }

  CircleMember _movingDuda(
    _Person p,
    String circleId,
    GeoCoordinate anchor,
    DateTime now,
    double elapsedSeconds,
  ) {
    final (GeoCoordinate coordinate, double heading) = _sampleStreetRoute(
      elapsedSeconds * _dudaSpeedMps,
    );
    return CircleMember(
      uid: movingMemberUid,
      circleId: circleId,
      firstName: p.first,
      lastName: p.last,
      role: p.role,
      sharingLocation: true,
      liveWatchUntil: _fakeLiveWatch[movingMemberUid],
      location: MemberLocation(
        coordinate: coordinate,
        accuracyMeters: _isMovingMemberLive(now) ? 5 : 15,
        speedMps: _dudaSpeedMps,
        headingDegrees: heading,
        timestamp: now,
        since: _startedAt,
        batteryLevel: p.battery,
        isCharging: p.charging,
      ),
      joinedAt: _startedAt,
    );
  }

  static final List<double> _routeCumulativeMeters = _buildRouteDistances();

  static List<double> _buildRouteDistances() {
    final List<double> acc = <double>[0];
    double total = 0;
    for (int i = 1; i < _dudaStreetRoute.length; i++) {
      total += _dudaStreetRoute[i - 1].distanceTo(_dudaStreetRoute[i]);
      acc.add(total);
    }
    return acc;
  }

  static (GeoCoordinate, double) _sampleStreetRoute(double distanceMeters) {
    final double total = _routeCumulativeMeters.last;
    if (total <= 0) return (_dudaStreetRoute.first, 0);
    final double target = distanceMeters % total;
    int idx = 0;
    for (int i = 1; i < _routeCumulativeMeters.length; i++) {
      if (_routeCumulativeMeters[i] >= target) {
        idx = i - 1;
        break;
      }
    }
    final GeoCoordinate a = _dudaStreetRoute[idx];
    final GeoCoordinate b = _dudaStreetRoute[idx + 1];
    final double segLen = _routeCumulativeMeters[idx + 1] - _routeCumulativeMeters[idx];
    final double t = segLen <= 0 ? 0 : ((target - _routeCumulativeMeters[idx]) / segLen).clamp(0.0, 1.0);
    final GeoCoordinate pos = GeoCoordinate(
      a.latitude + (b.latitude - a.latitude) * t,
      a.longitude + (b.longitude - a.longitude) * t,
    );
    return (pos, _bearingBetween(a, b));
  }

  static double _bearingBetween(GeoCoordinate a, GeoCoordinate b) {
    final double lat1 = a.latitude * math.pi / 180;
    final double lat2 = b.latitude * math.pi / 180;
    final double dLng = (b.longitude - a.longitude) * math.pi / 180;
    final double y = math.sin(dLng) * math.cos(lat2);
    final double x =
        math.cos(lat1) * math.sin(lat2) - math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
    return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
  }

  @override
  Future<void> publishLocation(
    String circleId,
    String uid,
    MemberLocation location,
  ) async {
    if (isFake(uid)) return;
    return _inner.publishLocation(circleId, uid, location);
  }

  @override
  Future<void> setLiveWatch(
    String circleId,
    String uid, {
    DateTime? until,
  }) async {
    if (isFake(uid)) {
      if (until == null) {
        _fakeLiveWatch.remove(uid);
      } else {
        _fakeLiveWatch[uid] = until;
      }
      _refreshers[circleId]?.call();
      return;
    }
    return _inner.setLiveWatch(circleId, uid, until: until);
  }

  @override
  Future<void> setLocationSharing(
    String circleId,
    String uid, {
    required bool enabled,
  }) async {
    if (isFake(uid)) return;
    return _inner.setLocationSharing(circleId, uid, enabled: enabled);
  }

  @override
  Future<void> removeMember(String circleId, String uid) async {
    if (isFake(uid)) return;
    return _inner.removeMember(circleId, uid);
  }

  @override
  Future<void> setAdmin(
    String circleId,
    String uid, {
    required bool isAdmin,
  }) async {
    if (isFake(uid)) return;
    return _inner.setAdmin(circleId, uid, isAdmin: isAdmin);
  }

  @override
  Future<void> leaveCircle(String circleId, String uid) async {
    if (isFake(uid)) return;
    return _inner.leaveCircle(circleId, uid);
  }

  @override
  Future<void> updateMemberProfile(String circleId, AppUser user) async {
    if (isFake(user.uid)) return;
    return _inner.updateMemberProfile(circleId, user);
  }

  @override
  Future<Circle> createCircle({
    required String name,
    required AppUser owner,
    required MemberRole role,
  }) => _inner.createCircle(name: name, owner: owner, role: role);

  @override
  Future<Circle> joinWithCode({
    required String code,
    required AppUser user,
    required MemberRole role,
  }) => _inner.joinWithCode(code: code, user: user, role: role);

  @override
  Future<void> renameCircle(String circleId, String name) =>
      _inner.renameCircle(circleId, name);

  @override
  Future<Circle> regenerateInviteCode(String circleId) =>
      _inner.regenerateInviteCode(circleId);
}

/// One fictional person. [at] is metres from the anchor, [bearing] in degrees.
class _Person {
  const _Person(
    this.id,
    this.first,
    this.last,
    this.role, {
    this.offset,
    this.bearing = 0,
    this.battery,
    this.age = Duration.zero,
    this.speed = 0,
    this.charging = false,
    this.paused = false,
    this.exactAt,
  });

  final String id;
  final String first;
  final String last;
  final MemberRole role;

  /// Distance from the anchor in metres; null means no location.
  final double? offset;
  final double bearing;
  final GeoCoordinate? exactAt;
  final int? battery;
  final Duration age;
  final double speed;
  final bool charging;
  final bool paused;

  CircleMember toMember(String circleId, GeoCoordinate anchor, DateTime now) {
    final GeoCoordinate? at =
        exactAt ?? (offset == null ? null : anchor.offset(offset!, bearing));
    final MemberLocation? location = (at == null || paused)
        ? null
        : MemberLocation(
            coordinate: at,
            accuracyMeters: 12,
            speedMps: speed,
            timestamp: now.subtract(age),
            since: now.subtract(age),
            batteryLevel: battery,
            isCharging: charging,
          );
    return CircleMember(
      uid: 'fake-$id',
      circleId: circleId,
      firstName: first,
      lastName: last,
      role: role,
      sharingLocation: !paused,
      location: location,
      joinedAt: now,
    );
  }
}

final List<_Person> _people = <_Person>[
  _Person(
    'bia',
    'Bia',
    'Lima',
    MemberRole.daughter,
    offset: 400,
    bearing: 0,
    battery: 64,
  ),
  _Person(
    'fernanda',
    'Fernanda',
    'Dias',
    MemberRole.partner,
    offset: 250,
    bearing: 180,
    battery: 100,
    charging: true,
  ),
  _Person(
    'helena',
    'Helena',
    'Costa',
    MemberRole.grandparent,
    offset: 800,
    bearing: 45,
    battery: 58,
  ),
  _Person(
    'igor',
    'Igor',
    'Nunes',
    MemberRole.son,
    exactAt: const GeoCoordinate(-23.55036, -46.63271),
    battery: 73,
  ),
  _Person(
    'eduardo',
    'Eduardo',
    'Reis',
    MemberRole.friend,
    offset: 500,
    bearing: 270,
    battery: 9,
  ),
  _Person(
    'carlos',
    'Carlos',
    'Souza',
    MemberRole.dad,
    offset: 600,
    bearing: 90,
    battery: 40,
    age: const Duration(hours: 2),
  ),
  _Person(
    'duda',
    'Duda',
    'Melo',
    MemberRole.friend,
    offset: 300,
    bearing: 135,
    battery: 55,
    speed: 35,
  ),
  _Person('gabriel', 'Gabriel', 'Pinto', MemberRole.son, paused: true),
  _Person('mariana', 'Mariana', 'Gomes', MemberRole.other),
  _Person(
    'lucas',
    'Lucas',
    'Moreira',
    MemberRole.son,
    offset: 3000,
    bearing: 0,
    battery: 30,
  ),
  _Person(
    'joao',
    'João',
    'Freitas',
    MemberRole.other,
    exactAt: const GeoCoordinate(-22.9068, -43.1729),
    battery: 77,
  ),
  _Person(
    'karen',
    'Karen',
    'Alves',
    MemberRole.other,
    exactAt: const GeoCoordinate(35.6762, 139.6503),
    battery: 45,
  ),
];

/// Real closed street loop in São Caetano do Sul (OSRM road geometry) so the
/// simulated moving member follows actual streets instead of cutting across
/// buildings.
const List<GeoCoordinate> _dudaStreetRoute = <GeoCoordinate>[
  GeoCoordinate(-23.612400, -46.574295),
  GeoCoordinate(-23.612508, -46.574292),
  GeoCoordinate(-23.613206, -46.574273),
  GeoCoordinate(-23.613206, -46.574213),
  GeoCoordinate(-23.613208, -46.573989),
  GeoCoordinate(-23.613204, -46.573464),
  GeoCoordinate(-23.613208, -46.573239),
  GeoCoordinate(-23.613235, -46.573011),
  GeoCoordinate(-23.613266, -46.572846),
  GeoCoordinate(-23.613315, -46.572639),
  GeoCoordinate(-23.613354, -46.572478),
  GeoCoordinate(-23.613374, -46.572395),
  GeoCoordinate(-23.613390, -46.572335),
  GeoCoordinate(-23.613513, -46.571869),
  GeoCoordinate(-23.612685, -46.571621),
  GeoCoordinate(-23.612205, -46.571482),
  GeoCoordinate(-23.611564, -46.571269),
  GeoCoordinate(-23.611136, -46.571127),
  GeoCoordinate(-23.611877, -46.570356),
  GeoCoordinate(-23.612406, -46.569813),
  GeoCoordinate(-23.612425, -46.569698),
  GeoCoordinate(-23.612426, -46.569643),
  GeoCoordinate(-23.612418, -46.569601),
  GeoCoordinate(-23.612396, -46.569566),
  GeoCoordinate(-23.612333, -46.569534),
  GeoCoordinate(-23.612114, -46.569540),
  GeoCoordinate(-23.611701, -46.569551),
  GeoCoordinate(-23.611589, -46.569551),
  GeoCoordinate(-23.611169, -46.569541),
  GeoCoordinate(-23.611013, -46.569578),
  GeoCoordinate(-23.610984, -46.569591),
  GeoCoordinate(-23.610954, -46.569616),
  GeoCoordinate(-23.610913, -46.569673),
  GeoCoordinate(-23.610868, -46.569779),
  GeoCoordinate(-23.610826, -46.569918),
  GeoCoordinate(-23.610746, -46.570154),
  GeoCoordinate(-23.610743, -46.570165),
  GeoCoordinate(-23.610547, -46.570753),
  GeoCoordinate(-23.610430, -46.571097),
  GeoCoordinate(-23.610413, -46.571148),
  GeoCoordinate(-23.610387, -46.571225),
  GeoCoordinate(-23.610365, -46.571293),
  GeoCoordinate(-23.610330, -46.571395),
  GeoCoordinate(-23.610165, -46.571836),
  GeoCoordinate(-23.610075, -46.572083),
  GeoCoordinate(-23.610064, -46.572112),
  GeoCoordinate(-23.610052, -46.572140),
  GeoCoordinate(-23.609993, -46.572200),
  GeoCoordinate(-23.609887, -46.572339),
  GeoCoordinate(-23.609849, -46.572389),
  GeoCoordinate(-23.609836, -46.572410),
  GeoCoordinate(-23.609824, -46.572437),
  GeoCoordinate(-23.609804, -46.572488),
  GeoCoordinate(-23.609790, -46.572571),
  GeoCoordinate(-23.609750, -46.572679),
  GeoCoordinate(-23.609733, -46.572719),
  GeoCoordinate(-23.609714, -46.572754),
  GeoCoordinate(-23.609690, -46.572787),
  GeoCoordinate(-23.609658, -46.572827),
  GeoCoordinate(-23.609604, -46.572891),
  GeoCoordinate(-23.609557, -46.572936),
  GeoCoordinate(-23.609509, -46.572972),
  GeoCoordinate(-23.609459, -46.573000),
  GeoCoordinate(-23.609421, -46.573015),
  GeoCoordinate(-23.609354, -46.573032),
  GeoCoordinate(-23.609264, -46.573050),
  GeoCoordinate(-23.608717, -46.573141),
  GeoCoordinate(-23.608600, -46.573140),
  GeoCoordinate(-23.608512, -46.573124),
  GeoCoordinate(-23.608432, -46.573091),
  GeoCoordinate(-23.608341, -46.573030),
  GeoCoordinate(-23.608237, -46.572941),
  GeoCoordinate(-23.608010, -46.572729),
  GeoCoordinate(-23.607972, -46.572693),
  GeoCoordinate(-23.607901, -46.572635),
  GeoCoordinate(-23.607482, -46.572280),
  GeoCoordinate(-23.607337, -46.572158),
  GeoCoordinate(-23.607264, -46.572096),
  GeoCoordinate(-23.607326, -46.572019),
  GeoCoordinate(-23.607663, -46.571582),
  GeoCoordinate(-23.607715, -46.571514),
  GeoCoordinate(-23.608397, -46.570629),
  GeoCoordinate(-23.608436, -46.570574),
  GeoCoordinate(-23.608500, -46.570483),
  GeoCoordinate(-23.608542, -46.570424),
  GeoCoordinate(-23.608689, -46.570226),
  GeoCoordinate(-23.608749, -46.570144),
  GeoCoordinate(-23.608823, -46.570007),
  GeoCoordinate(-23.608924, -46.569782),
  GeoCoordinate(-23.609296, -46.568801),
  GeoCoordinate(-23.609394, -46.568527),
  GeoCoordinate(-23.609492, -46.568253),
  GeoCoordinate(-23.609580, -46.568005),
  GeoCoordinate(-23.609817, -46.567319),
  GeoCoordinate(-23.609416, -46.567294),
  GeoCoordinate(-23.607636, -46.567320),
  GeoCoordinate(-23.607657, -46.567260),
  GeoCoordinate(-23.607741, -46.567016),
  GeoCoordinate(-23.607757, -46.566970),
  GeoCoordinate(-23.607793, -46.566904),
  GeoCoordinate(-23.607827, -46.566864),
  GeoCoordinate(-23.607886, -46.566835),
  GeoCoordinate(-23.607957, -46.566821),
  GeoCoordinate(-23.608068, -46.566804),
  GeoCoordinate(-23.608697, -46.566786),
  GeoCoordinate(-23.609179, -46.566780),
  GeoCoordinate(-23.609381, -46.566788),
  GeoCoordinate(-23.609488, -46.566804),
  GeoCoordinate(-23.609610, -46.566834),
  GeoCoordinate(-23.609795, -46.566892),
  GeoCoordinate(-23.610062, -46.567006),
  GeoCoordinate(-23.610214, -46.567063),
  GeoCoordinate(-23.610615, -46.567219),
  GeoCoordinate(-23.611274, -46.567475),
  GeoCoordinate(-23.612103, -46.567805),
  GeoCoordinate(-23.612691, -46.568053),
  GeoCoordinate(-23.612770, -46.568085),
  GeoCoordinate(-23.612860, -46.568177),
  GeoCoordinate(-23.612918, -46.568254),
  GeoCoordinate(-23.612939, -46.568301),
  GeoCoordinate(-23.612959, -46.568380),
  GeoCoordinate(-23.612977, -46.568466),
  GeoCoordinate(-23.612991, -46.568564),
  GeoCoordinate(-23.612940, -46.568730),
  GeoCoordinate(-23.612696, -46.569500),
  GeoCoordinate(-23.612333, -46.569534),
  GeoCoordinate(-23.612114, -46.569540),
  GeoCoordinate(-23.611701, -46.569551),
  GeoCoordinate(-23.611589, -46.569551),
  GeoCoordinate(-23.611169, -46.569541),
  GeoCoordinate(-23.611013, -46.569578),
  GeoCoordinate(-23.610984, -46.569591),
  GeoCoordinate(-23.610954, -46.569616),
  GeoCoordinate(-23.610913, -46.569673),
  GeoCoordinate(-23.610868, -46.569779),
  GeoCoordinate(-23.610826, -46.569918),
  GeoCoordinate(-23.610746, -46.570154),
  GeoCoordinate(-23.610743, -46.570165),
  GeoCoordinate(-23.610547, -46.570753),
  GeoCoordinate(-23.610430, -46.571097),
  GeoCoordinate(-23.610413, -46.571148),
  GeoCoordinate(-23.610387, -46.571225),
  GeoCoordinate(-23.610365, -46.571293),
  GeoCoordinate(-23.610330, -46.571395),
  GeoCoordinate(-23.610165, -46.571836),
  GeoCoordinate(-23.610075, -46.572083),
  GeoCoordinate(-23.610064, -46.572112),
  GeoCoordinate(-23.610052, -46.572140),
  GeoCoordinate(-23.609993, -46.572200),
  GeoCoordinate(-23.609946, -46.572196),
  GeoCoordinate(-23.609911, -46.572191),
  GeoCoordinate(-23.609830, -46.572184),
  GeoCoordinate(-23.609774, -46.572179),
  GeoCoordinate(-23.609670, -46.572175),
  GeoCoordinate(-23.609631, -46.572178),
  GeoCoordinate(-23.609598, -46.572182),
  GeoCoordinate(-23.609576, -46.572188),
  GeoCoordinate(-23.609551, -46.572198),
  GeoCoordinate(-23.609529, -46.572211),
  GeoCoordinate(-23.609511, -46.572225),
  GeoCoordinate(-23.609490, -46.572250),
  GeoCoordinate(-23.609460, -46.572315),
  GeoCoordinate(-23.609262, -46.572844),
  GeoCoordinate(-23.609190, -46.573036),
  GeoCoordinate(-23.609176, -46.573073),
  GeoCoordinate(-23.609112, -46.573243),
  GeoCoordinate(-23.608808, -46.574155),
  GeoCoordinate(-23.608676, -46.574567),
  GeoCoordinate(-23.608655, -46.574632),
  GeoCoordinate(-23.608626, -46.574754),
  GeoCoordinate(-23.608612, -46.574875),
  GeoCoordinate(-23.608670, -46.574719),
  GeoCoordinate(-23.608704, -46.574626),
  GeoCoordinate(-23.608749, -46.574510),
  GeoCoordinate(-23.608777, -46.574445),
  GeoCoordinate(-23.608809, -46.574405),
  GeoCoordinate(-23.608865, -46.574356),
  GeoCoordinate(-23.608910, -46.574334),
  GeoCoordinate(-23.608957, -46.574315),
  GeoCoordinate(-23.609027, -46.574297),
  GeoCoordinate(-23.609294, -46.574302),
  GeoCoordinate(-23.610017, -46.574298),
  GeoCoordinate(-23.610516, -46.574296),
  GeoCoordinate(-23.611038, -46.574302),
  GeoCoordinate(-23.611848, -46.574310),
  GeoCoordinate(-23.611842, -46.575261),
  GeoCoordinate(-23.611842, -46.575357),
  GeoCoordinate(-23.611201, -46.575356),
  GeoCoordinate(-23.610476, -46.575355),
  GeoCoordinate(-23.610516, -46.574296),
  GeoCoordinate(-23.611038, -46.574302),
  GeoCoordinate(-23.611848, -46.574310),
  GeoCoordinate(-23.612400, -46.574295),
];
