import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import '../../core/errors/app_error.dart';
import '../../domain/services/online/submission_upload_orchestrator.dart';

/// Direct PUT (<= 6 MiB) + Signed Resumable TUS (> 6 MiB, 6 MiB non-final chunks)
/// uploader per `ADR-007` and `Amendment 001`.
class ResumableAudioUploader implements AudioTransferGateway {
  ResumableAudioUploader({
    http.Client Function()? clientFactory,
    this.tusChunkSizeBytes = defaultTusChunkSizeBytes,
  }) : _clientFactory = clientFactory ?? http.Client.new;

  static const int directLimitBytes = 6 * 1024 * 1024;
  static const int defaultTusChunkSizeBytes = 6 * 1024 * 1024; // Amendment 001

  final http.Client Function() _clientFactory;
  final int tusChunkSizeBytes;

  @override
  Future<void> uploadDirect({
    required String signedUploadUrl,
    required String localFilePath,
    required UploadCancelToken cancelToken,
    void Function(double progress)? onProgress,
  }) async {
    final file = File(localFilePath);
    if (!await file.exists()) {
      throw const AppError.audio(message: 'ملف التسجيل المحلي غير موجود.');
    }
    final bytes = await file.readAsBytes();
    final client = _clientFactory();
    cancelToken.onCancel(client.close);

    try {
      if (cancelToken.isCancelled) throw const UploadCancelledException();
      onProgress?.call(0.1);
      final res = await client.put(
        Uri.parse(signedUploadUrl),
        headers: const {
          'Content-Type': 'audio/mp4',
          'x-upsert': 'false',
        },
        body: bytes,
      );
      if (cancelToken.isCancelled) throw const UploadCancelledException();
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw const AppError.network(
          message: 'تعذر رفع الملف الصوتي. حاول المحاولة مرة أخرى.',
        );
      }
      onProgress?.call(1.0);
    } on UploadCancelledException {
      rethrow;
    } on http.ClientException {
      if (cancelToken.isCancelled) throw const UploadCancelledException();
      throw const AppError.network();
    } on SocketException {
      if (cancelToken.isCancelled) throw const UploadCancelledException();
      throw const AppError.network();
    } finally {
      client.close();
    }
  }

  @override
  Future<void> uploadTus({
    required String tusEndpointUrl,
    required String storagePath,
    required String signedToken,
    required String localFilePath,
    required UploadCancelToken cancelToken,
    String? existingUploadUrl,
    Future<void> Function(String? uploadUrl)? onUploadUrlChanged,
    void Function(double progress)? onProgress,
  }) async {
    final file = File(localFilePath);
    if (!await file.exists()) {
      throw const AppError.audio(message: 'ملف التسجيل المحلي غير موجود.');
    }
    final totalBytes = await file.length();
    final client = _clientFactory();
    cancelToken.onCancel(client.close);

    try {
      if (cancelToken.isCancelled) throw const UploadCancelledException();

      String? uploadUrl = existingUploadUrl;
      int offset = 0;

      // Confirm server offset via HEAD if resuming an existing TUS URL (Amendment 001).
      if (uploadUrl != null && uploadUrl.isNotEmpty) {
        final headRes = await client.head(
          Uri.parse(uploadUrl),
          headers: {
            'Tus-Resumable': '1.0.0',
            'x-signature': signedToken,
          },
        );
        if (headRes.statusCode >= 200 && headRes.statusCode < 300) {
          offset = int.tryParse(headRes.headers['upload-offset'] ?? '') ?? 0;
        } else {
          uploadUrl = null;
          offset = 0;
          await onUploadUrlChanged?.call(null);
        }
      }

      if (uploadUrl == null) {
        final metadata = [
          'bucketName ${base64Encode(utf8.encode('recitations'))}',
          'objectName ${base64Encode(utf8.encode(storagePath))}',
          'contentType ${base64Encode(utf8.encode('audio/mp4'))}',
        ].join(',');

        final createRes = await client.post(
          Uri.parse(tusEndpointUrl),
          headers: {
            'Tus-Resumable': '1.0.0',
            'Upload-Length': '$totalBytes',
            'Upload-Metadata': metadata,
            'x-signature': signedToken,
          },
        );
        if (createRes.statusCode != 201) {
          throw const AppError.network(
            message: 'تعذر بدء جلسة الرفع المستأنف. حاول مرة أخرى.',
          );
        }
        final location = createRes.headers['location'];
        if (location == null || location.isEmpty) {
          throw const AppError.network(
            message: 'استجابة خادم الرفع غير مكتملة.',
          );
        }
        uploadUrl = Uri.parse(tusEndpointUrl).resolve(location).toString();
        await onUploadUrlChanged?.call(uploadUrl);
      }

      final raf = await file.open();
      try {
        await raf.setPosition(offset);
        while (offset < totalBytes) {
          if (cancelToken.isCancelled) throw const UploadCancelledException();
          final remaining = totalBytes - offset;
          final chunkSize = remaining > tusChunkSizeBytes
              ? tusChunkSizeBytes
              : remaining;
          final chunk = await raf.read(chunkSize);

          final patchRes = await client.patch(
            Uri.parse(uploadUrl),
            headers: {
              'Tus-Resumable': '1.0.0',
              'Upload-Offset': '$offset',
              'Content-Type': 'application/offset+octet-stream',
              'x-signature': signedToken,
            },
            body: chunk,
          );
          if (cancelToken.isCancelled) throw const UploadCancelledException();
          if (patchRes.statusCode != 204 && patchRes.statusCode != 200) {
            throw const AppError.network(
              message: 'انقطع الاتصال أثناء رفع التسجيل. يمكنك إعادة المحاولة.',
            );
          }
          offset = int.tryParse(patchRes.headers['upload-offset'] ?? '') ??
              (offset + chunk.length);
          onProgress?.call((offset / totalBytes).clamp(0.0, 1.0));
        }
      } finally {
        await raf.close();
      }
    } on UploadCancelledException {
      rethrow;
    } on http.ClientException {
      if (cancelToken.isCancelled) throw const UploadCancelledException();
      throw const AppError.network();
    } on SocketException {
      if (cancelToken.isCancelled) throw const UploadCancelledException();
      throw const AppError.network();
    } finally {
      client.close();
    }
  }
}
