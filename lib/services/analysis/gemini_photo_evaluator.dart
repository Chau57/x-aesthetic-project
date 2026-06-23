import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../core/config/env.dart';
import '../../domain/entities/captured_photo.dart';
import '../../domain/entities/photo_context.dart';
import 'rule_based_photo_evaluator.dart';

class GeminiPhotoEvaluator {
  final RuleBasedPhotoEvaluator _localEvaluator;

  static const List<String> _candidateModels = [
    'gemini-2.5-flash',
    'gemini-3.5-flash',
    'gemini-2.5-flash-lite',
    'gemini-3.1-flash-lite',
  ];

  const GeminiPhotoEvaluator({
    RuleBasedPhotoEvaluator localEvaluator = const RuleBasedPhotoEvaluator(),
  }) : _localEvaluator = localEvaluator;

  Future<PhotoEvaluation> evaluate(
    String imagePath, {
    CaptureMetadata? metadata,
  }) async {
    try {
      final apiKey = Env.geminiApiKey;
      if (apiKey.isEmpty) {
        throw Exception("Gemini API key is empty");
      }

      final file = File(imagePath);
      if (!await file.exists()) {
        throw Exception("Image file does not exist: $imagePath");
      }

      final bytes = await file.readAsBytes();
      final base64Image = base64Encode(bytes);

      String mimeType = 'image/jpeg';
      final pathLower = imagePath.toLowerCase();
      if (pathLower.endsWith('.png')) {
        mimeType = 'image/png';
      } else if (pathLower.endsWith('.webp')) {
        mimeType = 'image/webp';
      } else if (pathLower.endsWith('.heic')) {
        mimeType = 'image/heic';
      } else if (pathLower.endsWith('.gif')) {
        mimeType = 'image/gif';
      }

      final requestedContext = metadata?.photoContext ?? 'auto';

      final systemInstruction = '''
Bạn là một huấn luyện viên nhiếp ảnh chuyên nghiệp (Photography Coach) có nhiệm vụ đánh giá ảnh chụp của người dùng.
Hãy phân tích hình ảnh được cung cấp dựa trên các thông số kỹ thuật (metadata) và đưa ra đánh giá khách quan, chi tiết và có tính xây dựng bằng tiếng Việt.

Thông tin Metadata:
- Camera Lens: ${metadata?.cameraLens ?? 'unknown'}
- Độ phân giải: ${metadata?.resolution ?? 'unknown'}
- Chế độ HDR: ${metadata?.hdrMode ?? 'off'}
- Tỷ lệ khung hình: ${metadata?.aspectRatio ?? 'ratio34'}
- Góc nghiêng điện thoại (Horizon Angle): ${metadata?.horizonAngle ?? 0.0}° (nếu lệch nhiều thì nhắc nhở căn thẳng)
- Độ bù sáng (EV): ${metadata?.exposureOffset != null ? '${metadata!.exposureOffset > 0 ? '+' : ''}${metadata.exposureOffset.toStringAsFixed(1)}' : '0.0'} EV
- Cân bằng trắng (WB): ${metadata?.proWb ?? 'Auto'}
- Chế độ lấy nét (Focus): ${metadata?.proFocus ?? 'Auto'}
- Tốc độ màn trập (Shutter Speed): ${metadata?.proSpeed ?? 'Auto'}
- Độ nhạy sáng (ISO): ${metadata?.proIso ?? 'Auto'}
- Bối cảnh yêu cầu (Requested Context): $requestedContext (nếu khác 'auto', bạn bắt buộc phải đánh giá theo bối cảnh này)

QUY TẮC PHÂN LOẠI BỐI CẢNH (Resolved Context):
Nếu Bối cảnh yêu cầu (Requested Context) khác 'auto', resolvedContext bắt buộc phải bằng giá trị đó.
Nếu Bối cảnh yêu cầu là 'auto', hãy phân loại ảnh vào một trong các bối cảnh sau:
- portrait: ảnh có chủ thể là người, chụp cận chân dung hoặc bán thân.
- landscape: ảnh phong cảnh ngoài trời, tự nhiên, sông núi, bầu trời rộng lớn.
- street: ảnh phố phường sinh hoạt đời thường, con người trong bối cảnh đô thị.
- architecture: kiến trúc tòa nhà, nội thất, có các đường nét hình học rõ ràng.
- food: món ăn, đồ uống, bày biện ẩm thực.
- product: sản phẩm thương mại, quảng cáo, nền thường sạch hoặc đơn màu.
- macro: ảnh cận cảnh chi tiết nhỏ (hoa lá, côn trùng, vật thể nhỏ).
- animal: động vật, thú cưng.
- night: ảnh chụp trong môi trường thiếu sáng, ban đêm.
- general: ảnh tổng quát nếu không thuộc rõ ràng các nhóm trên.

QUY TẮC CHẤM ĐIỂM TIÊU CHÍ (Metrics):
Bạn phải chấm điểm 4 tiêu chí cốt lõi sau (mỗi tiêu chí chấm trên thang điểm từ 0.0 đến 10.0, định dạng double):
- "Ánh sáng": Đánh giá độ sáng, bóng tối, chi tiết vùng sáng/tối (highlights/shadows), dải tương phản động (HDR) và cân bằng sáng.
- "Bố cục": Đánh giá quy tắc 1/3, đường dẫn hướng, đối xứng, cân bằng khung hình, độ thẳng của đường chân trời/trục kiến trúc.
- "Chủ thể": Đánh giá độ sắc nét (focus), độ nổi bật của đối tượng chính, vị trí đặt chủ thể trong khung hình.
- "Hậu cảnh": Đánh giá xem nền có bị rối, nhiều vật thể gây nhiễu, độ xoá phông (bokeh) hoặc chiều sâu không gian của phông nền.

QUY TẮC TÍNH ĐIỂM TỔNG (Score) & ĐÁNH GIÁ (Verdict):
- Điểm tổng (score) phải là trung bình cộng của 4 tiêu chí con ở trên.
- Nhãn đánh giá (verdict) bắt buộc phải là một trong các chuỗi sau dựa trên điểm tổng:
  + "Rất tốt" nếu score >= 8.2
  + "Ảnh đẹp" nếu score >= 7.2 và < 8.2
  + "Khá ổn" nếu score >= 6.2 và < 7.2
  + "Cần cải thiện" nếu score < 6.2

GỢI Ý CẢI THIỆN (Suggestions):
Hãy đưa ra từ 1 đến 3 câu gợi ý cải thiện (suggestions) cụ thể, ngắn gọn, thiết thực, tập trung vào hành động thực tế người dùng có thể làm được ngay (ví dụ: "Tiến gần hơn", "Căn thẳng đường chân trời", "Tìm nguồn sáng mạnh hơn",...). 
Nếu phát hiện ảnh chụp bằng chế độ chuyên nghiệp (Pro Mode) với các thông số thủ công chưa hợp lý (như ISO cao gây nhiễu hạt, tốc độ màn trập quá chậm gây nhòe, cân bằng trắng chưa tối ưu), hãy đưa ra lời khuyên điều chỉnh cụ thể thông số đó trong suggestions (ví dụ: "Hạ ISO xuống dưới 400 để giảm nhiễu hạt", "Tăng tốc độ màn trập lên 1/125s để tránh nhòe chủ thể chuyển động", "Điều chỉnh WB sang chế độ phù hợp hoặc thiết lập nhiệt độ K tối ưu").

CẤU TRÚC PHẢN HỒI JSON:
Bạn bắt buộc phải trả về dữ liệu định dạng JSON duy nhất khớp hoàn toàn với cấu trúc sau (không bọc trong tag markdown hay thêm bất kỳ chữ nào bên ngoài):
{
  "score": 7.8,
  "verdict": "Ảnh đẹp",
  "metrics": {
    "Ánh sáng": 7.8,
    "Bố cục": 7.4,
    "Chủ thể": 8.1,
    "Hậu cảnh": 7.9
  },
  "suggestions": [
    "Hành động gợi ý 1",
    "Hành động gợi ý 2"
  ],
  "contextAnalysis": {
    "requestedContext": "auto",
    "resolvedContext": "portrait",
    "confidence": 0.95,
    "evidence": [
      "visual clue 1",
      "visual clue 2"
    ]
  }
}
''';

      final requestBody = {
        "contents": [
          {
            "parts": [
              {
                "inlineData": {
                  "mimeType": mimeType,
                  "data": base64Image,
                }
              },
              {
                "text": systemInstruction,
              }
            ]
          }
        ],
        "generationConfig": {
          "responseMimeType": "application/json",
          "temperature": 0.2,
        }
      };

      http.Response? response;
      Object? lastError;

      for (final model in _candidateModels) {
        try {
          final url = Uri.parse(
              'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey');
          
          final resp = await http.post(
            url,
            headers: {"Content-Type": "application/json"},
            body: jsonEncode(requestBody),
          ).timeout(const Duration(seconds: 30));

          if (resp.statusCode == 200) {
            response = resp;
            break;
          } else {
            debugPrint("Gemini model $model failed with status: ${resp.statusCode}, body: ${resp.body}");
            lastError = Exception("Gemini API call failed with status: ${resp.statusCode}, body: ${resp.body}");
          }
        } catch (e) {
          debugPrint("Gemini model $model failed with error: $e");
          lastError = e;
        }
      }

      if (response == null) {
        throw lastError ?? Exception("All Gemini models failed to respond");
      }

      final responseBody = jsonDecode(response.body);
      final candidateText = responseBody['candidates']?[0]?['content']?['parts']?[0]?['text'] as String?;
      if (candidateText == null || candidateText.isEmpty) {
        throw Exception("Gemini returned empty response parts");
      }

      // Safe JSON extraction
      String cleanText = candidateText.trim();
      if (cleanText.contains('```json')) {
        final startIndex = cleanText.indexOf('```json') + 7;
        final endIndex = cleanText.lastIndexOf('```');
        if (endIndex > startIndex) {
          cleanText = cleanText.substring(startIndex, endIndex).trim();
        }
      } else if (cleanText.contains('```')) {
        final startIndex = cleanText.indexOf('```') + 3;
        final endIndex = cleanText.lastIndexOf('```');
        if (endIndex > startIndex) {
          cleanText = cleanText.substring(startIndex, endIndex).trim();
        }
      }

      if (!cleanText.startsWith('{')) {
        final firstBrace = cleanText.indexOf('{');
        final lastBrace = cleanText.lastIndexOf('}');
        if (firstBrace != -1 && lastBrace != -1 && lastBrace > firstBrace) {
          cleanText = cleanText.substring(firstBrace, lastBrace + 1);
        }
      }

      Map<String, dynamic> parsedJson;
      try {
        parsedJson = jsonDecode(cleanText) as Map<String, dynamic>;
      } catch (jsonError) {
        debugPrint("Raw Gemini response was:\n$candidateText");
        debugPrint("Cleaned text was:\n$cleanText");
        throw Exception("Failed to decode JSON: $jsonError");
      }
      
      // Safe parsing to ensure robustness
      final score = (parsedJson['score'] as num?)?.toDouble() ?? 0.0;
      final verdict = parsedJson['verdict'] as String? ?? 'Chưa đánh giá';
      
      final Map<String, double> parsedMetrics = {};
      if (parsedJson['metrics'] is Map) {
        final m = parsedJson['metrics'] as Map;
        m.forEach((key, value) {
          if (value is num) {
            parsedMetrics[key.toString()] = value.toDouble();
          }
        });
      }

      final List<String> suggestions = [];
      if (parsedJson['suggestions'] is List) {
        for (final item in parsedJson['suggestions']) {
          suggestions.add(item.toString());
        }
      }

      ContextAnalysis contextAnalysis;
      if (parsedJson['contextAnalysis'] is Map) {
        contextAnalysis = ContextAnalysis.fromJson(
            Map<String, dynamic>.from(parsedJson['contextAnalysis'] as Map));
      } else {
        contextAnalysis = ContextAnalysis(
          requestedContext: metadata?.requestedPhotoContext ?? PhotoContext.auto,
          resolvedContext: photoContextFromName(parsedJson['resolvedContext'] as String?),
          confidence: (parsedJson['confidence'] as num?)?.toDouble() ?? 1.0,
          evidence: const [],
        );
      }

      return PhotoEvaluation(
        score: score,
        verdict: verdict,
        metrics: parsedMetrics,
        suggestions: suggestions,
        contextAnalysis: contextAnalysis,
      );
    } catch (e, stack) {
      debugPrint("Gemini evaluation failed, falling back to local evaluator: $e\n$stack");
      return _localEvaluator.evaluate(imagePath, metadata: metadata);
    }
  }
}
