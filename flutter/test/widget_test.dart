import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_gallery/main.dart';

void main() {
  testWidgets('shows the local media gallery interface', (tester) async {
    await tester.pumpWidget(const PixelGalleryApp());

    expect(find.text('Fotos').first, findsOneWidget);
    expect(find.text('Álbumes'), findsOneWidget);
    expect(find.text('Papelera'), findsOneWidget);
    expect(find.text('Ajustes'), findsOneWidget);
    expect(find.text('Todo'), findsOneWidget);
    expect(find.text('Vídeos'), findsOneWidget);
  });

  testWidgets('switches between the main navigation destinations',
      (tester) async {
    await tester.pumpWidget(const PixelGalleryApp());

    await tester.tap(find.text('Álbumes'));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Álbumes: módulo pendiente de migración'),
        findsOneWidget);
  });
}
