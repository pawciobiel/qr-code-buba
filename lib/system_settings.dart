import 'package:flutter/services.dart';

const _channel = MethodChannel('io.github.pawciobiel.buba/settings');

/// Opens the settings page of this app, where the user can allow the camera.
Future<void> openAppSettings() => _channel.invokeMethod<void>('open');

/// Whether the user can pay for the data, for example on a mobile network.
/// If the phone does not tell, the answer is yes.
Future<bool> isMetered() async {
  try {
    return await _channel.invokeMethod<bool>('isMetered') ?? true;
  } on PlatformException {
    return true;
  } on MissingPluginException {
    return true;
  }
}
