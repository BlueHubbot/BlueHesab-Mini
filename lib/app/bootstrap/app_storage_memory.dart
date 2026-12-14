// T-075: app storage on the web demo (ADR-0009 §1: no finance data on web).
// Settings live in memory only and reset on reload.

import 'app_storage_base.dart';

/// Opens app storage: on web, an in-memory store.
Future<AppStorage> openAppStorage() async => AppStorage.memory();
