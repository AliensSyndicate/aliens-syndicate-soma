import '../../core/utils/map_reader.dart';

/// One subscriber's wish to be told when [memberUid] arrives at or leaves
/// [placeId].
class PlaceAlert {
  const PlaceAlert({
    required this.circleId,
    required this.placeId,
    required this.subscriberUid,
    required this.memberUid,
    required this.onArrive,
    required this.onLeave,
  });

  final String circleId;
  final String placeId;
  final String subscriberUid;
  final String memberUid;
  final bool onArrive;
  final bool onLeave;

  String get id => '${subscriberUid}_${placeId}_$memberUid';
  bool get isActive => onArrive || onLeave;

  PlaceAlert copyWith({bool? onArrive, bool? onLeave}) => PlaceAlert(
        circleId: circleId,
        placeId: placeId,
        subscriberUid: subscriberUid,
        memberUid: memberUid,
        onArrive: onArrive ?? this.onArrive,
        onLeave: onLeave ?? this.onLeave,
      );

  Map<String, dynamic> toMap() => <String, dynamic>{
        'circleId': circleId,
        'placeId': placeId,
        'subscriberUid': subscriberUid,
        'memberUid': memberUid,
        'onArrive': onArrive,
        'onLeave': onLeave,
      };

  static PlaceAlert fromMap(Map<String, dynamic> map) => PlaceAlert(
        circleId: map.str('circleId'),
        placeId: map.str('placeId'),
        subscriberUid: map.str('subscriberUid'),
        memberUid: map.str('memberUid'),
        onArrive: map.boolean('onArrive'),
        onLeave: map.boolean('onLeave'),
      );
}
