import '../../../../core/location_service.dart';
import '../../data/models/vault_container.dart';

class VaultSession {
  const VaultSession({required this.location, required this.container});

  final LocationSnapshot location;
  final VaultContainer container;
}
