import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart'; 
import 'package:lifesync/models/budget_session.dart';
import 'package:lifesync/core/services/firestore_services.dart';

import '../widgets/wallet_card_widget.dart';
import '../widgets/expense_progress_widget.dart';
import '../widgets/transaction_list_widget.dart';
import '../widgets/transaction_form_sheet.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  void _showDeleteConfirmation(BuildContext context, BuggetSession item) {
    showDialog(
      context: context,
      builder: (context) => AppAlertDialog(item: item),
    );
  }

  void _openTransactionBottomSheet(BuildContext context, {BuggetSession? budgetItem}) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1A1A2E) : Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => TransactionFormSheet(budgetItem: budgetItem),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String userId = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    final String dynamicBudgetBox = 'budget_box_$userId';

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bgColor = isDark ? const Color(0xFF0F0F1E) : const Color(0xFFF4F6FA);
    final Color textColor = isDark ? Colors.white : const Color(0xFF1A1D26);

    return FutureBuilder<Box<BuggetSession>>(
      future: Hive.openBox<BuggetSession>(dynamicBudgetBox),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: bgColor,
            body: const Center(child: CircularProgressIndicator(color: Colors.orange)),
          );
        }

        if (!snapshot.hasData) {
          return Scaffold(
            backgroundColor: bgColor,
            body: const Center(child: Text('Gagal memuat database dompet.', style: TextStyle(color: Colors.red))),
          );
        }

        final Box<BuggetSession> budgetBox = snapshot.data!;

        return Scaffold(
          backgroundColor: bgColor, 
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            iconTheme: IconThemeData(color: textColor),
            title: Text(
              'Manajemen Budget', 
              style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
          body: ValueListenableBuilder(
            valueListenable: budgetBox.listenable(),
            builder: (context, Box<BuggetSession> box, _) {
              double totalIncome = 0;
              double totalExpense = 0;
              final DateTime now = DateTime.now();

              for (var item in box.values) {
                if (item.date.month == now.month && item.date.year == now.year) {
                  if (item.isExpense) {
                    totalExpense += item.amount;
                  } else {
                    totalIncome += item.amount;
                  }
                }
              }

              double totalBalance = totalIncome - totalExpense;
              List<double> dailyExpenses = List.generate(7, (index) => 0.0);
              List<DateTime> last7Days = List.generate(7, (index) => DateTime.now().subtract(Duration(days: index)));

              for (var item in box.values) {
                if (item.isExpense) {
                  for (int i = 0; i < 7; i++) {
                    if (item.date.day == last7Days[i].day &&
                        item.date.month == last7Days[i].month &&
                        item.date.year == last7Days[i].year) {
                      dailyExpenses[i] += item.amount;
                    }
                  }
                }
              }

              double maxDailyExpense = dailyExpenses.reduce((curr, next) => curr > next ? curr : next);
              if (maxDailyExpense == 0) maxDailyExpense = 1.0;
              
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    WalletCardWidget(totalBalance: totalBalance, totalIncome: totalIncome, totalExpense: totalExpense),
                    const SizedBox(height: 24),
                    ExpenseProgressWidget(
                      dailyExpenses: dailyExpenses,
                      last7Days: last7Days,
                      maxDailyExpense: maxDailyExpense,
                    ),
                    const SizedBox(height: 24),
                                                                                  
                    Text(
                      'Riwayat Transaksi Bulan Ini', 
                      style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    
                    TransactionListWidget(
                      box: box, 
                      onEdit: (ctx, item) => _openTransactionBottomSheet(ctx, budgetItem: item),
                      onDelete: (ctx, item) => _showDeleteConfirmation(ctx, item),
                    ),
                    const SizedBox(height: 100), 
                  ],
                ),
              );
            },
          ),
          floatingActionButton: null, 
        );
      },
    );
  }
}

class AppAlertDialog extends StatelessWidget {
  final BuggetSession item;
  const AppAlertDialog({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color dialogBg = isDark ? const Color(0xFF1A1A2E) : Colors.white;
    final Color titleColor = isDark ? Colors.white : const Color(0xFF1A1D26);
    final Color contentColor = isDark ? Colors.grey : Colors.black54;

    return AlertDialog(
      backgroundColor: dialogBg,
      title: Text('Hapus Transaksi', style: TextStyle(color: titleColor, fontWeight: FontWeight.bold)),
      content: Text('Apakah kamu yakin ingin menghapus riwayat ini?', style: TextStyle(color: contentColor)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        TextButton(
          onPressed: () async {
            final scaffoldMessenger = ScaffoldMessenger.of(context);
            final double screenHeight = MediaQuery.of(context).size.height;
            final String uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
            final Box<BuggetSession> activeBox = await Hive.openBox<BuggetSession>('budget_box_$uid');

            dynamic targetKey;
            for (var key in activeBox.keys) {
              final current = activeBox.get(key);
              if (current != null && 
                  current.amount == item.amount && 
                  current.note == item.note && 
                  current.date.millisecondsSinceEpoch == item.date.millisecondsSinceEpoch) {
                targetKey = key;
                break;
              }
            }

            final finalKey = targetKey ?? item.key;

            if (finalKey != null) {
              await FirestoreService.deleteFromCloud(uid, 'budget', finalKey.toString());
              await activeBox.delete(finalKey);
            }

            if (context.mounted) {
              Navigator.pop(context);
              
              // 🟩 AMANKAN KONDISI SEBELUM SHOW SNACKBAR
              scaffoldMessenger.showSnackBar(
                SnackBar(
                  content: const SafeArea(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 2.0),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Transaksi berhasil dihapus dari dompet!',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  backgroundColor: Colors.redAccent,
                  behavior: SnackBarBehavior.floating,
                  dismissDirection: DismissDirection.up,
                  margin: EdgeInsets.only(
                    bottom: screenHeight - 120, 
                    left: 16,
                    right: 16,
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  duration: const Duration(seconds: 3),
                ),
              );
            }
          },
          child: const Text('Hapus', style: TextStyle(color: Colors.redAccent)),
        ),
      ],
    );
  }
}