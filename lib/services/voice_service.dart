import 'package:speech_to_text/speech_to_text.dart';

class VoiceService {
  final SpeechToText _speechToText = SpeechToText();
  bool _isAvailable = false;

  Future<bool> initVoice() async {
    _isAvailable = await _speechToText.initialize(
      onStatus: (status) => print('Voice Status: $status'),
      onError: (error) => print('Voice Error: $error'),
    );
    return _isAvailable;
  }

  void startListening(Function(String) onResult) {
    if (_isAvailable && !_speechToText.isListening) {
      _speechToText.listen(
        onResult: (result) {
          if (result.finalResult) {
            onResult(result.recognizedWords);
          }
        },
      );
    }
  }

  void stopListening() {
    _speechToText.stop();
  }

  bool get isListening => _speechToText.isListening;
}
