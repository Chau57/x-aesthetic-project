import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_aesthetic_app/domain/entities/captured_photo.dart';
import 'package:x_aesthetic_app/services/analysis/gemini_photo_evaluator.dart';
import 'package:x_aesthetic_app/services/analysis/rule_based_photo_evaluator.dart';

void main() {
  group('GeminiPhotoEvaluator Fallback Tests', () {
    const localEvaluator = RuleBasedPhotoEvaluator();
    const evaluator = GeminiPhotoEvaluator(localEvaluator: localEvaluator);

    test('should fallback to local evaluator if file does not exist', () async {
      final evaluation = await evaluator.evaluate(
        'non_existent_file.jpg',
        metadata: const CaptureMetadata(
          cameraLens: 'back',
          resolution: 'high',
          hdrMode: 'off',
          aspectRatio: 'ratio34',
          exposureOffset: 0,
          horizonAngle: 0,
          photoContext: 'auto',
        ),
      );

      // It should still return an evaluation because it falls back to RuleBasedPhotoEvaluator._fallback
      expect(evaluation, isNotNull);
      expect(evaluation.score, isNotNull);
      expect(evaluation.verdict, isNotEmpty);
      expect(evaluation.suggestions, isEmpty); // Fallback suggestions are empty
    });

    test('should fallback to local evaluator if API response is invalid or fails', () async {
      // Create a dummy file to pass the exists check
      final tempDir = Directory.systemTemp.createTempSync();
      final tempFile = File('${tempDir.path}/dummy_photo.jpg');
      tempFile.writeAsBytesSync([0, 1, 2, 3]);

      try {
        final evaluation = await evaluator.evaluate(
          tempFile.path,
          metadata: const CaptureMetadata(
            cameraLens: 'back',
            resolution: 'high',
            hdrMode: 'off',
            aspectRatio: 'ratio34',
            exposureOffset: 0,
            horizonAngle: 0,
            photoContext: 'auto',
          ),
        );

        // Since the API request will fail under testing environment (due to blocked internet or missing mock setup),
        // it must fallback to the RuleBasedPhotoEvaluator.
        expect(evaluation, isNotNull);
        expect(evaluation.score, greaterThanOrEqualTo(0.0));
        expect(evaluation.verdict, isNotEmpty);
      } finally {
        tempDir.deleteSync(recursive: true);
      }
    });
  });
}
