import 'dart:ui';

class HadithBook {
  final String id;
  final String title;
  final String subtitle;
  final String totalHadith;
  final String color;
  final String icon;

  HadithBook({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.totalHadith,
    required this.color,
    required this.icon,
  });

  factory HadithBook.fromJson(Map<String, dynamic> json) {
    return HadithBook(
      id: json['id'],
      title: json['title'],
      subtitle: json['subtitle'],
      totalHadith: json['total_hadith'],
      color: json['color'] ?? '#2E7D32',
      icon: json['icon'] ?? 'menu_book',
    );
  }

  Color get bgColor => Color(int.parse(color.replaceAll('#', '0xFF')));
}
