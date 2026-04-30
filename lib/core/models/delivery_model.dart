class DeliveryModel {
  const DeliveryModel({
    required this.cell,
    required this.senderName,
    required this.itemDescription,
    required this.addedAt,
  });

  factory DeliveryModel.fromJson(Map<String, dynamic> json) => DeliveryModel(
        cell: json['cell'] as int,
        senderName: json['senderName'] as String,
        itemDescription: json['itemDescription'] as String,
        addedAt: DateTime.parse(json['addedAt'] as String),
      );

  final int cell;
  final String senderName;
  final String itemDescription;
  final DateTime addedAt;

  Map<String, dynamic> toJson() => {
        'cell': cell,
        'senderName': senderName,
        'itemDescription': itemDescription,
        'addedAt': addedAt.toIso8601String(),
      };
}
