import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:quran_mobile/data/remote/resumable_audio_uploader.dart';
import 'package:quran_mobile/domain/services/online/submission_upload_orchestrator.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('samma3ly_uploader_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('TS-022: direct PUT sends x-upsert: false and audio/mp4', () async {
    final f = File(p.join(tempDir.path, 'direct.m4a'));
    await f.writeAsBytes(List<int>.filled(256, 0x33));

    late http.Request captured;
    final uploader = ResumableAudioUploader(
      clientFactory: () => MockClient((req) async {
        captured = req;
        return http.Response('', 200);
      }),
    );

    await uploader.uploadDirect(
      signedUploadUrl: 'https://example.invalid/object/upload/sign/recitations/u/a.m4a?token=t1',
      localFilePath: f.path,
      cancelToken: UploadCancelToken(),
    );

    expect(captured.method, 'PUT');
    expect(captured.headers['x-upsert'], 'false');
    expect(captured.headers['Content-Type'], 'audio/mp4');
    expect(captured.bodyBytes.length, 256);
  });

  test('TS-022: TUS sends exact chunk sizes, verifies HEAD offset on resume, and completes', () async {
    final f = File(p.join(tempDir.path, 'big.m4a'));
    await f.writeAsBytes(List<int>.filled(2500, 0x44)); // 2.5 KB with 1 KB chunk size -> 3 chunks

    final methods = <String>[];
    final patchSizes = <int>[];
    var serverOffset = 0;

    final uploader = ResumableAudioUploader(
      tusChunkSizeBytes: 1000,
      clientFactory: () => MockClient((req) async {
        methods.add(req.method);
        expect(req.headers['Tus-Resumable'], '1.0.0');
        expect(req.headers['x-signature'], 'sig-tok');
        if (req.method == 'POST') {
          expect(req.headers['Upload-Length'], '2500');
          return http.Response(
            '',
            201,
            headers: {'location': '/storage/v1/upload/resumable/sign/session-1'},
          );
        }
        if (req.method == 'HEAD') {
          return http.Response('', 200, headers: {'upload-offset': '$serverOffset'});
        }
        if (req.method == 'PATCH') {
          patchSizes.add(req.bodyBytes.length);
          serverOffset += req.bodyBytes.length;
          return http.Response('', 204, headers: {'upload-offset': '$serverOffset'});
        }
        return http.Response('', 400);
      }),
    );

    String? savedUrl;
    await uploader.uploadTus(
      tusEndpointUrl: 'https://example.invalid/storage/v1/upload/resumable/sign',
      storagePath: 'u1/c1.m4a',
      signedToken: 'sig-tok',
      localFilePath: f.path,
      cancelToken: UploadCancelToken(),
      onUploadUrlChanged: (u) async => savedUrl = u,
    );

    expect(savedUrl, 'https://example.invalid/storage/v1/upload/resumable/sign/session-1');
    expect(methods, ['POST', 'PATCH', 'PATCH', 'PATCH']);
    expect(patchSizes, [1000, 1000, 500]);

    // Resuming an existing URL at serverOffset = 1000 uses HEAD and only uploads remaining 1500 bytes.
    methods.clear();
    patchSizes.clear();
    serverOffset = 1000;
    await uploader.uploadTus(
      tusEndpointUrl: 'https://example.invalid/storage/v1/upload/resumable/sign',
      storagePath: 'u1/c1.m4a',
      signedToken: 'sig-tok',
      localFilePath: f.path,
      cancelToken: UploadCancelToken(),
      existingUploadUrl: savedUrl,
    );

    expect(methods, ['HEAD', 'PATCH', 'PATCH']);
    expect(patchSizes, [1000, 500]);
  });
}
