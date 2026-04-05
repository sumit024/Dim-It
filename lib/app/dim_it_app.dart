import 'package:flutter/material.dart';

import '../di/dim_app_scope.dart';
import '../presentation/pages/dimmer_home_page.dart';
import 'dim_it_theme.dart';

class DimItApp extends StatefulWidget {
  const DimItApp({super.key});

  @override
  State<DimItApp> createState() => _DimItAppState();
}

class _DimItAppState extends State<DimItApp> {
  late final DimAppScope _scope;

  @override
  void initState() {
    super.initState();
    _scope = DimAppScope.create();
  }

  @override
  void dispose() {
    _scope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dim It',
      debugShowCheckedModeBanner: false,
      theme: DimItTheme.dark,
      home: DimmerHomePage(viewModel: _scope.dimmerViewModel),
    );
  }
}
