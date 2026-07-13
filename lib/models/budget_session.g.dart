// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'budget_session.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class BuggetSessionAdapter extends TypeAdapter<BuggetSession> {
  @override
  final int typeId = 2;

  @override
  BuggetSession read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return BuggetSession(
      amount: fields[0] as double,
      category: fields[1] as String,
      isExpense: fields[2] as bool,
      date: fields[3] as DateTime,
      note: fields[4] as String,
    );
  }

  @override
  void write(BinaryWriter writer, BuggetSession obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.amount)
      ..writeByte(1)
      ..write(obj.category)
      ..writeByte(2)
      ..write(obj.isExpense)
      ..writeByte(3)
      ..write(obj.date)
      ..writeByte(4)
      ..write(obj.note);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BuggetSessionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
