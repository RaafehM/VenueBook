import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/presentation/screens/shell/shell_screen.dart';

void main() {
  List<Widget> _buildStubPages() {
    return List<Widget>.generate(
      ShellScreen.destinationCount,
      (index) => Center(child: Text('Page $index')),
    );
  }

  testWidgets('uses drawer navigation on compact widths', (tester) async {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.window.physicalSizeTestValue = const Size(400, 800);
    binding.window.devicePixelRatioTestValue = 1.0;
    addTearDown(() {
      binding.window.clearPhysicalSizeTestValue();
      binding.window.clearDevicePixelRatioTestValue();
    });

    final tappedIndices = <int>[];

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: ShellScreen(
            overridePages: _buildStubPages(),
            onIndexSelectedOverride: tappedIndices.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.menu), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('Page 0'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    expect(find.text('Sales'), findsOneWidget);

    await tester.tap(find.text('Sales'));
    await tester.pumpAndSettle();

    expect(find.text('Page 4'), findsOneWidget);
    expect(tappedIndices.contains(4), isTrue);
  });

  testWidgets('uses NavigationRail on expansive widths', (tester) async {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.window.physicalSizeTestValue = const Size(1400, 900);
    binding.window.devicePixelRatioTestValue = 1.0;
    addTearDown(() {
      binding.window.clearPhysicalSizeTestValue();
      binding.window.clearDevicePixelRatioTestValue();
    });

    final tappedIndices = <int>[];

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: ShellScreen(
            overridePages: _buildStubPages(),
            onIndexSelectedOverride: tappedIndices.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byIcon(Icons.menu), findsNothing);
    expect(find.text('Page 0'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.money_off_outlined).first);
    await tester.pumpAndSettle();

    expect(find.text('Page 5'), findsOneWidget);
    expect(tappedIndices.contains(5), isTrue);
  });
}

