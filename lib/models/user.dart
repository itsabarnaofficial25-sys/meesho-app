class AppUser {
  String? uid;
  final String email;
  final String displayName;
  final String? photoUrl;
  final DateTime createdAt;
  final List<String> favorites;
  final String phoneNumber;
  final String address;

  AppUser({
    this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
    required this.phoneNumber,
    required this.address,
    List<String>? favorites,
    DateTime? createdAt,
  })  : favorites = favorites ?? [],
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'displayName': displayName,
      'photoUrl': photoUrl,
      'phoneNumber': phoneNumber,
      'address': address,
      'favorites': favorites,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) {
    return AppUser(
      uid: uid,
      email: map['email'] ?? '',
      displayName: map['displayName'] ?? '',
      photoUrl: map['photoUrl'],
      phoneNumber: map['phoneNumber'] ?? '',
      address: map['address'] ?? '',
      favorites: List<String>.from(map['favorites'] ?? []),
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] ?? 0),
    );
  }
}