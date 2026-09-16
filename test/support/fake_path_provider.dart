import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

/// Points `getApplicationDocumentsDirectory()` at a real temp directory
/// for tests, since there's no OS-level app sandbox under `flutter test`.
/// Install with: PathProviderPlatform.instance = FakePathProvider(tempDirPath);
class FakePathProvider extends PathProviderPlatform {
  FakePathProvider(this.documentsPath);

  final String documentsPath;

  @override
  Future<String?> getApplicationDocumentsPath() async => documentsPath;
}
