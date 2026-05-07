class DeliveryModel {
  const DeliveryModel({
    this.id,
    required this.cell,
    required this.senderName,
    required this.itemDescription,
    required this.addedAt,
  });

  // Local storage format (backward compatible — id may be absent in old entries)
  factory DeliveryModel.fromJson(Map<String, dynamic> json) => DeliveryModel(
        id: json['id'] as int?,
        cell: json['cell'] as int,
        senderName: json['senderName'] as String,
        itemDescription: json['itemDescription'] as String,
        addedAt: DateTime.parse(json['addedAt'] as String),
      );

  // API response format (snake_case keys, always has id)
  factory DeliveryModel.fromApi(Map<String, dynamic> json) => DeliveryModel(
        id: json['id'] as int,
        cell: json['cell'] as int,
        senderName: json['sender_name'] as String,
        itemDescription: json['item_description'] as String,
        addedAt: DateTime.parse(json['added_at'] as String),
      );

  final int? id;
  final int cell;
  final String senderName;
  final String itemDescription;
  final DateTime addedAt;

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'cell': cell,
        'senderName': senderName,
        'itemDescription': itemDescription,
        'addedAt': addedAt.toIso8601String(),
      };
}
