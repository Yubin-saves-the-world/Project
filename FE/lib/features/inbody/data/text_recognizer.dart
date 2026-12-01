import 'dart:io';

import 'package:flutter/services.dart';

abstract interface class TextRecognizer {
  bool get available;
  Future<List<String>> recognize(String imagePath);
}

class DeviceTextRecognizer implements TextRecognizer {
  const DeviceTextRecognizer();

  static const _channel = MethodChannel('movid/text_recognition');

  @override
  bool get available => Platform.isIOS;

  @override
  Future<List<String>> recognize(String imagePath) async {
    if (!available) {
      throw StateError('이 기기에서는 결과지 자동 읽기를 아직 지원하지 않아요. 수치를 직접 입력해 주세요.');
    }
    try {
      final lines = await _channel.invokeListMethod<String>('recognize', {
        'path': imagePath,
      });
      return lines ?? const [];
    } on PlatformException catch (e) {
      throw StateError(e.message ?? '글자를 읽지 못했어요. 수치를 직접 입력해 주세요.');
    }
  }
}
