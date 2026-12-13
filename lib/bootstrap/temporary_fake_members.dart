import 'dart:async';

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
  static bool isFake(String uid) => uid.startsWith(_prefix);

  static const GeoCoordinate _home = GeoCoordinate(-23.5505, -46.6333);

  @override
  Stream<List<Circle>> watchCircles(String uid) => _inner.watchCircles(uid);

  @override
  Stream<List<CircleMember>> watchMembers(String circleId) => _inner
      .watchMembers(circleId)
      .map(
        (List<CircleMember> real) => <CircleMember>[
          ...real,
          ..._fakeMembers(circleId, _anchorOf(real)),
        ],
      );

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

  static List<CircleMember> _fakeMembers(
    String circleId,
    GeoCoordinate anchor,
  ) {
    final DateTime now = DateTime.now();
    return <CircleMember>[
      for (final _Person p in _people) p.toMember(circleId, anchor, now),
    ];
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
