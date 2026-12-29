// [PARRAINAGE DÉSACTIVÉ]
// import 'dart:io';
// import 'package:supabase_flutter/supabase_flutter.dart';
// import 'package:device_info_plus/device_info_plus.dart';
// import 'package:mukhliss/core/logger/app_logger.dart';
//
// class ReferralService {
//   final SupabaseClient _client;
//
//   ReferralService({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;
//
//   Future<String> getDeviceId() async {
//     final deviceInfo = DeviceInfoPlugin();
//     try {
//       if (Platform.isIOS) {
//         final iosInfo = await deviceInfo.iosInfo;
//         return iosInfo.identifierForVendor ?? 'unknown_ios';
//       } else if (Platform.isAndroid) {
//         final androidInfo = await deviceInfo.androidInfo;
//         return androidInfo.id;
//       }
//     } catch (e) {
//       AppLogger.error('Erreur getDeviceId', tag: 'ReferralService', error: e);
//     }
//     return 'unknown_device';
//   }
//
//   /// Generate a referral code: MUK-[STORE_ID]-[CLIENT_ID]
//   String generateReferralCode(String storeId, String clientId) {
//     return 'MUK_${storeId}_$clientId';
//   }
//
//   /// Extract IDs from the referral code
//   /// Returns a map: {'storeId': ..., 'referrerId': ...} or null if invalid
//   Map<String, String>? parseReferralCode(String code) {
//     if (!code.startsWith('MUK_')) return null;
//     final parts = code.split('_');
//     if (parts.length != 3) return null;
//     return {
//       'storeId': parts[1],
//       'referrerId': parts[2],
//     };
//   }
//
//   /// Register a referral when a new user signs up
//   Future<bool> registerReferral({
//     required String referralCode,
//     required String referredId, // The new user who just signed up
//   }) async {
//     try {
//       final parsed = parseReferralCode(referralCode.trim());
//       if (parsed == null) {
//         AppLogger.warning('Code de parrainage invalide : $referralCode', tag: 'ReferralService');
//         return false;
//       }
//
//       final storeId = parsed['storeId']!;
//       final referrerId = parsed['referrerId']!;
//
//       // On ne peut pas s'auto-parrainer
//       if (referrerId == referredId) return false;
//
//       final deviceId = await getDeviceId();
//
//       // Vérifier si ce device a déjà été utilisé pour créer un compte parrainé
//       final existingDevice = await _client
//           .from('store_referrals')
//           .select('id')
//           .eq('device_id', deviceId)
//           .maybeSingle();
//
//       if (existingDevice != null) {
//         AppLogger.warning('Fraude détectée : Device ID déjà utilisé pour un parrainage.', tag: 'ReferralService');
//         return false;
//       }
//
//       // Vérifier si cet utilisateur a déjà été parrainé
//       final existingUser = await _client
//           .from('store_referrals')
//           .select('id')
//           .eq('referred_id', referredId)
//           .maybeSingle();
//
//       if (existingUser != null) {
//         return false;
//       }
//
//       // Insérer le parrainage en attente
//       await _client.from('store_referrals').insert({
//         'referrer_id': referrerId,
//         'referred_id': referredId,
//         'store_id': storeId,
//         'device_id': deviceId,
//         'status': 'pending',
//       });
//
//       AppLogger.info('Parrainage enregistré avec succès (en attente du 1er achat)', tag: 'ReferralService');
//       return true;
//     } catch (e) {
//       AppLogger.error('Erreur registerReferral', tag: 'ReferralService', error: e);
//       return false;
//     }
//   }
// }
