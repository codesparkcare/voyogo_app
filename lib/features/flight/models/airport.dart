class Airport {
  final String city;
  final String code;
  final String airport;
  final String country;
  final String alias;
  final String type;
  final bool popular;

  const Airport({
    required this.city,
    required this.code,
    required this.airport,
    required this.country,
    this.alias = '',
    this.type = 'A',
    this.popular = false,
  });

  bool get isDomestic => country.trim().toLowerCase() == 'india';

  factory Airport.fromJson(Map<String, dynamic> json) {
    return Airport(
      city: (json['city'] ?? json['CityName'] ?? '').toString().trim(),
      code: (json['code'] ?? json['Code'] ?? '').toString().trim().toUpperCase(),
      airport: (json['airport'] ?? json['Name'] ?? '').toString().trim(),
      country: (json['country'] ?? json['Country'] ?? '').toString().trim(),
      alias: (json['alias'] ?? json['Alias'] ?? '').toString().trim(),
      type: (json['type'] ?? json['Type'] ?? 'A').toString().trim(),
      popular: json['popular'] == true || json['popular'] == 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'city': city,
      'code': code,
      'airport': airport,
      'country': country,
      'alias': alias,
      'type': type,
      'popular': popular,
    };
  }
}
