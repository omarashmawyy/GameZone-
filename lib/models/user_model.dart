import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String username;
  final String email;
  final String profileImage;
  final List<String> favoriteGenres;
  final DateTime? createdAt;

  const UserModel({
    required this.uid,
    required this.username,
    required this.email,
    this.profileImage = '',
    this.favoriteGenres = const [],
    this.createdAt,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      username: map['username'] ?? '',
      email: map['email'] ?? '',
      profileImage: map['profileImage'] ?? '',
      favoriteGenres: List<String>.from(map['favoriteGenres'] ?? []),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'username': username,
      'email': email,
      'profileImage': profileImage,
      'favoriteGenres': favoriteGenres,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  UserModel copyWith({
    String? username,
    String? profileImage,
    List<String>? favoriteGenres,
  }) {
    return UserModel(
      uid: uid,
      username: username ?? this.username,
      email: email,
      profileImage: profileImage ?? this.profileImage,
      favoriteGenres: favoriteGenres ?? this.favoriteGenres,
      createdAt: createdAt,
    );
  }
}
