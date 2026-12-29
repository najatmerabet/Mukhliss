import 'package:mukhliss/core/logger/app_logger.dart';
import 'dart:async';
import 'package:flutter/material.dart';

import 'package:mukhliss/features/profile/data/services/qrcode_service.dart';
import 'package:mukhliss/core/theme/app_theme.dart';
import 'package:mukhliss/core/providers/theme_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mukhliss/core/widgets/Appbar/app_bar_types.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class QRCodeScreen extends ConsumerStatefulWidget {
  const QRCodeScreen({super.key});

  @override
  ConsumerState<QRCodeScreen> createState() => _QRCodeScreenState();
}

class _QRCodeScreenState extends ConsumerState<QRCodeScreen> {
  final QrcodeService _qrcodeService = QrcodeService();
  final Connectivity _connectivity = Connectivity();
  late Future<Map<String, dynamic>> _userDataFuture;
  bool _isOnline = true;
  bool _isRefreshing = false;
  bool _hasLoadedData = false;
  int? _lastUserCode;
  StreamSubscription<ConnectivityResult>? _connectivitySubscription;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _userDataFuture = _loadUserData();
    _initConnectivity();
    _startAutoRefresh();
  }

  Future<Map<String, dynamic>> _loadUserData() async {
    try {
      final qrData = await _qrcodeService.getQRDataString();
      int? userCode = await _qrcodeService.getCurrentUserCode();
      _hasLoadedData = qrData.isNotEmpty;
      _lastUserCode = userCode;

      return {'qrData': qrData, 'userCode': userCode, 'error': null};
    } catch (e) {
      return {'qrData': null, 'userCode': null, 'error': e.toString()};
    }
  }

  Future<void> _initConnectivity() async {
    try {
      final connectivityResult = await _connectivity.checkConnectivity();
      setState(() {
        _isOnline = connectivityResult != ConnectivityResult.none;
      });

      _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
        (ConnectivityResult result) {
          final newOnlineStatus = result != ConnectivityResult.none;

          if (newOnlineStatus != _isOnline) {
            setState(() {
              _isOnline = newOnlineStatus;
            });

            if (_isOnline && !_isRefreshing && !_hasLoadedData) {
              _refreshData();
            }
          }
        },
        onError: (error) {
          AppLogger.debug('Connectivity error: $error');
        },
      );
    } catch (e) {
      AppLogger.debug('Failed to initialize connectivity: $e');
    }
  }

  void _startAutoRefresh() {
    // Recharger uniquement si le QR ou le code unique à 6 chiffres manque encore,
    // afin de ne jamais faire disparaître ou clignoter le QR code pendant le scan.
    _refreshTimer = Timer.periodic(const Duration(seconds: 15), (timer) {
      if (_isOnline &&
          !_isRefreshing &&
          mounted &&
          (!_hasLoadedData || _lastUserCode == null)) {
        _refreshData(silent: _hasLoadedData);
      }
    });
  }

  void _refreshData({bool silent = false}) {
    if (mounted && !_isRefreshing) {
      setState(() {
        _isRefreshing = !silent;
        _userDataFuture = _loadUserData();
      });

      Timer(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            _isRefreshing = false;
          });
        }
      });
    }
  }

  Future<void> _manualRefresh() async {
    if (_isRefreshing) return;

    setState(() {
      _isRefreshing = true;
      _userDataFuture = _loadUserData();
    });

    await Future.delayed(const Duration(milliseconds: 500));

    if (mounted) {
      setState(() {
        _isRefreshing = false;
      });
    }
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _refreshTimer?.cancel();
    super.dispose();
  }

Widget _buildQrCodeWidget(String qrData, double size) {
  return QrcodeService.buildHighContrastQrView(data: qrData, size: size);
}

String _getEnlargeLabel(BuildContext context) {
  switch (Localizations.localeOf(context).languageCode) {
    case 'ar':
      return 'تكبير';
    case 'en':
      return 'Enlarge';
    default:
      return 'Agrandir';
  }
}

void _showFullscreenQrDialog(String qrData, int? userCode) {
  final screenSize = MediaQuery.of(context).size;
  final largeQrSize =
      (screenSize.shortestSide * 0.82).clamp(240.0, 360.0);

  showDialog(
    context: context,
    barrierColor: Colors.black87,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SizedBox(width: 40),
                const Text(
                  'QR Code',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  icon: const Icon(Icons.close, color: Colors.black87),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: _buildQrCodeWidget(qrData, largeQrSize),
            ),
            if (userCode != null) ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: _buildDigitBoxes(
                  userCode.toString().padLeft(6, '0'),
                ),
              ),
            ],
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
}

