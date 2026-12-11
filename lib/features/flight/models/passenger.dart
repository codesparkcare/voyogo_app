class Passenger {
  String title;
  String firstName;
  String lastName;
  String dob;
  String gender;
  String type; // Adult, Child, Infant
  String nationality;
  String passportNo;
  String passportExpiry;
  String issuingCountry;

  Passenger({
    this.title = 'Mr',
    this.firstName = '',
    this.lastName = '',
    this.dob = '',
    this.gender = 'Male',
    this.type = 'Adult',
    this.nationality = 'Indian',
    this.passportNo = '',
    this.passportExpiry = '',
    this.issuingCountry = 'India',
  });

  String get fullName => '$firstName $lastName'.trim();

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'first_name': firstName,
      'last_name': lastName,
      'name': fullName.isEmpty ? 'Passenger' : fullName,
      'dob': dob,
      'gender': gender,
      'type': type,
      'nationality': nationality,
      'passport_no': passportNo,
      'passport_expiry': passportExpiry,
      'issuing_country': issuingCountry,
    };
  }

  factory Passenger.fromJson(Map<String, dynamic> json) {
    return Passenger(
      title: json['title'] ?? 'Mr',
      firstName: json['first_name'] ?? '',
      lastName: json['last_name'] ?? '',
      dob: json['dob'] ?? '',
      gender: json['gender'] ?? 'Male',
      type: json['type'] ?? 'Adult',
      nationality: json['nationality'] ?? 'Indian',
      passportNo: json['passport_no'] ?? '',
      passportExpiry: json['passport_expiry'] ?? '',
      issuingCountry: json['issuing_country'] ?? 'India',
    );
  }
}
