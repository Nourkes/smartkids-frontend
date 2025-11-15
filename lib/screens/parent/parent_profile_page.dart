import 'package:flutter/material.dart';

class ParentProfilePage extends StatelessWidget {
  const ParentProfilePage({super.key});
  static const route = '/parent/profile';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil parent')),
      body: const Center(
        child: Text('TODO: infos parent + contacts d’urgence, etc.'),
      ),
    );
  }
}
