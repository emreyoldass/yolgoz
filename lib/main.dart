import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yolgoz/app/app.dart';
import 'package:yolgoz/core/supabase/supabase_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final SupabaseBootstrapResult bootstrap =
      await SupabaseBootstrap.initialize();
  runApp(
    ProviderScope(
      overrides: bootstrap.providerOverrides(),
      child: const YolGozApp(),
    ),
  );
}
