import 'package:attendix/core/services/native/document_opener.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('de.attendix/open_document');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('Mac app hands the file to the native opener (brings the app to the front)', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    MethodCall? sent;
    messenger.setMockMethodCallHandler(channel, (call) async {
      sent = call;
      return true;
    });

    final opened = await openDocumentInApp(Uri.file('/Users/x/Downloads/Attendix Noten/A/1 Werk/Partitur.sib'));

    expect(opened, isTrue);
    expect(sent?.method, 'open');
    expect(sent?.arguments, {'path': '/Users/x/Downloads/Attendix Noten/A/1 Werk/Partitur.sib'});
  });
}
