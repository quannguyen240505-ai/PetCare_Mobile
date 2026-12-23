import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:petcare_mobile/app/app_dependencies.dart';
import 'package:petcare_mobile/app/router/session_router.dart';
import 'package:petcare_mobile/app/theme/app_theme.dart';
import 'package:petcare_mobile/shared/theme/layout_tokens.dart';

class PetCareApp extends StatelessWidget {
  const PetCareApp({super.key, this.dependencies});
  final AppDependencies? dependencies;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'PetCare',
    debugShowCheckedModeBanner: false,
    locale: const Locale('vi'),
    supportedLocales: const [Locale('vi')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: petCareTheme(),
    darkTheme: petCareTheme(brightness: Brightness.dark),
    home: dependencies == null
        ? const Scaffold(
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.large),
                  child: Text(
                    'Cấu hình API_BASE_URL chưa hợp lệ. Hãy kiểm tra cấu hình và chạy lại ứng dụng.',
                  ),
                ),
              ),
            ),
          )
        : SessionRouter(dependencies: dependencies!),
  );
}
