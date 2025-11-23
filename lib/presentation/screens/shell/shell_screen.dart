import 'package:flutter/material.dart';

/// Temporary shell that keeps presentation-layer concerns separated from app
/// bootstrapping while core features are under construction.
class ShellScreen extends StatelessWidget {
  const ShellScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Text(
              'VenueBooks setup placeholder',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 8),
            Text('Clean Architecture layers are ready for Phase 1 work.'),
          ],
        ),
      ),
    );
  }
}
