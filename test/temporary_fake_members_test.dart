import 'package:bruci/bootstrap/temporary_fake_members.dart';
import 'package:bruci/core/utils/geo.dart';
import 'package:bruci/data/memory/memory_circle_repository.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/circle.dart';
import 'package:bruci/data/models/circle_member.dart';
import 'package:bruci/data/models/member_location.dart';
import 'package:bruci/data/models/member_role.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fictional members join the real circle list, locally, and writes to them are ignored', () async {
    final MemoryCircleRepository inner = MemoryCircleRepository();
    final FakeMembersCircleRepository repo = FakeMembersCircleRepository(inner);
    final DateTime now = DateTime.now();
    final AppUser owner = AppUser(
      uid: 'owner',
      firstName: 'Ana',
      lastName: 'Silva',
      email: 'ana@example.com',
      createdAt: now,
      updatedAt: now,
    );
    final Circle circle = await repo.createCircle(name: 'Família', owner: owner, role: MemberRole.mom);
    await inner.publishLocation(
      circle.id,
      'owner',
      MemberLocation(
        coordinate: const GeoCoordinate(-23.5505, -46.6333),
        accuracyMeters: 10,
        speedMps: 0,
        timestamp: now,
        since: now,
      ),
    );

    final List<CircleMember> members = await repo.watchMembers(circle.id).first;
    expect(members.where((CircleMember m) => m.uid == 'owner'), hasLength(1));
    final List<CircleMember> fake = members.where((CircleMember m) => FakeMembersCircleRepository.isFake(m.uid)).toList();
    expect(fake, hasLength(12));

    // Paused: listed, no pin. No location: listed, no pin.
    expect(fake.singleWhere((CircleMember m) => m.firstName == 'Gabriel').sharingLocation, isFalse);
    expect(fake.singleWhere((CircleMember m) => m.firstName == 'Gabriel').location, isNull);
    expect(fake.singleWhere((CircleMember m) => m.firstName == 'Mariana').location, isNull);

    // Placed around the real person who shares a location.
    final GeoCoordinate bia = fake.singleWhere((CircleMember m) => m.firstName == 'Bia').location!.coordinate;
    expect(bia.latitude, closeTo(-23.5505, 0.02));

    // Writes aimed at fictional members never reach the repository.
    await repo.setLocationSharing(circle.id, 'fake-bia', enabled: false);
    await repo.publishLocation(circle.id, 'fake-bia', MemberLocation(
      coordinate: const GeoCoordinate(0, 0),
      accuracyMeters: 1,
      speedMps: 0,
      timestamp: now,
      since: now,
    ));
    await repo.removeMember(circle.id, 'fake-bia');
    final List<CircleMember> stored = await inner.watchMembers(circle.id).first;
    expect(stored.map((CircleMember m) => m.uid), ['owner']);
    final List<CircleMember> after = await repo.watchMembers(circle.id).first;
    expect(after.singleWhere((CircleMember m) => m.firstName == 'Bia').sharingLocation, isTrue);
  });
}
