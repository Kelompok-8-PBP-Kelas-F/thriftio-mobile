import 'package:flutter/material.dart';

class PlaceholderProduct {
  const PlaceholderProduct({
    required this.id,
    required this.title,
    required this.category,
    required this.condition,
    required this.seller,
    required this.price,
    required this.icon,
  });

  final String id;
  final String title;
  final String category;
  final String condition;
  final String seller;
  final String price;
  final IconData icon;
}

class PlaceholderEvent {
  const PlaceholderEvent({
    required this.day,
    required this.month,
    required this.title,
    required this.location,
    required this.distance,
    required this.category,
    required this.fee,
  });

  final String day;
  final String month;
  final String title;
  final String location;
  final String distance;
  final String category;
  final String fee;
}

class PlaceholderForumPost {
  const PlaceholderForumPost({
    required this.category,
    required this.author,
    required this.title,
    required this.likes,
    required this.replies,
    required this.timeAgo,
  });

  final String category;
  final String author;
  final String title;
  final int likes;
  final int replies;
  final String timeAgo;
}

abstract final class HomePlaceholderData {
  static const categories = <String>[
    'Semua',
    'Outerwear',
    'Atasan',
    'Bawahan',
    'Sepatu',
  ];

  static const products = <PlaceholderProduct>[
    PlaceholderProduct(
      id: 'p-1',
      title: 'Trucker Jacket Denim',
      category: 'Outerwear',
      condition: 'Preloved',
      seller: '@nabil_thrift',
      price: 'Rp 185.000',
      icon: Icons.checkroom_outlined,
    ),
    PlaceholderProduct(
      id: 'p-2',
      title: 'Celana Wide-Leg Hitam',
      category: 'Bawahan',
      condition: 'Baru',
      seller: '@luthfi_store',
      price: 'Rp 120.000',
      icon: Icons.dry_cleaning_outlined,
    ),
    PlaceholderProduct(
      id: 'p-3',
      title: 'Kemeja Flanel Kotak',
      category: 'Atasan',
      condition: 'Preloved',
      seller: '@marclay_vntg',
      price: 'Rp 95.000',
      icon: Icons.style_outlined,
    ),
    PlaceholderProduct(
      id: 'p-4',
      title: 'Loafers Kulit Vintage',
      category: 'Sepatu',
      condition: 'Bekas',
      seller: '@razan_closet',
      price: 'Rp 210.000',
      icon: Icons.hiking_outlined,
    ),
  ];

  static const featuredEvent = PlaceholderEvent(
    day: '03',
    month: 'OKT',
    title: 'Bazar Preloved Depok',
    location: 'Depok, Jawa Barat',
    distance: '2.4 km',
    category: 'Thrift/Bazaar',
    fee: 'Gratis',
  );

  static const topForum = PlaceholderForumPost(
    category: 'QUESTION',
    author: '@razan_style',
    title: 'Cara merawat jaket denim vintage agar warna tidak cepat pudar?',
    likes: 34,
    replies: 24,
    timeAgo: '2 jam lalu',
  );
}
