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
    final thumb = (json['thumbnail_image'] ?? json['image'] ?? json['HeroImage'] ?? 'https://images.unsplash.com/photo-1566073771259-6a8506099945?auto=format&fit=crop&w=600&q=80').toString();
    if (imgList.isEmpty) {
      imgList = [thumb];
    }

    final pNightRaw = json['price_per_night'] ?? json['price'] ?? json['PricePerNight'];
    final pNight = (pNightRaw is num)
        ? pNightRaw.toDouble()
        : double.tryParse((pNightRaw ?? '').toString()) ?? 2499.0;

    final nRaw = json['nights'] ?? json['Nights'];
    final n = (nRaw is num) ? nRaw.toInt() : (int.tryParse((nRaw ?? '').toString()) ?? 1);

    final totPriceRaw = json['total_price'] ?? json['totalPrice'];
    final totPrice = (totPriceRaw is num)
        ? totPriceRaw.toDouble()
        : double.tryParse((totPriceRaw ?? '').toString()) ?? (pNight * n);

    final gRatingRaw = json['guest_rating'] ?? json['rating'] ?? json['guestRating'];
    final gRating = (gRatingRaw is num)
        ? gRatingRaw.toDouble()
        : double.tryParse((gRatingRaw ?? '').toString()) ?? 4.5;

    final revCountRaw = json['review_count'] ?? json['reviews_count'] ?? json['reviewCount'];
    final revCount = (revCountRaw is num)
        ? revCountRaw.toInt()
        : int.tryParse((revCountRaw ?? '').toString()) ?? 120;

    final starRaw = json['star_rating'] ?? json['stars'] ?? json['starRating'] ?? json['StarRating'];
    final starVal = (starRaw is num)
        ? starRaw.toInt()
        : int.tryParse((starRaw ?? '').toString()) ?? 4;

    final latRaw = json['latitude'] ?? json['lat'] ?? json['Latitude'];
    final latVal = (latRaw is num) ? latRaw.toDouble() : double.tryParse((latRaw ?? '').toString());

    final lngRaw = json['longitude'] ?? json['lng'] ?? json['Longitude'];
    final lngVal = (lngRaw is num) ? lngRaw.toDouble() : double.tryParse((lngRaw ?? '').toString());

    return Hotel(
      hotelId: (json['hotel_id'] ?? json['HotelId'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? json['HotelName'] ?? 'Luxury Stay Hotel').toString(),
      starRating: starVal,
      guestRating: gRating,
      reviewCount: revCount,
      address: (json['address'] ?? json['Address'] ?? json['location'] ?? 'Goa, India').toString(),
      thumbnailImage: thumb,
      images: imgList,
      pricePerNight: pNight,
      totalPrice: totPrice,
      nights: n,
      currency: (json['currency'] ?? 'INR').toString(),
      hasFreeCancel: json['has_free_cancel'] == true || json['free_cancellation'] == true || json['is_refundable'] == true,
      hasFreeBreakfast: json['has_free_breakfast'] == true || json['free_breakfast'] == true,
      amenities: amList.isNotEmpty ? amList : ['Free WiFi', 'Swimming Pool', 'Air Conditioning', 'Free Breakfast'],
      provider: (json['provider'] ?? 'BenzyHotelApi').toString(),
      latitude: latVal,
      longitude: lngVal,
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
