import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/firebase_tag_repository.dart';
import 'data/tag_repository.dart';
import 'firebase_options.dart';
import 'pages/tags_page.dart';
import 'state/tag_store.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

void main() async{
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.backgroundDeep,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

   await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // ── Firebase seam ────────────────────────────────────────────────────────
    final database = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL:
        'https://blerssi-default-rtdb.asia-southeast1.firebasedatabase.app',
  );

  final TagRepository repository = FirebaseTagRepository(database);

  runApp(RssiTrackerApp(store: TagStore(repository)));
}

class RssiTrackerApp extends StatelessWidget {
  const RssiTrackerApp({super.key, required this.store});

  final TagStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RSSI Tracker',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: TagsPage(store: store),
    );
  }
}
