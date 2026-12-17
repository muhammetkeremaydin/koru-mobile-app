import '../../data/models/models.dart';

/// "Kurucu", "Yönetici", "Üye".
String roleLabel(GroupRole role) => switch (role) {
      GroupRole.owner => 'Kurucu',
      GroupRole.admin => 'Yönetici',
      GroupRole.member => 'Üye',
    };
