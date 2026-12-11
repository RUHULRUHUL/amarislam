import 'dart:async';

import 'package:amarislam/core/app_log.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

/// Tracks whether the device has a network. Never blocks startup: the app
/// assumes it is online until told otherwise.
class ConnectivityService extends GetxService {
  ConnectivityService({
    Stream<List<ConnectivityResult>>? changes,
    Future<List<ConnectivityResult>> Function()? check,
  }) : _changes = changes,
       _check = check;

  final Stream<List<ConnectivityResult>>? _changes;
  final Future<List<ConnectivityResult>> Function()? _check;
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  final isOnline = true.obs;

  @override
  void onInit() {
    super.onInit();
    _subscription = (_changes ?? Connectivity().onConnectivityChanged).listen(
      _update,
      onError: (Object e) => AppLog.error('connectivity', e),
    );
    _checkNow();
  }

  Future<void> _checkNow() async {
    try {
      _update(await (_check ?? Connectivity().checkConnectivity)());
    } catch (e) {
      AppLog.error('connectivity', e);
    }
  }

  void _update(List<ConnectivityResult> results) {
    isOnline.value = results.any((r) => r != ConnectivityResult.none);
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
