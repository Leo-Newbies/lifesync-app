import 'package:flutter/material.dart';

class SmartAnalysisWidget extends StatelessWidget {
  final String financialStatus;
  final Color statusColor;
  final double maxCategoryAmount;
  final String displayCategory;

  const SmartAnalysisWidget({
    super.key,
    required this.financialStatus,
    required this.statusColor,
    required this.maxCategoryAmount,
    required this.displayCategory,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Card Status Finansial (Sudah dibersihkan kurung tutup siluman)
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            height: 75,
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A2E),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Status Dompet',
                  style: TextStyle(color: Colors.grey, fontSize: 11),
                ),
                const SizedBox(height: 4),
                Text(
                  financialStatus,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        
        // Card Detektor Keborosan
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            height: 75,
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A2E),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Paling Boros di',
                  style: TextStyle(color: Colors.grey, fontSize: 11),
                ),
                const SizedBox(height: 4),
                Text(
                  maxCategoryAmount > 0
                      ? "$displayCategory\n(Rp ${maxCategoryAmount.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')})"
                      : "Belum Ada",
                  style: const TextStyle(
                    color: Colors.redAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}