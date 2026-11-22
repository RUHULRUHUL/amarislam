import 'package:hive/hive.dart';

part 'hadith_bookmark_model.g.dart';

@HiveType(typeId: 4)
class HadithBookmark {
  @HiveField(0)
  final int hadithId;
  @HiveField(1)
  final String categoryId;
  @HiveField(2)
  final String bangla;
  @HiveField(3)
  final String reference;
  @HiveField(4)
  final DateTime timestamp;

  HadithBookmark({
    required this.hadithId,
    required this.categoryId,
    required this.bangla,
    required this.reference,
    required this.timestamp,
  });
}
