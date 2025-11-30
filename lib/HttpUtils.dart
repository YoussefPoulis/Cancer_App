import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

class HttpUtils {
  static Future<http.Response> uploadFileMultipart(
    File file, {
    required String? field,
    required MediaType multipartContentType,
    required String requestType,
    required String path,
    required String requestContentType,
    String? token,
    String? content,
  }) async {
    final bytes = file.readAsBytesSync();
    final multipartFile = http.MultipartFile.fromBytes(
      field ?? 'file',
      bytes,
      contentType: multipartContentType,
      filename: file.path.split('/').last,
    );
    final request = http.MultipartRequest(
      requestType,
      // Uri.parse("https://YoussefMagdy1-Cancer_backend.hf.space/run/predict/"),
      // Uri.parse("https://huggingface.co/spaces/YoussefMagdy1/Cancer_backend"),
      // Uri.parse("https://YoussefMagdy1-Cancer_backend.hf.space/run/predict"),
      Uri.parse(
        "https://youssefmagdy1-cancer-backend.hf.space/gradio_api/call/predict",
      ),
    );
    request.fields['name'] = multipartFile.filename!;
    if (content != null) request.fields['content'] = content;
    // request.headers['Content-Type'] = requestContentType;
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.files.add(multipartFile);
    try {
      final streamedResponse = await request.send();
      print("streamed response $streamedResponse");
      final response = await http.Response.fromStream(streamedResponse);
      return response;
    } catch (e) {
      print("exception throwed ${e.toString()}");
      rethrow;
    }
  }
}
