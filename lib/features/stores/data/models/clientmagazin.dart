/// ============================================================
/// DEPRECATED - Utiliser features/profile/profile.dart
/// ============================================================
library;

/// @deprecated Utiliser ClientStoreEntity de features/profile/
class ClientMagazin {
  final int id;
  final String clientId;
  final String magasinId;
  final String createdAt;
  final int cumulpoint;
  final int solde;

  const ClientMagazin({
    required this.id,
    required this.clientId,
    required this.magasinId,
    required this.createdAt,
    required this.cumulpoint,
    required this.solde,
  });

  factory ClientMagazin.fromJson(Map<String, dynamic> json) {
    return ClientMagazin(
      id: json['id'] as int? ?? 0,
      clientId: json['client_id'] as String? ?? '',
      magasinId: json['magasin_id'] as String? ?? '',
      createdAt: json['created_at'] as String? ?? '',
      cumulpoint: json['cumulpoint'] as int? ?? 0,
      solde: json['solde'] as int? ?? 0,
    );
  }
}
