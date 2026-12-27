import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/shared/widgets/studio_header.dart';

void main() {
  testWidgets(
    'studio header stays fixed below the safe area while content scrolls',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              padding: EdgeInsets.only(top: 28),
            ),
            child: Scaffold(
              body: SafeArea(
                child: Column(
                  children: [
                    StudioHeader(
                      title: 'Showcard',
                      subtitle: 'Media card studio',
                      actions: [
                        StudioIconButton(
                          icon: Icons.add_rounded,
                          tooltip: 'New card',
                          onTap: () {},
                        ),
                      ],
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: 40,
                        itemBuilder: (_, index) =>
                            SizedBox(height: 48, child: Text('Row $index')),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.byType(Opacity), findsNothing);
      expect(find.byType(SliverPersistentHeader), findsNothing);
      expect(find.text('Showcard'), findsOneWidget);
      expect(find.text('Media card studio'), findsOneWidget);

      final titleTop = tester.getTopLeft(find.text('Showcard')).dy;
      expect(titleTop, greaterThanOrEqualTo(28 + 14));
      expect(titleTop, lessThan(70));

      await tester.drag(find.byType(ListView), const Offset(0, -240));
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(find.text('Showcard')).dy, titleTop);
      expect(find.text('Media card studio'), findsOneWidget);
    },
  );
}
