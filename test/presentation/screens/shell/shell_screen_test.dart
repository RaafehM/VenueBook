import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/presentation/screens/shell/shell_screen.dart';
import 'package:venuebook/presentation/screens/shell/shell_drawer_scope.dart';

void main() {
  List<Widget> buildStubPages() {
    return List<Widget>.generate(
      ShellScreen.destinationCount,
      (index) => _StubPage(index: index),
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
            overridePages: buildStubPages(),
            onIndexSelectedOverride: tappedIndices.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.menu), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('Page 0'), findsWidgets);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    expect(find.text('Sales'), findsOneWidget);

    await tester.tap(find.text('Sales'));
    await tester.pumpAndSettle();

    expect(find.text('Page 4'), findsWidgets);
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
            overridePages: buildStubPages(),
            onIndexSelectedOverride: tappedIndices.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byIcon(Icons.menu), findsNothing);
    expect(find.text('Page 0'), findsWidgets);

    await tester.tap(find.byIcon(Icons.money_off_outlined).first);
    await tester.pumpAndSettle();

    expect(find.text('Page 5'), findsWidgets);
    expect(tappedIndices.contains(5), isTrue);
  });
}

class _StubPage extends StatelessWidget {
  const _StubPage({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final drawerScope = ShellDrawerScope.maybeOf(context);
    return Scaffold(
      appBar: AppBar(
        leading: drawerScope != null
            ? IconButton(
                icon: const Icon(Icons.menu),
                tooltip: 'Open navigation',
                onPressed: drawerScope.openDrawer,
              )
            : null,
        title: Text('Page $index'),
      ),
      body: Center(child: Text('Page $index')),
    );
  }
}