Widget _buildUnifiedIdentificationCard(String qrData, int? userCode) {
  final themeMode = ref.watch(themeProvider);
  final isDarkmode = themeMode == AppThemeMode.dark;
  final screenWidth = MediaQuery.of(context).size.width;
  final qrContainerSize = (screenWidth * 0.72).clamp(220.0, 310.0);

  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: isDarkmode ? const Color(0xFF0A0E27) : Colors.white,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.12),
          blurRadius: 25,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Column(
      children: [
        // Section QR Code haute lisibilité (noir pur sur blanc pur + large quiet zone)
        GestureDetector(
          onTap: () => _showFullscreenQrDialog(qrData, userCode),
          child: Container(
            width: qrContainerSize,
            height: qrContainerSize,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.25),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: _isRefreshing && !_hasLoadedData
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                    ),
                  )
                : Center(
                    child: _buildQrCodeWidget(qrData, qrContainerSize - 16),
                  ),
          ),
        ),

        const SizedBox(height: 10),
        InkWell(
          onTap: () => _showFullscreenQrDialog(qrData, userCode),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.zoom_out_map_rounded,
                  size: 16,
                  color: isDarkmode ? Colors.white70 : AppColors.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  _getEnlargeLabel(context),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDarkmode ? Colors.white70 : AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Section Code Unique
        if (userCode != null) ...[
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.8,
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: _buildDigitBoxes(
                    userCode.toString().padLeft(6, '0'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ] else ...[
          // ✅ Message informatif (pas d'erreur)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDarkmode 
                  ? Colors.orange.withValues(alpha: 0.15)
                  : Colors.orange[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDarkmode 
                    ? Colors.orange.withValues(alpha: 0.3)
                    : Colors.orange[200]!,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.hourglass_empty,
                  color: isDarkmode ? Colors.orange[300] : Colors.orange[700],
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                       // L10n?.codeencours ?? 
                        'Code en cours d\'attribution',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isDarkmode ? Colors.white : Colors.orange[900],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                       // L10n?.codedisponiblebientot ?? 
                        'Votre code unique sera disponible dans quelques instants',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDarkmode ? Colors.orange[200] : Colors.orange[700],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ],
    ),
  );
}

  Widget _buildErrorContent(String error) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(Icons.error_outline, color: Colors.red, size: 48),
          const SizedBox(height: 16),
          Text(
            'Erreur de chargement',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.red,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _getUserFriendlyErrorMessage(error),
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600], fontSize: 14),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _isRefreshing ? null : _manualRefresh,
            icon:
                _isRefreshing
                    ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                    : const Icon(Icons.refresh, size: 20),
            label: Text(_isRefreshing ? 'Tentative...' : 'Réessayer'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary.withValues(
                alpha: _isRefreshing ? 0.5 : 1,
              ),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  String _getUserFriendlyErrorMessage(String error) {
    if (error.contains('No internet connection')) {
      return 'Vérifiez votre connexion internet';
    } else if (error.contains('timeout')) {
      return 'Connexion trop lente, veuillez réessayer';
    } else if (error.contains('Authentication')) {
      return 'Session expirée, veuillez vous reconnecter';
    } else if (error.contains('no cached data')) {
      return 'Aucune donnée disponible hors ligne';
    } else {
      return 'Une erreur inattendue s\'est produite';
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeProvider);
    final isDarkMode = themeMode == AppThemeMode.dark;

    return Scaffold(
      backgroundColor: isDarkMode ? Color(0xFF0A0E27) : AppColors.lightSurface,
      body: CustomScrollView(
        slivers: [
          AppBarTypes.identificationAppBar(context),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Column(
                children: [
                  Expanded(
                    child: FutureBuilder<Map<String, dynamic>>(
                      future: _userDataFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          );
                        }

                        if (snapshot.hasError ||
                            snapshot.data?['error'] != null) {
                          return _buildErrorContent(
                            snapshot.error?.toString() ??
                                snapshot.data?['error'] ??
                                'Erreur inconnue',
                          );
                        }

                        final qrData = snapshot.data?['qrData'];
                        final userCode = snapshot.data?['userCode'];
                       


                        if (qrData == null) {
                          return _buildErrorContent(
                            'Données QR code non disponibles',
                          );
                        }

                        return Center(
                          child: SingleChildScrollView(
                            child: _buildUnifiedIdentificationCard(
                              qrData,
                              userCode,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildDigitBoxes(String code) {
    List<Widget> boxes = [];

    for (int i = 0; i < code.length; i++) {
      boxes.add(
        Container(
          width: 32, // Réduit de 40 à 32
          height: 32,
          margin: const EdgeInsets.symmetric(horizontal: 2), // Réduit la marge
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.3),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Center(
            child: Text(
              code[i],
              style: TextStyle(
                fontSize: 18, // Réduit de 30 à 18
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
                fontFeatures: [const FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      );
    }

    return boxes;
  }
}
