import 'package:flutter/material.dart';
import 'models/user_role.dart';
import 'screens/pet_parent/petparent_dashboard.dart';
import 'screens/vet/vet_dashboard.dart';
import 'screens/admin/admin_dashboard.dart';

class MainDashboard extends StatelessWidget {
  final UserRole role;
  const MainDashboard({required this.role, super.key});

  @override
  Widget build(BuildContext context) {
    switch (role) {
      case UserRole.petParent:
        return const PetParentDashboard();
      case UserRole.vet:
        return const VetDashboard();
      case UserRole.admin:
        return const AdminDashboard();
    }
  }
}
