import 'package:flutter/services.dart';

class RustMediaBridge {
  static const MethodChannel _channel = MethodChannel('com.galleryyou.pixel_gallery/rust');

  static Future<String> version() async {
    return await _channel.invokeMethod<String>('version') ?? 'desconocida';
  }

  static Future<String> formatDuration(int milliseconds) async {
    return await _channel.invokeMethod<String>('formatDuration', {'ms': milliseconds}) ?? '0:00';
  }

  static Future<String> formatSize(int bytes) async {
    return await _channel.invokeMethod<String>('formatSize', {'bytes': bytes}) ?? '';
  }

  static Future<int> thumbnailSize(int columns) async {
    return await _channel.invokeMethod<int>('thumbSize', {'columns': columns}) ?? 384;
  }

  static Future<List<int>> sortByDate(List<int> dates) async {
    final result = await _channel.invokeListMethod<int>('sortByDateDesc', {'dates': dates});
    return result ?? List<int>.generate(dates.length, (index) => index);
  }

  static Future<List<int>> groupByDay(List<int> dates, List<int> offsets) async {
    final result = await _channel.invokeListMethod<int>('groupByDay', {
      'dates': dates,
      'offsets': offsets,
    });
    return result ?? <int>[];
  }
}
