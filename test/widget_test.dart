import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildsight/main.dart';

void main() {
  testWidgets('splash opens the wildlife sightings landing page', (
    tester,
  ) async {
    await tester.pumpWidget(
      WildsightApp(sightingStore: _MemorySightingStore()),
    );

    expect(find.byType(BinocularsLogo), findsOneWidget);
    expect(find.text('Every sighting\ntells a story.'), findsOneWidget);
    await tester.tap(find.text('Explore Wildsight'));
    await tester.pumpAndSettle();

    expect(find.byType(BinocularsLogo), findsOneWidget);
    expect(find.text('Nature is closer\nthan you think.'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('No sightings yet'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('No sightings yet'), findsOneWidget);
    expect(find.text('Red fox'), findsNothing);
    expect(find.text('Green sea turtle'), findsNothing);
  });

  testWidgets('empty habitat feed and report requirements are shown', (
    tester,
  ) async {
    await tester.pumpWidget(
      WildsightApp(sightingStore: _MemorySightingStore()),
    );
    await tester.tap(find.text('Explore Wildsight'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.widgetWithText(ChoiceChip, 'Sea'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -180));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Sea'));
    await tester.pumpAndSettle();
    expect(find.text('No sea sightings yet'), findsOneWidget);
    expect(find.text('Red fox'), findsNothing);
    expect(find.text('Green sea turtle'), findsNothing);

    await tester.tap(find.text('Report a sighting'));
    await tester.pumpAndSettle();
    expect(find.text('Capture the animal'), findsOneWidget);
    expect(find.text('Sighting coordinates'), findsOneWidget);
    expect(find.text('Location from coordinates'), findsOneWidget);
    expect(find.text('Exact location (optional)'), findsOneWidget);
    expect(
      find.text('Add an address, trail, beach, or nearby landmark.'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Add to field guide'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to field guide'));
    await tester.pumpAndSettle();
    expect(
      find.text('Capture a photo of the animal to continue.'),
      findsOneWidget,
    );
  });

  testWidgets('saved local sightings are loaded into the feed', (tester) async {
    final store = _MemorySightingStore([
      Sighting(
        id: 1,
        name: 'Local fox',
        description: 'Community sighting',
        location: 'Woodland path',
        habitat: 'Land',
        latitude: 12.34,
        longitude: 56.78,
        createdAt: DateTime.now(),
      ),
    ]);
    await tester.pumpWidget(WildsightApp(sightingStore: store));
    await tester.tap(find.text('Explore Wildsight'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Local fox'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Local fox'), findsOneWidget);
    expect(find.text('No sightings yet'), findsNothing);

    await tester.tap(find.text('Local fox'));
    await tester.pumpAndSettle();
    expect(find.text('SIGHTING LOCATION'), findsOneWidget);
    expect(find.text('Woodland path'), findsNWidgets(2));
    expect(find.text('12.340000, 56.780000'), findsOneWidget);
    expect(find.text('Open in Google Maps'), findsOneWidget);
  });

  testWidgets('sighting can be saved and appears in Saved tab', (tester) async {
    final sighting = Sighting(
      id: 2,
      name: 'Sea turtle',
      description: 'Community sighting',
      location: 'Coral Bay',
      habitat: 'Sea',
      latitude: 10.1,
      longitude: 20.2,
    );
    final store = _MemorySightingStore([sighting]);
    await tester.pumpWidget(WildsightApp(sightingStore: store));
    await tester.tap(find.text('Explore Wildsight'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Sea turtle'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Sea turtle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save sighting'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(OutlinedButton, 'Saved'), findsOneWidget);

    await tester.tap(find.byTooltip('Close sighting details'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Saved'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Saved sightings'), findsOneWidget);
    expect(find.text('Sea turtle'), findsOneWidget);

    await tester.tap(find.text('Sea turtle'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Saved'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close sighting details'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Saved'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No saved sightings yet'), findsOneWidget);
  });
}

class _MemorySightingStore implements SightingStore {
  _MemorySightingStore([List<Sighting>? initialSightings])
    : _sightings = initialSightings ?? [];

  final List<Sighting> _sightings;

  @override
  Future<List<Sighting>> loadSightings() async => List.of(_sightings);

  @override
  Future<Sighting> saveSighting(Sighting sighting) async {
    final saved = sighting.copyWith(id: sighting.id ?? _sightings.length + 1);
    _sightings.insert(0, saved);
    return saved;
  }

  @override
  Future<Sighting> setSaved(Sighting sighting, bool isSaved) async {
    final updated = sighting.copyWith(isSaved: isSaved);
    final index = _sightings.indexWhere((item) => item.id == sighting.id);
    if (index < 0) {
      throw StateError('Sighting not found.');
    }
    _sightings[index] = updated;
    return updated;
  }
}
