import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'common/theme/app_theme.dart';
import 'core/cubit/visits_cubit.dart';
import 'data/database.dart';
import 'data/visit_repository.dart';
import 'views/visits/visits_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(FieldVisitsApp(repository: VisitRepository(AppDatabase())));
}

class FieldVisitsApp extends StatelessWidget {
  const FieldVisitsApp({
    required this.repository,
    this.now = DateTime.now,
    super.key,
  });

  final VisitRepository repository;
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Field Visits',
      theme: AppTheme.light,
      home: BlocProvider(
        create: (_) => VisitsCubit(repository, now: now),
        child: VisitsPage(repository: repository),
      ),
    );
  }
}
