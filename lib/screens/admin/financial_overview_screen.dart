import 'package:flutter/material.dart';
import '../../services/payment_stats_service.dart';
import '../../services/api_client.dart';
import '../../widgets/admin_top_bar.dart';
import '../../widgets/revenue_card.dart';
import '../../widgets/children_payments_table.dart';

class FinancialOverviewScreen extends StatefulWidget {
  static const String route = '/admin/financial-overview';
  const FinancialOverviewScreen({Key? key}) : super(key: key);

  @override
  State<FinancialOverviewScreen> createState() =>
      _FinancialOverviewScreenState();
}

class _FinancialOverviewScreenState extends State<FinancialOverviewScreen> {
  // 🎨 Palette (identique aux autres écrans)
  static const kLavender = Color(0xFFA19AD3);
  static const kMint = Color(0xFFA1D6CB);
  static const kPink = Color(0xFFFF8383);
  static const kBg = Color(0xFFF9F9FB);
  static const kShadow = Color(0x12000000);
  PaymentFilter _activeFilter = PaymentFilter.all;
  List<ChildPaymentStatus> get _filteredPayments {
    if (_financialData == null) return [];

    switch (_activeFilter) {
      case PaymentFilter.paid:
        return _financialData!.childrenPayments
            .where((c) => c.isPaid)
            .toList();

      case PaymentFilter.pending:
        return _financialData!.childrenPayments
            .where((c) => c.isPending)
            .toList();

      case PaymentFilter.unpaid:
        return _financialData!.childrenPayments
            .where((c) => !c.isPaid && !c.isPending)
            .toList();

      case PaymentFilter.all:
      default:
        return _financialData!.childrenPayments;
    }
  }

  late PaymentStatsService _statsService;
  bool _isLoading = true;
  String? _errorMessage;
  FinancialOverview? _financialData;

  @override
  void initState() {
    super.initState();
    _statsService = PaymentStatsService(ApiClient());
    _loadFinancialData();
  }

  Future<void> _loadFinancialData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final data = await _statsService.fetchFinancialOverview();
      setState(() {
        _financialData = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: const AdminTopBar(
        title: 'Statistique financiéres',
      ),
      body: _buildBody(),
    );
  }

  /* ================= BODY ================= */

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: kLavender),
      );
    }

    if (_errorMessage != null) {
      return _buildErrorView();
    }

    if (_financialData == null) {
      return const Center(child: Text('Aucune donnée disponible'));
    }

    return RefreshIndicator(
      color: kLavender,
      onRefresh: _loadFinancialData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RevenueCard(revenue: _financialData!.revenue),

            const SizedBox(height: 24),

            _buildQuickStats(),

            const SizedBox(height: 28),

            const Text(
              'Détails des paiements',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: kLavender,
              ),
            ),

            const SizedBox(height: 16),

            // 👉 ON GARDE LA LOGIQUE EXACTE
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 768) {
                  return ChildrenPaymentsList(
                    payments: _filteredPayments,
                  );

                }
                return ChildrenPaymentsTable(
                  payments: _filteredPayments,
                );

              },
            ),
          ],
        ),
      ),
    );
  }

  /* ================= ERROR ================= */

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: kPink),
            const SizedBox(height: 16),
            const Text(
              'Erreur de chargement',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _loadFinancialData,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
              style: FilledButton.styleFrom(
                backgroundColor: kLavender,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /* ================= QUICK STATS ================= */

  Widget _buildQuickStats() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: kShadow,
            blurRadius: 10,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Résumé',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: kLavender,
            ),
          ),
          const SizedBox(height: 22),

          Row(
            children: [
              _StatBox(
                label: 'Total',
                value: _financialData!.totalChildren.toString(),
                color: const Color(0xFFA19AD3),
                icon: Icons.people_rounded,
                active: _activeFilter == PaymentFilter.all,
                onTap: () {
                  setState(() {
                    _activeFilter = PaymentFilter.all;
                  });
                },
              ),

              _StatBox(
                label: 'Payés',
                value: _financialData!.paidChildren.toString(),
                color: const Color(0xFFA1D6CB),
                icon: Icons.check_circle_rounded,
                active: _activeFilter == PaymentFilter.paid,
                onTap: () {
                  setState(() {
                    _activeFilter =
                    _activeFilter == PaymentFilter.paid
                        ? PaymentFilter.all
                        : PaymentFilter.paid;
                  });
                },
              ),

              _StatBox(
                label: 'En attente',
                value: _financialData!.pendingChildren.toString(),
                color: Colors.orange,
                icon: Icons.hourglass_top_rounded,
                active: _activeFilter == PaymentFilter.pending,
                onTap: () {
                  setState(() {
                    _activeFilter =
                    _activeFilter == PaymentFilter.pending
                        ? PaymentFilter.all
                        : PaymentFilter.pending;
                  });
                },
              ),

              _StatBox(
                label: 'Non payés',
                value: _financialData!.unpaidChildren.toString(),
                color: const Color(0xFFFF8383),
                icon: Icons.cancel_rounded,
                active: _activeFilter == PaymentFilter.unpaid,
                onTap: () {
                  setState(() {
                    _activeFilter =
                    _activeFilter == PaymentFilter.unpaid
                        ? PaymentFilter.all
                        : PaymentFilter.unpaid;
                  });
                },
              ),

            ],
          ),
        ],
      ),
    );
  }
}

/* ================= STAT BOX ================= */

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _StatBox({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          height: 142, // ✅ TOUTES LA MÊME TAILLE
          margin: const EdgeInsets.symmetric(horizontal: 6),
          child: Transform.scale(
            scale: active ? 1.06 : 1.0, // ✅ S’AGRANDIT SEULEMENT AU CLIC
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: color,
                  width: active ? 2.4 : 1.4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: active
                        ? color.withOpacity(0.25)
                        : const Color(0x12000000),
                    blurRadius: active ? 14 : 6,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: color, size: 26),
                  const SizedBox(height: 8),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2, // ✅ empêche explosion de taille
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}


enum PaymentFilter {
  all,
  paid,
  pending,
  unpaid,
}
