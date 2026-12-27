import 'package:shared/records.dart';

final class VehicleService({
  required final VehicleRecord vehicle,
  required final ServiceRecord service,
}) {
  this {
    if (service.vehicleId != vehicle.id) {
      throw ArgumentError.value(service, 'service', 'Service must belong to vehicle ${vehicle.id}');
    }
  }
}
