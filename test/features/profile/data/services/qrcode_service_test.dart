import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mukhliss/features/profile/data/services/qrcode_service.dart';
import 'package:qr_flutter/qr_flutter.dart';

void main() {
  group('QrcodeService - Optimisations visibilité QR Code', () {
    const sampleUuid = '550e8400-e29b-41d4-a716-446655440000';

    test('génère un payload UUID compact sans PII (36 caractères)', () {
      final payload = QrcodeService.buildQrPayload({
        'id': sampleUuid,
        'nom': 'Test',
        'prenom': 'Client',
        'email': 'client@example.com',
        'tel': '0600000000',
      });

      expect(payload, equals(sampleUuid));
      expect(payload.length, equals(36));
      expect(payload.contains('Client'), isFalse);
      expect(payload.contains('timestamp'), isFalse);

      // Compatible avec la regex UUID de MukhlissMerchant
      final merchantUuidRegex = RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
      );
      expect(merchantUuidRegex.hasMatch(payload), isTrue);
    });

    test('la densité du QR est réduite (29x29 modules au lieu de 41x41)', () {
      final compactQr = QrCode.fromData(
        data: sampleUuid,
        errorCorrectLevel: QrErrorCorrectLevel.M,
      );
      final oldLegacyJsonQr = QrCode.fromData(
        data:
            '{"user_id":"$sampleUuid","timestamp":1766333901000,"is_cached":false,"is_offline":false,"version":"2.0"}',
        errorCorrectLevel: QrErrorCorrectLevel.L,
      );

      expect(compactQr.moduleCount, equals(29));
      expect(oldLegacyJsonQr.moduleCount, equals(41));
      expect(compactQr.moduleCount, lessThan(oldLegacyJsonQr.moduleCount));
    });

    test('buildHighContrastQrView utilise noir pur sur fond blanc avec quiet zone', () {
      final widget = QrcodeService.buildHighContrastQrView(
        data: sampleUuid,
        size: 260.0,
      );

      expect(widget.backgroundColor, equals(Colors.white));
      expect(widget.eyeStyle.color, equals(Colors.black));
      expect(widget.dataModuleStyle.color, equals(Colors.black));
      expect(widget.errorCorrectionLevel, equals(QrErrorCorrectLevel.M));
      expect(widget.padding, equals(const EdgeInsets.all(14)));
      expect(widget.gapless, isTrue);
    });
  });
}
