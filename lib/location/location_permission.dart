import 'package:geolocator/geolocator.dart';

bool _askedThisSession = false;

/// Whether the app may show the user's position on a map.
///
/// Asks for the permission at most once per app session, so reopening a
/// video after a refusal does not prompt again. Android stops asking by
/// itself after the second refusal.
Future<bool> requestLocationPermission() async {
  try {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && !_askedThisSession) {
      _askedThisSession = true;
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  } on Exception {
    return false;
  }
}
