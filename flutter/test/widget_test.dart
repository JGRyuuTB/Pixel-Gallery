import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_gallery/main.dart';

void main() {
  testWidgets('shows the local media gallery and all navigation destinations', (tester) async {
    await tester.pumpWidget(const PixelGalleryApp());
    await tester.pumpAndSettle();

    expect(find.text('Fotos').first, findsOneWidget);
    expect(find.text('Álbumes'), findsOneWidget);
    expect(find.text('Papelera'), findsOneWidget);
    expect(find.text('Ajustes'), findsOneWidget);
    expect(find.text('Todo'), findsOneWidget);
    expect(find.text('Vídeos'), findsOneWidget);
  });

  testWidgets('opens the albums destination', (tester) async {
    await tester.pumpWidget(const PixelGalleryApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Álbumes'));
    await tester.pumpAndSettle();

    expect(find.text('Buscar álbumes'), findsOneWidget);
  });

  testWidgets('opens the settings destination', (tester) async {
    await tester.pumpWidget(const PixelGalleryApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();

    expect(find.text('Apariencia'), findsOneWidget);
    expect(find.text('Barra de navegación'), findsOneWidget);
  });
}
