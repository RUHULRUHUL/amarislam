import 'package:amarislam/core/connectivity_service.dart';
import 'package:amarislam/features/home/home_controller.dart';
import 'package:amarislam/features/quran/quran_controller.dart';
import 'package:get/get.dart';

class DependencyInjection extends Bindings {
  @override
  void dependencies() {
    Get.put(ConnectivityService(), permanent: true);
    // fenix: recreate after GetX disposes them along with a route.
    Get.lazyPut(() => HomeController(), fenix: true);
    Get.lazyPut(() => QuranController(), fenix: true);
  }
}
