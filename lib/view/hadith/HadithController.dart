import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../core/helper/hive_helper.dart';
import '../../models/hadith_book.dart';
import '../../models/hadith_bookmark_model.dart';
import '../../models/hadith_model.dart';

class HadithController extends GetxController {
  var isLoading = true.obs;
  var hadithBooks = <HadithBook>[].obs;
  var dailyLifeCategories = <HadithCategory>[].obs;
  var categoryHadiths = <HadithModel>[].obs;
  var dailyHadith = Rxn<HadithModel>();
  var allHadiths = <HadithModel>[].obs;
  var searchResults = <HadithModel>[].obs;
  var isSearching = false.obs;
  var bookmarkedIds = <int>{}.obs;

  @override
  void onInit() {
    super.onInit();
    loadHadithData();
    loadDailyHadith();
    loadAllHadiths();
    loadBookmarks();
  }

  void loadBookmarks() {
    final bookmarks = HiveHelper().getAllHadithBookmarks();
    bookmarkedIds.value = bookmarks.map((b) => b.hadithId).toSet();
  }

  bool isBookmarked(int hadithId) {
    return bookmarkedIds.contains(hadithId);
  }

  void toggleBookmark(HadithModel hadith, String categoryId) async {
    if (isBookmarked(hadith.id)) {
      await HiveHelper().removeHadithBookmark(hadith.id);
      bookmarkedIds.remove(hadith.id);
    } else {
      final bookmark = HadithBookmark(
        hadithId: hadith.id,
        categoryId: categoryId,
        bangla: hadith.bangla,
        reference: hadith.reference,
        timestamp: DateTime.now(),
      );
      await HiveHelper().addHadithBookmark(bookmark);
      bookmarkedIds.add(hadith.id);
    }
  }

  Future<void> loadAllHadiths() async {
    try {
      final String response = await rootBundle.loadString('assets/json/useful_hadiths.json');
      final Map<String, dynamic> data = json.decode(response);
      
      List<HadithModel> tempHadiths = [];
      data.forEach((key, value) {
        if (value is List) {
          tempHadiths.addAll(value.map((h) => HadithModel.fromJson(h)).toList());
        }
      });
      allHadiths.value = tempHadiths;
    } catch (e) {
      print("Error loading all hadiths: $e");
    }
  }

  void searchHadiths(String query) {
    if (query.isEmpty) {
      isSearching(false);
      searchResults.clear();
      return;
    }

    isSearching(true);
    searchResults.value = allHadiths.where((hadith) {
      return hadith.bangla.contains(query) || 
             hadith.arabic.contains(query) || 
             hadith.narrator.contains(query) ||
             hadith.reference.contains(query);
    }).toList();
  }

  Future<void> loadHadithData() async {
    try {
      isLoading(true);
      final String response = await rootBundle.loadString('assets/json/hadith_books.json');
      final data = await json.decode(response);
      
      if (data['books'] != null) {
        hadithBooks.value = (data['books'] as List)
            .map((book) => HadithBook.fromJson(book))
            .toList();
      }

      if (data['daily_life'] != null) {
        dailyLifeCategories.value = (data['daily_life'] as List)
            .map((cat) => HadithCategory.fromJson(cat))
            .toList();
      }
    } catch (e) {
      print("Error loading hadith data: $e");
    } finally {
      isLoading(false);
    }
  }

  Future<void> loadDailyHadith() async {
    try {
      final String response = await rootBundle.loadString('assets/json/useful_hadiths.json');
      final Map<String, dynamic> data = json.decode(response);
      
      List<HadithModel> allHadiths = [];
      data.forEach((key, value) {
        if (value is List) {
          allHadiths.addAll(value.map((h) => HadithModel.fromJson(h)).toList());
        }
      });

      if (allHadiths.isNotEmpty) {
        // Simple daily logic: use day of the year as seed or index
        int dayOfYear = DateTime.now().difference(DateTime(DateTime.now().year, 1, 1)).inDays;
        dailyHadith.value = allHadiths[dayOfYear % allHadiths.length];
      }
    } catch (e) {
      print("Error loading daily hadith: $e");
    }
  }

  Future<void> loadHadithsByCategory(String categoryId) async {
    try {
      isLoading(true);
      categoryHadiths.clear();
      final String response = await rootBundle.loadString('assets/json/useful_hadiths.json');
      final data = await json.decode(response);
      
      if (data[categoryId] != null) {
        categoryHadiths.value = (data[categoryId] as List)
            .map((h) => HadithModel.fromJson(h))
            .toList();
      }
    } catch (e) {
      print("Error loading category hadiths: $e");
    } finally {
      isLoading(false);
    }
  }
}

class HadithCategory {
  final String id;
  final String title;
  final String icon;
  final String color;

  HadithCategory({
    required this.id,
    required this.title,
    required this.icon,
    required this.color,
  });

  factory HadithCategory.fromJson(Map<String, dynamic> json) {
    return HadithCategory(
      id: json['id'],
      title: json['title'],
      icon: json['icon'],
      color: json['color'],
    );
  }
}
