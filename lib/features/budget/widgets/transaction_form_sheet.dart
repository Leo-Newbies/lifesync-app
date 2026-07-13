// lib/features/budget/widgets/transaction_form_sheet.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // 🟩 Wajib diimpor untuk menggunakan TextInputFormatter
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lifesync/models/budget_session.dart';
import 'package:lifesync/core/services/firestore_services.dart';

class TransactionFormSheet extends StatefulWidget {
  final BuggetSession? budgetItem;

  const TransactionFormSheet({super.key, this.budgetItem});

  @override
  State<TransactionFormSheet> createState() => _TransactionFormSheetState();
}

class _TransactionFormSheetState extends State<TransactionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _amountController;
  late TextEditingController _noteController;
  late bool _isExpense;
  late String _selectedCategory;

  final List<String> _expenseCategories = [
    'Makanan & Minuman',
    'Transportasi & Kendaraan',
    'Belanja Harian',
    'Tagihan & Utilitas',
    'Hiburan & Hiburan',
    'Lainnya'
  ];

  final List<String> _incomeCategories = [
    'Gaji & Bonus',
    'Investasi',
    'Pemberian / Hadiah',
    'Lainnya'
  ];

  @override
  void initState() {
    super.initState();
    final isEdit = widget.budgetItem != null;
    
    // 🟩 FORMAT ANGKA AWAL SAAT EDIT MODE (Mengubah angka mentah ke format titik IDR)
    String initialAmountText = '';
    if (isEdit) {
      String rawAmount = widget.budgetItem!.amount.toStringAsFixed(0);
      initialAmountText = rawAmount.replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (Match m) => '${m[1]}.',
      );
    }

    _amountController = TextEditingController(text: initialAmountText);
    _noteController = TextEditingController(text: isEdit ? widget.budgetItem!.note : '');
    _isExpense = isEdit ? widget.budgetItem!.isExpense : true;

    if (isEdit) {
      _selectedCategory = widget.budgetItem!.category;
    } else {
      _selectedCategory = _isExpense ? 'Makanan & Minuman' : 'Gaji & Bonus';
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _saveTransaction() async {
    if (!_formKey.currentState!.validate()) return;

    // 🟩 SANITISASI: Bersihkan karakter titik (.) sebelum melakukan parse double ke database
    final String cleanAmountStr = _amountController.text.replaceAll('.', '').trim();
    final double amount = double.parse(cleanAmountStr.isEmpty ? '0' : cleanAmountStr);
    
    final String note = _noteController.text.trim();
    final String uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    final box = await Hive.openBox<BuggetSession>('budget_box_$uid');
    
    final isEdit = widget.budgetItem != null;
    final String budgetId = isEdit 
        ? (widget.budgetItem!.key ?? DateTime.now().millisecondsSinceEpoch).toString()
        : DateTime.now().millisecondsSinceEpoch.toString();

    if (isEdit) {
      widget.budgetItem!.amount = amount;
      widget.budgetItem!.category = _selectedCategory;
      widget.budgetItem!.isExpense = _isExpense;
      widget.budgetItem!.note = note;
      await widget.budgetItem!.save();

      await FirestoreService.syncBudget(uid, widget.budgetItem!, budgetId);
    } else {
      final newBudget = BuggetSession(
        amount: amount,
        category: _selectedCategory,
        isExpense: _isExpense,
        date: DateTime.now(),
        note: note,
      );

      await box.put(budgetId, newBudget);
      await FirestoreService.syncBudget(uid, newBudget, budgetId);
    }

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final currentCategories = _isExpense ? _expenseCategories : _incomeCategories;

    if (!currentCategories.contains(_selectedCategory)) {
      _selectedCategory = currentCategories.first;
    }

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color textColor = isDark ? Colors.white : const Color(0xFF1A1D26);
    final Color labelColor = isDark ? Colors.grey : Colors.black54;
    final Color inputFillColor = isDark ? const Color(0xFF252545) : const Color(0xFFEEEEF4);
    final Color dropdownBgColor = isDark ? const Color(0xFF1A1A2E) : Colors.white;

    return Padding(
      padding: EdgeInsets.only(
        top: 24,
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + (bottomPadding > 0 ? bottomPadding + 24 : 32),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.budgetItem != null ? 'Edit Transaksi' : 'Catat Keuangan Baru',
              style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            
            // CHOICE CHIP (PENGELUARAN / PEMASUKAN)
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Pengeluaran')),
                    selected: _isExpense,
                    selectedColor: Colors.redAccent.withOpacity(0.2),
                    backgroundColor: isDark ? Colors.white10 : Colors.black.withOpacity(0.04),
                    labelStyle: TextStyle(color: _isExpense ? Colors.redAccent : labelColor),
                    onSelected: (val) {
                      setState(() {
                        _isExpense = true;
                        _selectedCategory = _expenseCategories.first;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Pemasukan')),
                    selected: !_isExpense,
                    selectedColor: Colors.green.withOpacity(0.2),
                    backgroundColor: isDark ? Colors.white10 : Colors.black.withOpacity(0.04),
                    labelStyle: TextStyle(color: !_isExpense ? Colors.greenAccent : labelColor),
                    onSelected: (val) {
                      setState(() {
                        _isExpense = false;
                        _selectedCategory = _incomeCategories.first;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // INPUT NOMINAL SALDO (SUDAH LIVE FORMAT RUPIAH TITIK)
            TextFormField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              style: TextStyle(color: textColor),
              // 🟩 ATURAN FORMATTER INPUT LIVE RUPIAH TITIK
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly, // Hanya terima ketikan angka
                RupiahThousandsFormatter(), // Jalankan logic titik pemisah ribuan
              ],
              decoration: InputDecoration(
                labelText: 'Nominal Saldo (Rp)',
                labelStyle: TextStyle(color: labelColor),
                filled: true,
                fillColor: inputFillColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
              validator: (val) => val == null || val.trim().isEmpty ? 'Nominal tidak boleh kosong' : null,
            ),
            const SizedBox(height: 16),

            // DROPDOWN KATEGORI
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              dropdownColor: dropdownBgColor,
              style: TextStyle(color: textColor),
              decoration: InputDecoration(
                labelText: 'Kategori Finansial',
                labelStyle: TextStyle(color: labelColor),
                filled: true,
                fillColor: inputFillColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
              items: currentCategories.map((String value) {
                return DropdownMenuItem<String>(
                  value: value, 
                  child: Text(value, style: TextStyle(color: textColor))
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedCategory = val);
              },
            ),
            const SizedBox(height: 16),

            // CATATAN (NOTE)
            TextFormField(
              controller: _noteController,
              style: TextStyle(color: textColor),
              decoration: InputDecoration(
                labelText: 'Catatan Singkat (Opsional)',
                labelStyle: TextStyle(color: labelColor),
                filled: true,
                fillColor: inputFillColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 28),

            // TOMBOL SIMPAN
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: _saveTransaction,
                child: const Text('Simpan & Sinkronkan Akun', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 🟩 CLASS FORMATTER KHUSUS PEMISAH RIBUAN PURE DART REGEX (ANTI CRASH)
class RupiahThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) {
      return newValue.copyWith(text: '');
    }

    // Bersihkan karakter selain angka digit murni
    String digitsOnly = newValue.text.replaceAll(RegExp(r'[^\d]'), '');

    // Format string angka dengan menyisipkan tanda titik (.) setiap 3 digit dari belakang
    String formatted = digitsOnly.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );

    // Kembalikan teks baru lengkap dengan posisi cursor tetap berada di paling kanan teks
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}