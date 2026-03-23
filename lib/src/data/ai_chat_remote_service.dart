import 'package:cloud_functions/cloud_functions.dart';

class AiChatRemoteService {
  AiChatRemoteService({FirebaseFunctions? functions})
      : _functions = functions ?? FirebaseFunctions.instance;

  final FirebaseFunctions _functions;
  bool _isConfigured = true;

  bool get isConfigured => _isConfigured;

  Future<String?> generateResponse({
    required String prompt,
    required String localDraft,
    required List<String> restaurantContext,
  }) async {
    if (!_isConfigured) return null;

    try {
      final callable = _functions.httpsCallable(
        'aiChat',
        options: HttpsCallableOptions(
          timeout: const Duration(seconds: 12),
        ),
      );
      final response = await callable.call(<String, dynamic>{
        'prompt': prompt,
        'localDraft': localDraft,
        'restaurantContext': restaurantContext,
      });
      final data = Map<String, dynamic>.from(response.data as Map);
      final text = (data['text'] as String?)?.trim();
      return (text == null || text.isEmpty) ? null : text;
    } on FirebaseFunctionsException catch (error) {
      if (error.code == 'failed-precondition' ||
          error.code == 'unimplemented') {
        _isConfigured = false;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
