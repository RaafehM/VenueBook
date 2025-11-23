import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/app/venue_book_app.dart';

void main() {
  testWidgets('renders bootstrap shell screen', (tester) async {
    await tester.pumpWidget(const VenueBookApp());

    expect(find.text('VenueBooks setup placeholder'), findsOneWidget);
    expect(
      find.text('Clean Architecture layers are ready for Phase 1 work.'),
      findsOneWidget,
    );
  });
}
