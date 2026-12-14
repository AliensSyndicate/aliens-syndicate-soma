import '../../core/utils/map_reader.dart';

/// A private group whose members share their location with each other.
/// Only people connected with a member can be added to it.
///
/// There is no administrator: every member has the same rights, including
/// adding and removing people. The group is deleted only when its last member
/// leaves.
class Circle {
  const Circle({
    required this.id,
    required this.name,
    this.description = '',
    this.photoUrl,
    required this.ownerId,
    required this.memberIds,
    required this.createdAt,
  });

  static const int maxNameLength = 40;
  static const int maxDescriptionLength = 200;

  /// The most people a group holds. Also enforced by the security rules.
  static const int maxMembers = 51;

  final String id;
  final String name;
  final String description;
  final String? photoUrl;

  /// The person who created the group. Informational only, it grants nothing.
  final String ownerId;
  final List<String> memberIds;
  final DateTime createdAt;

  bool hasMember(String uid) => memberIds.contains(uid);

  bool get isFull => memberIds.length >= maxMembers;

  String get initials {
    final List<String> words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((String w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    final String a = words.first[0];
    final String b = words.length > 1 ? words[1][0] : '';
    return (a + b).toUpperCase();
  }

  Circle copyWith({
    String? name,
    String? description,
    String? photoUrl,
    List<String>? memberIds,
  }) => Circle(
    id: id,
    name: name ?? this.name,
    description: description ?? this.description,
    photoUrl: photoUrl ?? this.photoUrl,
    ownerId: ownerId,
    memberIds: memberIds ?? this.memberIds,
    createdAt: createdAt,
  );

  Map<String, dynamic> toMap() => <String, dynamic>{
    'id': id,
    'name': name,
    'description': description,
    'photoUrl': photoUrl,
    'ownerId': ownerId,
    'memberIds': memberIds,
    'createdAt': createdAt.millisecondsSinceEpoch,
  };

  static Circle fromMap(Map<String, dynamic> map) => Circle(
    id: map.str('id'),
    name: map.str('name'),
    description: map.str('description'),
    photoUrl: map.strOrNull('photoUrl'),
    ownerId: map.str('ownerId'),
    memberIds: map.strings('memberIds'),
    createdAt: map.time('createdAt'),
  );
}
