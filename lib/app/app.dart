import 'package:amarislam/app/routes.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: false,
      child: ScreenUtilInit(
        designSize: const Size(640, 960),
        minTextAdapt: true,
        builder: (context, child) => GetMaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Amar Islam',
          theme: AppTheme.light,
          initialRoute: Routes.splashScreen,
          getPages: Routes.pages,
          unknownRoute: Routes.unknown,
        ),
      ),
    );
  }
}
