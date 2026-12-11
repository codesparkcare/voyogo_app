class HotelRoom {
  final String roomId;
  final String roomType;
  final String description;
  final String bedType;
  final double price;
  final double taxes;
  final String boardType; // Room Only, Free Breakfast, Half Board
  final bool isRefundable;
  final String cancellationPolicy;
  final List<String> inclusions;
  final List<String> photos;

  HotelRoom({
    required this.roomId,
    required this.roomType,
    this.description = '',
    this.bedType = '1 King Bed or 2 Twin Beds',
    required this.price,
    this.taxes = 0.0,
    this.boardType = 'Room Only',
    this.isRefundable = true,
    this.cancellationPolicy = 'Free cancellation up to 48 hours before check-in',
    this.inclusions = const ['Free WiFi', 'Air conditioning', 'Electric kettle'],
    this.photos = const [],
  });

  factory HotelRoom.fromJson(Map<String, dynamic> json) {
    return HotelRoom(
      roomId: json['room_id'] ?? json['id'] ?? 'RM_1',
      roomType: json['room_type'] ?? json['name'] ?? 'Deluxe Room',
      description: json['description'] ?? '',
      bedType: json['bed_type'] ?? '1 King Bed or 2 Twin Beds',
      price: (json['price'] as num?)?.toDouble() ?? 2999.0,
      taxes: (json['taxes'] as num?)?.toDouble() ?? 360.0,
      boardType: json['board_type'] ?? 'Room Only',
      isRefundable: json['is_refundable'] ?? true,
      cancellationPolicy: json['cancellation_policy'] ?? 'Free cancellation up to 48 hours before check-in',
      inclusions: (json['inclusions'] as List?)?.map((e) => e.toString()).toList() ?? ['Free WiFi', 'Air Conditioning'],
      photos: (json['photos'] as List?)?.map((e) => e.toString()).toList() ?? [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'room_id': roomId,
      'room_type': roomType,
      'description': description,
      'bed_type': bedType,
      'price': price,
      'taxes': taxes,
      'board_type': boardType,
      'is_refundable': isRefundable,
      'cancellation_policy': cancellationPolicy,
      'inclusions': inclusions,
      'photos': photos,
    };
  }
}
