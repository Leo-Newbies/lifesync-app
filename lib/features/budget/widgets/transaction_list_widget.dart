// lib/features/budget/widgets/transaction_list_widget.dart
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:lifesync/models/budget_session.dart';
import 'package:intl/intl.dart';

class TransactionListWidget extends StatelessWidget {
  final Box<BuggetSession> box;
  final Function(BuildContext, BuggetSession) onEdit;
  final Function(BuildContext, BuggetSession) onDelete;

  const TransactionListWidget({
    super.key,
    required this.box,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    // 🟩 DETEKSI TEMA LIVE APLIKASI
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Konfigurasi warna dinamis tabel keuangan agar ikut menjadi putih di White Mode
    final Color cardBg = isDark ? const Color(0xFF1E1E30) : Colors.white;
    final Color titleTextColor = isDark ? Colors.white : const Color(0xFF1A1D26);
    final Color noteTextColor = isDark ? Colors.white60 : Colors.black54;

    final DateTime now = DateTime.now();
    final List<BuggetSession> currentMonthItems = box.values
      .cast<BuggetSession>()
      .where((item) {
      return item.date.month == now.month && item.date.year == now.year;
    }).toList();      

    currentMonthItems.sort((a, b) => b.date.compareTo(a.date)); // Urutkan dari terbaru ke terlama

    if (currentMonthItems.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 32.0),
        child: Center(
          child: Text(
            'Belum ada transaksi di bulan ini.',
            style: TextStyle(color: noteTextColor, fontSize: 14),
          ),
        ),
      );
    }

    final currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: currentMonthItems.length,
      itemBuilder: (context, index) {
        final item = currentMonthItems[index];

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg, // 🟩 Menjadi putih bersih jika White Mode disetel
            borderRadius: BorderRadius.circular(18),
            boxShadow: isDark ? [] : [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Row(
            children: [
              // Indikator panah pemasukan / pengeluaran
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: item.isExpense 
                      ? Colors.redAccent.withOpacity(0.1) 
                      : Colors.greenAccent.withOpacity(0.1),
                ),
                child: Icon(
                  item.isExpense ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                  color: item.isExpense ? Colors.redAccent : Colors.greenAccent,
                  size: 18,
                ),
              ),
              const SizedBox(width: 14),

              // Tulisan Kategori & Catatan (Mendatar rapi & responsif)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.category,
                      style: TextStyle(
                        color: titleTextColor, // Otomatis hitam di White Mode
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (item.note.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.note,
                        style: TextStyle(color: noteTextColor, fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ]
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Angka Uang Rupiah IDR
              Text(
                '${item.isExpense ? "-" : "+"} Rp ${currencyFormat.format(item.amount).replaceAll('Rp', '').trim()}',
                style: TextStyle(
                  color: item.isExpense ? Colors.redAccent : const Color(0xFF22C55E),
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(width: 4),

              // Tombol Aksi Edit
              IconButton(
                icon: const Icon(Icons.edit_rounded, color: Colors.blueAccent, size: 18),
                onPressed: () => onEdit(context, item),
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(8),
              ),
              
              // Tombol Aksi Hapus
              IconButton(
                icon: const Icon(Icons.delete_rounded, color: Colors.redAccent, size: 18),
                onPressed: () => onDelete(context, item),
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(8),
              ),
            ],
          ),
        );
      },
    );
  }
}