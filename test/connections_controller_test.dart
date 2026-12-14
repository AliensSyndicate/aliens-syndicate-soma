import 'package:bruci/data/memory/memory_connection_repository.dart';
import 'package:bruci/data/memory/memory_user_repository.dart';
import 'package:bruci/data/models/app_user.dart';
import 'package:bruci/data/models/connection_user.dart';
import 'package:bruci/domain/connections/user_code.dart';
import 'package:bruci/features/connections/connections_controller.dart';
import 'package:flutter_test/flutter_test.dart';

AppUser _user(String uid, String first, String last, String code) {
  final DateTime now = DateTime(2026, 1, 1);
  return AppUser(
    uid: uid,
    firstName: first,
    lastName: last,
    email: '$uid@example.com',
    userCode: code,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  late MemoryUserRepository users;
  late MemoryConnectionRepository repo;
  late AppUser me;
  late AppUser alice;
  late AppUser bob;

  setUp(() async {
    users = MemoryUserRepository();
    me = _user('me', 'Charles', 'Santos', 'AAAA1111');
    alice = _user('alice', 'Alice', 'Silva', 'BBBB2222');
    bob = _user('bob', 'Bob', 'Souza', 'CCCC3333');
    await users.saveUser(me);
    await users.saveUser(alice);
    await users.saveUser(bob);
    repo = MemoryConnectionRepository(users: users);
  });

  test('separates pending requests and approved connections per tab', () async {
    repo.connect(me, alice);
    // me -> bob (outgoing pending)
    await repo.update(
      me.uid,
      ConnectionUser(id: bob.uid, firstName: bob.firstName, lastName: bob.lastName),
      ConnectionAction.follow,
    );
    // bob -> me (incoming pending)
    await repo.update(
      bob.uid,
      ConnectionUser(id: me.uid, firstName: me.firstName, lastName: me.lastName),
      ConnectionAction.follow,
    );

    final ConnectionsController controller = ConnectionsController(
      repository: repo,
      uid: me.uid,
      debounceDuration: const Duration(milliseconds: 10),
    );
    addTearDown(controller.dispose);

    await controller.refresh();
    expect(controller.tab, ConnectionsTab.following);
    expect(controller.requests.map((ConnectionUser u) => u.id), <String>[bob.uid]);
    expect(controller.connections.map((ConnectionUser u) => u.id), <String>[alice.uid]);

    controller.selectTab(ConnectionsTab.followers);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(controller.requests.map((ConnectionUser u) => u.id), <String>[bob.uid]);
    expect(controller.connections.map((ConnectionUser u) => u.id), <String>[alice.uid]);
  });

  test('searches by name or code with at least 3 chars', () async {
    final ConnectionsController controller = ConnectionsController(
      repository: repo,
      uid: me.uid,
      debounceDuration: const Duration(milliseconds: 10),
    );
    addTearDown(controller.dispose);

    await controller.refresh();
    controller.search('al');
    expect(controller.query, '');

    controller.search('ali');
    expect(controller.query, 'ali');
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(controller.connections.map((ConnectionUser u) => u.id), <String>[alice.uid]);

    controller.search('#cccc3333');
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(controller.connections.map((ConnectionUser u) => u.id), <String>[bob.uid]);
  });

  test('follow, accept, unfollow and removeFollower update lists', () async {
    final ConnectionsController controller = ConnectionsController(
      repository: repo,
      uid: me.uid,
      debounceDuration: const Duration(milliseconds: 10),
    );
    addTearDown(controller.dispose);

    final ConnectionUser aliceSummary = ConnectionUser(
      id: alice.uid,
      firstName: alice.firstName,
      lastName: alice.lastName,
    );

    expect(await controller.update(aliceSummary, ConnectionAction.follow), isTrue);
    expect(controller.requests.map((ConnectionUser u) => u.id), <String>[alice.uid]);

    // Alice accepts me's request and asks to follow me back.
    await repo.update(
      alice.uid,
      ConnectionUser(id: me.uid, firstName: me.firstName, lastName: me.lastName),
      ConnectionAction.accept,
    );
    await repo.update(
      alice.uid,
      ConnectionUser(id: me.uid, firstName: me.firstName, lastName: me.lastName),
      ConnectionAction.follow,
    );

    controller.selectTab(ConnectionsTab.followers);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(controller.requests.length, 1);

    final ConnectionUser incoming = controller.requests.first;
    expect(await controller.update(incoming, ConnectionAction.accept), isTrue);
    expect(controller.requests, isEmpty);
    expect(controller.connections.single.isConnection, isTrue);

    expect(
      await controller.update(controller.connections.single, ConnectionAction.removeFollower),
      isTrue,
    );
    expect(controller.connections, isEmpty);
  });

  test('lookupCode parses bruci:// QR payload and plain codes', () async {
    final ConnectionsController controller = ConnectionsController(
      repository: repo,
      uid: me.uid,
      debounceDuration: const Duration(milliseconds: 10),
    );
    addTearDown(controller.dispose);

    final ConnectionUser? fromUri = await controller.lookupCode(
      UserCode.qrPayload('BBBB2222'),
    );
    expect(fromUri?.id, alice.uid);

    final ConnectionUser? fromHash = await controller.lookupCode('#cccc3333');
    expect(fromHash?.id, bob.uid);

    expect(await controller.lookupCode('invalid'), isNull);
    expect(await controller.lookupCode('AAAA1111'), isNull);
  });

  test('paginates with loadMore', () async {
    final MemoryConnectionRepository pagedRepo = MemoryConnectionRepository(
      users: users,
      pageSize: 1,
    );
    pagedRepo.connect(me, alice);
    pagedRepo.connect(me, bob);

    final ConnectionsController controller = ConnectionsController(
      repository: pagedRepo,
      uid: me.uid,
      debounceDuration: const Duration(milliseconds: 10),
    );
    addTearDown(controller.dispose);

    await controller.refresh();
    expect(controller.connections.length, 1);
    expect(controller.nextCursor, isNotNull);

    await controller.loadMore();
    expect(controller.connections.length, 2);
    expect(controller.nextCursor, isNull);
  });
}
