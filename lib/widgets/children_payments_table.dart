import 'package:flutter/material.dart';
import '../services/payment_stats_service.dart';

class ChildrenPaymentsTable extends StatelessWidget {
  final List<ChildPaymentStatus> payments;
  const ChildrenPaymentsTable({
    Key? key,
    required this.payments,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: payments
          .map((child) => _PaymentCard(child: child))
          .toList(),
    );
  }
}

/// ===================
/// CARTE PAIEMENT (MENU STYLE)
/// ===================
class _PaymentCard extends StatelessWidget {
  final ChildPaymentStatus child;
  const _PaymentCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final bool isPaid = child.isPaid;
    final bool isPending = child.isPending;

    final Color borderColor = isPaid
        ? const Color(0xFFA1D6CB) // mint
        : isPending
        ? Colors.orange
        : const Color(0xFFFF8383); // pink

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 1.4),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// HEADER
          Row(
            children: [
              Expanded(
                child: Text(
                  child.nomComplet,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2D3748),
                  ),
                ),
              ),
              _StatusBadge(child: child),
            ],
          ),

          const SizedBox(height: 14),

          /// INFOS
          Row(
            children: [
              _InfoItem(
                icon: Icons.calendar_today_outlined,
                label: 'Date de paiement',
                value: child.datePaiement ?? 'N/A',
              ),
              const SizedBox(width: 16),
              _InfoItem(
                icon: Icons.payments_outlined,
                label: 'Montant payé',
                value: '${child.totalPaye.toStringAsFixed(2)} DT',
              ),
            ],
          ),

          if (child.totalEnAttente > 0) ...[
            const SizedBox(height: 10),
            _InfoItem(
              icon: Icons.pending_actions_outlined,
              label: 'En attente',
              value: '${child.totalEnAttente.toStringAsFixed(2)} DT',
            ),
          ],
        ],
      ),
    );
  }
}

/// ===================
/// STATUS BADGE
/// ===================
class _StatusBadge extends StatelessWidget {
  final ChildPaymentStatus child;
  const _StatusBadge({required this.child});

  @override
  Widget build(BuildContext context) {
    Color color;

    if (child.isPaid) {
      color = const Color(0xFFA1D6CB);
    } else if (child.isPending) {
      color = Colors.orange;
    } else {
      color = const Color(0xFFFF8383);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        child.statutPaiement,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// ===================
/// INFO ITEM
/// ===================
class _InfoItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.black45),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.black54,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2D3748),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
/// ===============================
/// VERSION MOBILE (même logique)
/// ===============================
class ChildrenPaymentsList extends StatelessWidget {
  final List<ChildPaymentStatus> payments;

  const ChildrenPaymentsList({
    Key? key,
    required this.payments,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: payments
          .map((child) => _PaymentCard(child: child))
          .toList(),
    );
  }
}
