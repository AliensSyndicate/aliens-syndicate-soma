import '../../core/utils/map_reader.dart';

enum ConnectionsTab { following, followers }

enum ConnectionAction {
  follow,
  cancel,
  unfollow,
  removeFollower,
  accept,
  reject,
}

enum ConnectionRelationship {
  none,
  pendingSent,
  pendingReceived,
  following,
  followedBy,
  mutual,
}

class ConnectionUser {
  const ConnectionUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.photoUrl,
    this.userCode,
    this.following = false,
    this.follower = false,
    this.pending = false,
    this.incomingRequest = false,
    this.requestId,
  });

  factory ConnectionUser.fromMap(Map<String, dynamic> map) => ConnectionUser(
    id: map.str('id'),
    firstName: map.str('firstName'),
    lastName: map.str('lastName'),
    photoUrl: map.strOrNull('photoUrl'),
    userCode: map.strOrNull('userCode'),
    following: map.boolean('following'),
    follower: map.boolean('follower'),
    pending: map.boolean('pending'),
    incomingRequest: map.boolean('incomingRequest'),
    requestId: map.strOrNull('requestId'),
  );

  final String id;
  final String firstName;
  final String lastName;
  final String? photoUrl;
  final String? userCode;

  final bool following;
  final bool follower;
  final bool pending;
  final bool incomingRequest;
  final String? requestId;

  String get fullName => '$firstName $lastName'.trim();

  String get initials {
    final String a = firstName.isNotEmpty ? firstName[0] : '';
    final String b = lastName.isNotEmpty ? lastName[0] : '';
    final String value = (a + b).toUpperCase();
    return value.isEmpty ? '?' : value;
  }

  ConnectionRelationship get relationship {
    if (following && follower) return ConnectionRelationship.mutual;
    if (following) return ConnectionRelationship.following;
    if (pending) return ConnectionRelationship.pendingSent;
    if (incomingRequest) return ConnectionRelationship.pendingReceived;
    if (follower) return ConnectionRelationship.followedBy;
    return ConnectionRelationship.none;
  }

  bool get isConnection => following && follower;
}

class ConnectionsPage {
  const ConnectionsPage(this.users, this.nextCursor);

  final List<ConnectionUser> users;
  final String? nextCursor;
}
