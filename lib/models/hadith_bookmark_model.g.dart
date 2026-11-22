// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hadith_bookmark_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class HadithBookmarkAdapter extends TypeAdapter<HadithBookmark> {
  @override
  final int typeId = 4;

  @override
  HadithBookmark read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return HadithBookmark(
      hadithId: fields[0] as int,
      categoryId: fields[1] as String,
      bangla: fields[2] as String,
      reference: fields[3] as String,
      timestamp: fields[4] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, HadithBookmark obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.hadithId)
      ..writeByte(1)
      ..write(obj.categoryId)
      ..writeByte(2)
      ..write(obj.bangla)
      ..writeByte(3)
      ..write(obj.reference)
      ..writeByte(4)
      ..write(obj.timestamp);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HadithBookmarkAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
