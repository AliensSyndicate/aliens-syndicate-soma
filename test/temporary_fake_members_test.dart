import 'package:bruci/bootstrap/temporary_fake_members.dart';
import 'package:bruci/core/utils/geo.dart';
import 'package:bruci/data/memory/memory_group_repository.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/group.dart';
import 'package:bruci/data/models/group_member.dart';
import 'package:bruci/data/models/member_location.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fictional members join the real group list, locally, and writes to them are ignored', () async {
    final MemoryGroupRepository inner = MemoryGroupRepository();
    final FakeMembersGroupRepository repo = FakeMembersGroupRepository(inner);
    final DateTime now = DateTime.now();
    final AppUser owner = AppUser(
      uid: 'owner',
      firstName: 'Ana',
      lastName: 'Silva',
      email: 'ana@example.com',
      createdAt: now,
      updatedAt: now,
    );
    final Group group = await repo.createGroup(name: 'Família', owner: owner);
    await inner.publishLocation(
      group.id,
      'owner',
      MemberLocation(
        coordinate: const GeoCoordinate(-23.5505, -46.6333),
        accuracyMeters: 10,
        speedMps: 0,
        timestamp: now,
        since: now,
      ),
    );

    final List<GroupMember> members = await repo.watchMembers(group.id).first;
    expect(members.where((GroupMember m) => m.uid == 'owner'), hasLength(1));
    final List<GroupMember> fake = members.where((GroupMember m) => FakeMembersGroupRepository.isFake(m.uid)).toList();
    expect(fake, hasLength(12));

    // Paused: listed, no pin. No location: listed, no pin.
    expect(fake.singleWhere((GroupMember m) => m.firstName == 'Gabriel').sharingLocation, isFalse);
    expect(fake.singleWhere((GroupMember m) => m.firstName == 'Gabriel').location, isNull);
    expect(fake.singleWhere((GroupMember m) => m.firstName == 'Mariana').location, isNull);

    // Placed around the real person who shares a location.
    final GeoCoordinate bia = fake.singleWhere((GroupMember m) => m.firstName == 'Bia').location!.coordinate;
    expect(bia.latitude, closeTo(-23.5505, 0.02));

    // Writes aimed at fictional members never reach the repository.
    await repo.setLocationSharing(group.id, 'fake-bia', enabled: false);
    await repo.publishLocation(group.id, 'fake-bia', MemberLocation(
      coordinate: const GeoCoordinate(0, 0),
      accuracyMeters: 1,
      speedMps: 0,
      timestamp: now,
      since: now,
    ));
    await repo.removeMember(group.id, 'fake-bia');
    final List<GroupMember> stored = await inner.watchMembers(group.id).first;
    expect(stored.map((GroupMember m) => m.uid), ['owner']);
    final List<GroupMember> after = await repo.watchMembers(group.id).first;
    expect(after.singleWhere((GroupMember m) => m.firstName == 'Bia').sharingLocation, isTrue);
  });
}
