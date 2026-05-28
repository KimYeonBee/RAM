import 'package:flutter/services.dart';

class BookmarkService {
  static const _channel = MethodChannel('com.ram/bookmarks');

  static Future<bool> saveBookmark(String path) async {
    try {
      return await _channel.invokeMethod('saveBookmark', path) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> resolveBookmark() async {
    try {
      return await _channel.invokeMethod<String>('resolveBookmark');
    } catch (_) {
      return null;
    }
  }
}
