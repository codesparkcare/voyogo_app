class Hotel {
  final String hotelId;
  final String name;
  final int starRating;
  final double guestRating;
  final int reviewCount;
  final String address;
  final String thumbnailImage;
  final List<String> images;
  final double pricePerNight;
  final double totalPrice;
  final int nights;
  final String currency;
  final bool hasFreeCancel;
  final bool hasFreeBreakfast;
  final List<String> amenities;
  final String provider;
  final double? latitude;
  final double? longitude;

  Hotel({
    required this.hotelId,
    required this.name,
    required this.starRating,
    required this.guestRating,
    required this.reviewCount,
    required this.address,
    required this.thumbnailImage,
    this.images = const [],
    required this.pricePerNight,
    required this.totalPrice,
    required this.nights,
    required this.currency,
    required this.hasFreeCancel,
    required this.hasFreeBreakfast,
    required this.amenities,
    required this.provider,
    this.latitude,
    this.longitude,
  });

  factory Hotel.fromJson(Map<String, dynamic> json) {
    List<String> amList = [];
    if (json['amenities'] is List) {
      amList = (json['amenities'] as List).map((e) => e.toString()).toList();
    }

    List<String> imgList = [];
    if (json['images'] is List) {
      imgList = (json['images'] as List).map((e) => e.toString()).toList();
    }
    final thumb = json['thumbnail_image'] ?? json['image'] ?? 'https://images.unsplash.com/photo-1566073771259-6a8506099945?auto=format&fit=crop&w=600&q=80';
    if (imgList.isEmpty) {
      imgList = [thumb];
    }

    final pNight = (json['price_per_night'] as num?)?.toDouble() ?? (json['price'] as num?)?.toDouble() ?? 2499.0;
    final n = (json['nights'] as num?)?.toInt() ?? 1;

    return Hotel(
      hotelId: json['hotel_id'] ?? json['HotelId'] ?? '',
      name: json['name'] ?? json['HotelName'] ?? 'Luxury Stay Hotel',
      starRating: (json['star_rating'] as num?)?.toInt() ?? (json['StarRating'] as num?)?.toInt() ?? 4,
      guestRating: (json['guest_rating'] as num?)?.toDouble() ?? 4.5,
      reviewCount: (json['review_count'] as num?)?.toInt() ?? 120,
      address: json['address'] ?? json['Address'] ?? 'Goa, India',
      thumbnailImage: thumb,
      images: imgList,
      pricePerNight: pNight,
      totalPrice: (json['total_price'] as num?)?.toDouble() ?? (pNight * n),
      nights: n,
      currency: json['currency'] ?? 'INR',
      hasFreeCancel: json['has_free_cancel'] == true || json['is_refundable'] == true,
      hasFreeBreakfast: json['has_free_breakfast'] == true,
      amenities: amList.isNotEmpty ? amList : ['Free WiFi', 'Swimming Pool', 'Air Conditioning', 'Free Breakfast'],
      provider: json['provider'] ?? 'BenzyHotelApi',
      latitude: (json['latitude'] ?? json['lat'] ?? json['Latitude']) is num
          ? ((json['latitude'] ?? json['lat'] ?? json['Latitude']) as num).toDouble()
          : double.tryParse((json['latitude'] ?? json['lat'] ?? json['Latitude'] ?? '').toString()),
      longitude: (json['longitude'] ?? json['lng'] ?? json['Longitude']) is num
          ? ((json['longitude'] ?? json['lng'] ?? json['Longitude']) as num).toDouble()
          : double.tryParse((json['longitude'] ?? json['lng'] ?? json['Longitude'] ?? '').toString()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'hotel_id': hotelId,
      'name': name,
      'star_rating': starRating,
      'guest_rating': guestRating,
      'review_count': reviewCount,
      'address': address,
      'thumbnail_image': thumbnailImage,
      'images': images,
      'price_per_night': pricePerNight,
      'total_price': totalPrice,
      'nights': nights,
      'currency': currency,
      'has_free_cancel': hasFreeCancel,
      'has_free_breakfast': hasFreeBreakfast,
      'amenities': amenities,
      'provider': provider,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
    };
  }
}
