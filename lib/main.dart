import 'package:material_ui/material_ui.dart';

import 'repositories/local_expense_repository.dart';
import 'services/shared_preferences_key_value_store.dart';
import 'viewmodels/home_view_model.dart';
import 'views/home_view.dart';

void main() {
  final repository = LocalExpenseRepository(
    keyValueStore: const SharedPreferencesKeyValueStore(),
  );
  runApp(MyApp(viewModel: HomeViewModel(repository: repository)));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.viewModel});

  final HomeViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '门店费用簿',
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple)),
      home: HomeView(viewModel: viewModel),
    );
  }
}
