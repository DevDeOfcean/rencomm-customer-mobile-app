import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:admin_mobile_app/presentation/widgets/repair_media_widgets.dart';

void main() {
  group('isRepairVideoMedia', () {
    test('recognizes video files with signed URL query parameters', () {
      expect(
        isRepairVideoMedia(
          'https://storage.example/property-tour.mp4?X-Amz-Signature=abc',
        ),
        isTrue,
      );
    });

    testWidgets('renders a video marker for a signed video URL',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SizedBox(
            width: 100,
            height: 100,
            child: RepairMediaThumbnail(
              source:
                  'https://storage.example/service-video.mp4?X-Amz-Signature=abc',
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.videocam_outlined), findsOneWidget);
      expect(find.byIcon(Icons.play_circle_fill), findsOneWidget);
    });

    test('does not classify image URLs as videos', () {
      expect(
        isRepairVideoMedia('https://storage.example/property-photo.jpg'),
        isFalse,
      );
    });
  });
}
