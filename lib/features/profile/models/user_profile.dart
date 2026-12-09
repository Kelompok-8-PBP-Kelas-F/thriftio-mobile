import 'dart:typed_data';

import 'package:thriftio_mobile/features/marketplace/models/marketplace_item.dart';

class UserProfile {
  const UserProfile({
    required this.id,
    required this.username,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.fullName,
    required this.dateJoined,
    required this.bio,
    required this.location,
    required this.phone,
    required this.lineId,
    required this.avatarUrl,
    required this.isOwner,
    required this.listingsCount,
    required this.listings,
  });

  final int id;
  final String username;
  final String email;
  final String firstName;
  final String lastName;
  final String fullName;
  final DateTime? dateJoined;
  final String bio;
  final String location;
  final String phone;
  final String lineId;
  final String? avatarUrl;
  final bool isOwner;
  final int listingsCount;
  final List<MarketplaceItem> listings;

  String get displayName =>
      fullName.trim().isNotEmpty ? fullName.trim() : username;

  String get initial =>
      username.trim().isNotEmpty ? username.trim()[0].toUpperCase() : 'T';

  factory UserProfile.fromJson(Map<String, dynamic> json, {Uri? baseUri}) {
    final rawListings = json['listings'];
    final listings = <MarketplaceItem>[];
    if (rawListings is List) {
      for (final raw in rawListings) {
        if (raw is Map) {
          listings.add(
            MarketplaceItem.fromJson(
              Map<String, dynamic>.from(raw),
              baseUri: baseUri,
            ),
          );
        }
      }
    }

    final rawDateJoined = json['date_joined'];
    final dateJoined = rawDateJoined is String && rawDateJoined.isNotEmpty
        ? DateTime.tryParse(rawDateJoined)
        : null;

    return UserProfile(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: json['username']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      firstName: json['first_name']?.toString() ?? '',
      lastName: json['last_name']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      dateJoined: dateJoined,
      bio: json['bio']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      lineId: json['line_id']?.toString() ?? '',
      avatarUrl: _resolveUrl(json['avatar_url'], baseUri: baseUri),
      isOwner: json['is_owner'] == true,
      listingsCount: (json['listings_count'] as num?)?.toInt() ?? listings.length,
      listings: listings,
    );
  }
}

class UserProfileDraft {
  const UserProfileDraft({
    required this.firstName,
    required this.lastName,
    required this.bio,
    required this.location,
    required this.phone,
    required this.lineId,
    this.avatarBytes,
    this.avatarName,
    this.removeAvatar = false,
  });

  final String firstName;
  final String lastName;
  final String bio;
  final String location;
  final String phone;
  final String lineId;
  final Uint8List? avatarBytes;
  final String? avatarName;
  final bool removeAvatar;

  Map<String, String> toFields() => {
    'first_name': firstName.trim(),
    'last_name': lastName.trim(),
    'bio': bio.trim(),
    'location': location.trim(),
    'phone': phone.trim(),
    'line_id': lineId.trim(),
    'remove_avatar': '$removeAvatar',
  };

  Map<String, Object?> toJson() => {
    'first_name': firstName.trim(),
    'last_name': lastName.trim(),
    'bio': bio.trim(),
    'location': location.trim(),
    'phone': phone.trim(),
    'line_id': lineId.trim(),
    if (removeAvatar) 'remove_avatar': true,
  };
}

String? _resolveUrl(dynamic raw, {Uri? baseUri}) {
  final value = raw?.toString().trim() ?? '';
  if (value.isEmpty) return null;
  final parsed = Uri.tryParse(value);
  if (parsed != null && parsed.hasScheme) return value;
  if (baseUri == null) return value;
  return baseUri.resolve(value).toString();
}
