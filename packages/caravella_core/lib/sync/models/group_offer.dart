/// A group a paired device offered to share with this one (#808), waiting
/// for an answer on the Groups page.
class GroupOffer {
  final String deviceId;
  final String? deviceName;
  final String groupId;
  final String groupTitle;
  final int people;
  final int expenses;
  final DateTime receivedAt;

  const GroupOffer({
    required this.deviceId,
    required this.groupId,
    required this.groupTitle,
    required this.receivedAt,
    this.deviceName,
    this.people = 0,
    this.expenses = 0,
  });

  factory GroupOffer.fromRow(Map<String, Object?> row) => GroupOffer(
    deviceId: row['device_id'] as String,
    deviceName: row['device_name'] as String?,
    groupId: row['group_id'] as String,
    groupTitle: row['group_title'] as String,
    people: row['people'] as int? ?? 0,
    expenses: row['expenses'] as int? ?? 0,
    receivedAt: DateTime.fromMillisecondsSinceEpoch(
      row['received_at'] as int,
      isUtc: true,
    ),
  );

  Map<String, Object?> toRow() => {
    'device_id': deviceId,
    'device_name': deviceName,
    'group_id': groupId,
    'group_title': groupTitle,
    'people': people,
    'expenses': expenses,
    'received_at': receivedAt.millisecondsSinceEpoch,
  };
}

/// How sending an offer, or an answer to one, went.
enum GroupOfferResult {
  /// The other phone has it.
  delivered,

  /// Not found on this Wi-Fi, or it didn't answer.
  unreachable,

  /// It runs an app before 2.6: invite it with the QR code.
  unsupported,

  /// It refused (it no longer knows this phone, or the offer).
  refused,
}

/// Where an offer this phone sent stands.
enum GroupOfferState { pending, declined }
