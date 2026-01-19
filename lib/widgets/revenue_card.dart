import 'package:flutter/material.dart';
import '../services/payment_stats_service.dart';

const Color kLavender = Color(0xFFA19AD3);
const Color kLavenderBg = Color(0xFFEDEBFA);
const Color kPink = Color(0xFFFF8383);
class RevenueCard extends StatelessWidget {
  final RevenueStatistics revenue;

  const RevenueCard({
    Key? key,
    required this.revenue,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
      decoration: BoxDecoration(
        color: kLavenderBg, // ✅ lavender clair pur
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: kLavender, // ✅ même couleur de bordure
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 10,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// Title
          const Text(
            'Total Income',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: kLavender,
            ),
          ),

          const SizedBox(height: 10),

          /// Amount
          Text(
            revenue.formattedTotalRevenue,
            style: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              color: Color(0xFF2D3748),
            ),
          ),

          const SizedBox(height: 14),

          /// Chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white, // clean
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  revenue.isIncreasing
                      ? Icons.trending_up_rounded
                      : Icons.trending_down_rounded,
                  size: 16,
                  color: kLavender,
                ),
                const SizedBox(width: 6),
                Text(
                  revenue.formattedPercentage,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: kLavender,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'Last 7 days',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
