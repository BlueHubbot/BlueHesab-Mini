// T-075: `openAppStorage()` for the running platform. Native targets
// (`dart:ffi` available) open the app database in the application-support
// directory (ADR-0003, OPEN_SOURCE_AUDIT §A `path_provider`); the web demo
// gets an in-memory store and never compiles drift native or
// `path_provider` (ADR-0009 §1).

export 'app_storage_base.dart';
export 'app_storage_memory.dart'
    if (dart.library.ffi) 'app_storage_native.dart';
