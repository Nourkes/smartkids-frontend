// lib/screens/admin/admin_dashboard.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:smartkids_clean/screens/admin/globalstat.dart';
import 'package:smartkids_clean/screens/emploi_classe_annee_page.dart';
import 'package:smartkids_clean/screens/emploi_classe_annee_page.dart';
import 'package:smartkids_clean/screens/event_create_page.dart';
import 'package:smartkids_clean/screens/generate_emplois_page.dart';
import '../../services/auth_service.dart';
import '../student_management_page.dart'; // 👈 import
import '../parent_management_page.dart';
import '../event_create_page.dart';
import '../teacher_management_page.dart';
import '../weekly_menu_admin_page.dart';
import '../generate_emplois_page.dart';


import '../activites_page.dart';
import '../activites_admin_page.dart';
import 'package:smartkids_clean/screens/admin/financial_overview_screen.dart';

import 'admin_inscriptions_page.dart';
class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});
  static const String route = '/admin/dashboard';

  static const _lavender = Color(0xFFA19AD3);
  static const _yellow = Color(0xFFFFFF74);

  @override
  Widget build(BuildContext context) {
    // 👇 on définit les items et on donne un onTap juste pour "Students"
    final items = <_DashItem>[
      _DashItem(
        label: 'Dashboard',
        iconPath: 'assets/icons/admin/dashboard.png',
        onTap: () => Navigator.of(context).pushNamed(GlobalStatPage.route),
      ),      _DashItem(
        label: 'Students',
        iconPath: 'assets/icons/admin/students.png',
        onTap: () => Navigator.of(context).pushNamed(StudentManagementPage.route),
      ),
      _DashItem(label: 'Teachers',
        iconPath: 'assets/icons/admin/teachers.png',
        onTap: () => Navigator.of(context).pushNamed(TeacherManagementPage.route),
      ),
      _DashItem(label: 'Parent',
        iconPath: 'assets/icons/admin/parents.png',
        onTap: () => Navigator.of(context).pushNamed(ParentManagementPage.route),),
      _DashItem(label: 'Activites',
        iconPath: 'assets/icons/admin/activite.png',
    onTap: () => Navigator.of(context).pushNamed(ActivitesAdminPage.route),),

      _DashItem(label: 'Finance',
        iconPath: 'assets/icons/admin/finance.png',
    onTap: () => Navigator.of(context).pushNamed(FinancialOverviewScreen.route),),


      _DashItem(label: 'Emploi',
        iconPath: 'assets/icons/admin/calender.png',
    onTap: () => Navigator.of(context).pushNamed(EmploiClasseAnneePage.route),),

      _DashItem(label: 'Inscription',
        iconPath: 'assets/icons/admin/inscription.png',
        onTap: () => Navigator.of(context).pushNamed(AdminInscriptionsPage.route),),
      _DashItem(label: 'Menu',
        iconPath: 'assets/icons/admin/cantine.png',
        onTap: () => Navigator.of(context).pushNamed(WeeklyMenuAdminPage.route),),



    ];

    return Scaffold(
      backgroundColor: _lavender,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
              ),
              Row(
                children: [
                  const CircleAvatar(
                    radius: 22,
                    backgroundImage: AssetImage('assets/placeholder/avatar.png'),
                    backgroundColor: Colors.white24,
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Nour keskes',
                          style: GoogleFonts.outfit(
                              fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white)),
                      Text('Administrative',
                          style: GoogleFonts.outfit(fontSize: 13, color: Colors.white70)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.only(top: 8),
                  physics: const BouncingScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 18,
                    crossAxisSpacing: 18,
                    mainAxisExtent: 150,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final it = items[i];
                    return _DashCircle(
                      label: it.label,
                      iconPath: it.iconPath, // 👈 IMPORTANT
                      onTap: it.onTap,
                    );

                  },
                ),
              ),
              Center(
                child: TextButton(
                  onPressed: () => context.read<AuthService>().logout(),
                  child: Text('Logout',
                      style: GoogleFonts.outfit(
                          fontSize: 16, fontWeight: FontWeight.w600, color: _yellow)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashCircle extends StatelessWidget {
  const _DashCircle({required this.label, this.iconPath, this.onTap});
  final String label;
  final String? iconPath;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final labelStyle = GoogleFonts.outfit(
        fontSize: 16, fontWeight: FontWeight.w500, color: Colors.white, height: 1.2);

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 105, height: 105,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
            alignment: Alignment.center,
            child: iconPath == null
                ? const Icon(Icons.image_outlined, size: 36, color: Colors.black54)
                : Image.asset(iconPath!, width: 48, height: 48, fit: BoxFit.contain),
          ),
          const SizedBox(height: 10),
          Text(label, textAlign: TextAlign.center, style: labelStyle),
        ],
      ),
    );
  }
}

class _DashItem {
  const _DashItem({required this.label, this.iconPath, this.onTap});
  final String label;
  final String? iconPath;
  final VoidCallback? onTap;
}
