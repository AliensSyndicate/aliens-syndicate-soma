import '../../core/utils/map_reader.dart';

/// The two lists of the Connections screen.
enum ConnectionsTab { following, followers }

/// What a person can do to a relationship. The backend applies each one.
enum ConnectionAction {
  /// Ask to follow. Every profile is private, so the other person accepts.
  follow,

  /// Take back a follow request that is still pending.
  cancel,

  /// Stop following someone.
  unfollow,

  /// Remove someone who follows the signed-in person.
  removeFollower,

  /// Accept a follow request received.
  accept,

  /// Decline a follow request received.
  reject,
}

/// How someone relates to the signed-in person.
enum ConnectionRelationship {
  none,
  pendingSent,
  pendingReceived,
  following,
  followedBy,

  /// They follow each other: a connection, who can be added to a group.
  mutual,
}

/// Another person as the Connections screen shows them: name, picture, code
/// and how they relate to the signed-in person. Nothing else of their profile.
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

  /// The signed-in person follows them (approved).
  final bool following;

  /// They follow the signed-in person (approved).
  final bool follower;

  /// The signed-in person asked to follow them and waits for the answer.
  final bool pending;

  /// They asked to follow the signed-in person and wait for the answer.
  final bool incomingRequest;

  /// The id of the request [incomingRequest] refers to.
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

/// One page of a list; [nextCursor] is null on the last page.
class ConnectionsPage {
  const ConnectionsPage(this.users, this.nextCursor);

  final List<ConnectionUser> users;
  final String? nextCursor;
}
