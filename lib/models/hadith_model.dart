class HadithModel {
  final int id;
  final String arabic;
  final String bangla;
  final String reference;
  final String narrator;
  final String? explanation;

  HadithModel({
    required this.id,
    required this.arabic,
    required this.bangla,
    required this.reference,
    required this.narrator,
    this.explanation,
  });

  factory HadithModel.fromJson(Map<String, dynamic> json) {
    return HadithModel(
      id: json['id'],
      arabic: json['arabic'],
      bangla: json['bangla'],
      reference: json['reference'],
      narrator: json['narrator'],
      explanation: json['explanation'],
    );
  }
}
