import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:calibre_fitness/main.dart';

void main() {
  testWidgets('profile setup is shown after local state restoration', (
    WidgetTester tester,
  ) async {
    const secureStorageChannel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, (call) async => null);
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(secureStorageChannel, null);
    });

    await tester.pumpWidget(const CalibreApp());
    await tester.pumpAndSettle();

    expect(find.text('Build a plan around you.'), findsOneWidget);
    expect(find.text('Create profile'), findsOneWidget);
    expect(find.text('Weight'), findsOneWidget);
  });
}
