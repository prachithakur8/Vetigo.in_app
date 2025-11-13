enum UserRole { petParent, vet, admin }

UserRole getUserRole(String role) {
  switch (role.toLowerCase()) {
    case 'vet':
      return UserRole.vet;
    case 'admin':
      return UserRole.admin;
    default:
      return UserRole.petParent;
  }
}
