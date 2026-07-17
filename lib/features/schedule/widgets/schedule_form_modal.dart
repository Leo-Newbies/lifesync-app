// lib/features/schedule/widgets/schedule_form_modal.dart
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lifesync/models/schedule_session.dart';
import '../../../core/services/firestore_services.dart';
import '../../../core/services/notification_service.dart';

class ScheduleFormModal extends StatefulWidget {
  final ScheduleSession? session;

  const ScheduleFormModal({super.key, this.session});

  @override
  State<ScheduleFormModal> createState() => _ScheduleFormModalState();
}

class _ScheduleFormModalState extends State<ScheduleFormModal> {
  late TextEditingController _titleController;
  late String _selectedCategory;
  late DateTime _selectedDateTime;

  // 🟩 SINKRONISASI KATEGORI (Kerja Kelompok Dihapus Total)
  final List<String> _daftarKategori = [
    'Olahraga',
    'Meeting',
    'Belajar',
    'Kesehatan',
    'Hiburan / Me-Time',
    'Lainnya',
  ];

  @override
  void initState() {
    super.initState();
    final isEdit = widget.session != null;
    _titleController = TextEditingController(
      text: isEdit ? widget.session!.title : '',
    );

    // 🛡️ SAFEGUARD: Jika kategori data lama tidak ada di daftar baru, fallback otomatis ke 'Olahraga' agar tidak crash
    if (isEdit && _daftarKategori.contains(widget.session!.category)) {
      _selectedCategory = widget.session!.category;
    } else {
      _selectedCategory = 'Olahraga';
    }

    _selectedDateTime = isEdit
        ? widget.session!.dateTime
        : DateTime.now().add(const Duration(minutes: 30));
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
    );
    if (picked != null) {
      setState(() {
        _selectedDateTime = DateTime(
          _selectedDateTime.year,
          _selectedDateTime.month,
          _selectedDateTime.day,
          picked.hour,
          picked.minute,
        );
      });
    }
  }

  void _saveForm() async {
    if (_titleController.text.trim().isEmpty) return;

    final String uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    final box = await Hive.openBox<ScheduleSession>('schedule_box_$uid');
    final isEdit = widget.session != null;

    if (isEdit) {
      // 🟩 CANCEL LAMA DULU SEBELUM UPDATE
      await NotificationService.cancelScheduleNotification(widget.session!);
      debugPrint('📋 Cancelled old notifications for editing');

      widget.session!.title = _titleController.text.trim();
      widget.session!.category = _selectedCategory;
      widget.session!.dateTime = _selectedDateTime;
      await widget.session!.save();
      debugPrint('💾 Schedule updated in database');

      try {
        final String scheduleId = widget.session!.key.toString();
        await FirestoreService.syncSchedule(uid, widget.session!, scheduleId);
        debugPrint('☁️ Schedule updated in Firestore');
      } catch (e) {
        debugPrint('❌ Failed to update schedule in Firestore: $e');
      }

      // RESCHEDULE DENGAN DATA BARU
      await NotificationService.scheduleTripleGuardNotification(
        widget.session!,
      );
      debugPrint('📋 Rescheduled notifications with new time');
    } else {
      final newSchedule = ScheduleSession(
        title: _titleController.text.trim(),
        dateTime: _selectedDateTime,
        category: _selectedCategory,
        isCompleted: false,
        note: '',
      );

      final int primaryKey = await box.add(newSchedule);
      debugPrint('💾 New schedule added to database with key: $primaryKey');

      try {
        final String scheduleId = primaryKey.toString();
        await FirestoreService.syncSchedule(uid, newSchedule, scheduleId);
        debugPrint('☁️ New schedule synced to Firestore');
      } catch (e) {
        debugPrint('❌ Failed to sync new schedule to Firestore: $e');
      }

      // SCHEDULE NOTIFIKASI UNTUK YANG BARU
      await NotificationService.scheduleTripleGuardNotification(newSchedule);
      debugPrint('📋 Notifications scheduled for new schedule');
    }

    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.only(
        top: 24,
        left: 24,
        right: 24,
        bottom:
            MediaQuery.of(context).viewInsets.bottom +
            (bottomPadding > 0 ? bottomPadding + 24 : 32),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.session != null
                ? 'Edit Jadwal'
                : 'Tambah Jadwal Aktivitas Baru',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _titleController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Nama Aktivitas / Jadwal',
              labelStyle: const TextStyle(color: Colors.grey),
              filled: true,
              fillColor: const Color(0xFF1E2238),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _selectedCategory,
            dropdownColor: const Color(0xFF141624),
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Kategori Goals',
              labelStyle: const TextStyle(color: Colors.grey),
              filled: true,
              fillColor: const Color(0xFF1E2238),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
            ),
            items: _daftarKategori.map((String value) {
              return DropdownMenuItem<String>(value: value, child: Text(value));
            }).toList(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedCategory = val);
            },
          ),
          const SizedBox(height: 16),
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            tileColor: const Color(0xFF1E2238),
            leading: const Icon(
              Icons.access_time_filled_rounded,
              color: Color(0xFF3C5CE8),
            ),
            title: const Text(
              'Jam Pelaksanaan',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            subtitle: Text(
              "${_selectedDateTime.hour.toString().padLeft(2, '0')}:${_selectedDateTime.minute.toString().padLeft(2, '0')} WIB",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            trailing: const Icon(
              Icons.edit_calendar_rounded,
              color: Colors.white54,
            ),
            onTap: () => _pickTime(context),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF22C55E),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              onPressed: _saveForm,
              child: const Text(
                'Simpan ke Universal Goals',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
