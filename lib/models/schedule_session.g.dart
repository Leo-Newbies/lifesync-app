// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'schedule_session.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ScheduleSessionAdapter extends TypeAdapter<ScheduleSession> {
  @override
  final int typeId = 3;

  @override
  ScheduleSession read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ScheduleSession(
      title: fields[0] as String,
      dateTime: fields[1] as DateTime,
      category: fields[2] as String,
      isCompleted: fields[3] as bool,
      note: fields[4] as String,
    );
  }

  @override
  void write(BinaryWriter writer, ScheduleSession obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.title)
      ..writeByte(1)
      ..write(obj.dateTime)
      ..writeByte(2)
      ..write(obj.category)
      ..writeByte(3)
      ..write(obj.isCompleted)
      ..writeByte(4)
      ..write(obj.note);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ScheduleSessionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
