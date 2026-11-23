/// ============================================================
/// Offers Screen - Presentation Layer (Design Original Restauré)
/// ============================================================
///
/// Écran affichant les offres disponibles et réclamées par l'utilisateur.
/// Design original avec onglets, gradients et animations.
library;

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mukhliss/l10n/app_localizations.dart';
import 'package:mukhliss/core/theme/app_theme.dart';
import 'package:mukhliss/core/providers/auth_provider.dart';
import 'package:mukhliss/core/providers/theme_provider.dart';
import 'package:mukhliss/core/widgets/Appbar/app_bar_types.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

// Providers et entités
import 'package:mukhliss/features/rewards/rewards.dart';
import '../providers/client_offer_provider.dart';
import '../../data/services/client_offer_service.dart';

class MyOffersScreen extends ConsumerStatefulWidget {
  const MyOffersScreen({super.key});

  @override
  ConsumerState<MyOffersScreen> createState() => _MyOffersScreenState();
}

class _MyOffersScreenState extends ConsumerState<MyOffersScreen>
    with TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  bool _hasConnection = true;
  StreamSubscription<ConnectivityResult>? _connectivitySubscription;
  bool _isCheckingConnectivity = true;
  late AnimationController _shimmerController;
  late AnimationController _fadeController;
  late TabController _tabController;
  String? _selectedStoreId;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _checkConnectivity();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _shimmerController.dispose();
    _fadeController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _checkConnectivity() async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      if (mounted) {
        setState(() {
          _hasConnection = connectivityResult != ConnectivityResult.none;
          _isCheckingConnectivity = false;
        });
      }

      _connectivitySubscription?.cancel();
      _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
        result,
      ) {
        if (mounted) {
          setState(() {
            _hasConnection = result != ConnectivityResult.none;
          });
          if (_hasConnection) {
            final clientId = ref.read(currentClientIdProvider);
            if (clientId != null) {
              ref.invalidate(clientOffersProvider(clientId));
            }
            ref.invalidate(allRewardsProvider);
          }
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasConnection = false;
          _isCheckingConnectivity = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final themeMode = ref.watch(themeProvider);
    final isDarkMode = themeMode == AppThemeMode.dark;

    return Scaffold(
      backgroundColor:
          isDarkMode ? const Color(0xFF0A0E27) : const Color(0xFFF8F9FE),
      body: NestedScrollView(
        physics: const BouncingScrollPhysics(),
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            AppBarTypes.offersAppBar(context),
            _buildTabBar(l10n, isDarkMode),
            _buildStoreFilter(isDarkMode),
          ];
        },
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildAvailableOffers(l10n, isDarkMode),
            _buildUsedOffers(l10n, isDarkMode),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar(AppLocalizations? l10n, bool isDarkMode) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      sliver: SliverToBoxAdapter(
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF1A1F36) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDarkMode
                  ? Colors.white.withValues(alpha: 0.1)
                  : Colors.black.withValues(alpha: 0.08),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isDarkMode ? const Color(0xFF1A1F36) : Colors.grey[100],
              borderRadius: BorderRadius.circular(20),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6366F1).withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              labelColor: Colors.white,
              unselectedLabelColor:
                  isDarkMode ? Colors.white70 : Colors.grey[700],
              labelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              indicatorPadding: EdgeInsets.zero,
              labelPadding: const EdgeInsets.symmetric(horizontal: 4),
              tabs: [
                Tab(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        l10n?.offredisponible ?? 'Disponibles',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
                Tab(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        l10n?.offreutilise ?? 'Utilisées',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStoreFilter(bool isDarkMode) {
    final rewardsAsync = ref.watch(allRewardsProvider);
    
    return rewardsAsync.maybeWhen(
      data: (rewards) {
        if (rewards.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());
        
        final Map<String, String> stores = {};
        for (var r in rewards) {
          if (r.storeName != null && r.storeId.isNotEmpty) {
            stores[r.storeId] = r.storeName!;
          }
        }
        
        if (stores.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());

        return SliverToBoxAdapter(
          child: Container(
            height: 36,
            margin: const EdgeInsets.only(bottom: 8),
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              physics: const BouncingScrollPhysics(),
              children: [
                _buildFilterChip('Tous', null, isDarkMode),
                const SizedBox(width: 8),
                ...stores.entries.map((e) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _buildFilterChip(e.value, e.key, isDarkMode),
                  );
                }),
              ],
            ),
          ),
        );
      },
      orElse: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
    );
  }

  Widget _buildFilterChip(String label, String? storeId, bool isDarkMode) {
    final isSelected = _selectedStoreId == storeId;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedStoreId = selected ? storeId : null;
        });
      },
      selectedColor: isDarkMode ? const Color(0xFF6366F1).withValues(alpha: 0.2) : const Color(0xFF6366F1).withValues(alpha: 0.1),
      labelStyle: TextStyle(
        color: isSelected 
            ? const Color(0xFF6366F1)
            : (isDarkMode ? Colors.white70 : Colors.black87),
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
        fontSize: 13,
      ),
      backgroundColor: isDarkMode ? const Color(0xFF1A1F36) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected 
              ? const Color(0xFF6366F1)
              : (isDarkMode ? Colors.white24 : Colors.grey.shade300),
        ),
      ),
      showCheckmark: false,
    );
  }

  Widget _buildAvailableOffers(AppLocalizations? l10n, bool isDarkMode) {
    if (_isCheckingConnectivity) {
      return _buildConnectivityCheckWidget();
    }

    if (!_hasConnection) {
      return _buildNoConnectionWidget(l10n, isDarkMode);
    }

    final rewardsAsync = ref.watch(allRewardsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(allRewardsProvider);
      },
      child: rewardsAsync.when(
        data: (rewards) {
          var filteredRewards = rewards;
          if (_selectedStoreId != null) {
            filteredRewards = rewards.where((r) => r.storeId == _selectedStoreId).toList();
          }

          if (filteredRewards.isEmpty) {
            return _buildNoRewardsWidget(l10n, isDarkMode, false);
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 24),
            physics: const BouncingScrollPhysics(),
            itemCount: filteredRewards.length,
            itemBuilder: (context, index) {
              return TweenAnimationBuilder(
                duration: Duration(milliseconds: 400 + (index * 100)),
                tween: Tween<double>(begin: 0, end: 1),
                builder: (context, double value, child) {
                  return Transform.translate(
                    offset: Offset(0, 20 * (1 - value)),
                    child: Opacity(
                      opacity: value,
                      child: _buildRewardCard(filteredRewards[index], isDarkMode, index),
                    ),
                  );
                },
              );
            },
          );
        },
        loading: () => _buildLoadingWidget(isDarkMode),
        error: (error, _) => _buildNoConnectionWidget(l10n, isDarkMode),
      ),
    );
  }

  Widget _buildUsedOffers(AppLocalizations? l10n, bool isDarkMode) {
    if (_isCheckingConnectivity) {
      return _buildConnectivityCheckWidget();
    }

    if (!_hasConnection) {
      return _buildNoConnectionWidget(l10n, isDarkMode);
    }

    final clientId = ref.watch(currentClientIdProvider);
    final clientOffersAsync = ref.watch(clientOffersProvider(clientId ?? ''));

    return RefreshIndicator(
      onRefresh: () async {
        if (clientId != null) {
          ref.invalidate(clientOffersProvider(clientId));
        }
      },
      child: clientOffersAsync.when(
        data: (clientOffers) {
          var filteredOffers = clientOffers;
          if (_selectedStoreId != null) {
            filteredOffers = clientOffers.where((o) => o.reward.storeId == _selectedStoreId).toList();
          }

          if (filteredOffers.isEmpty) {
            return _buildNoRewardsWidget(l10n, isDarkMode, true);
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 24),
            physics: const BouncingScrollPhysics(),
            itemCount: filteredOffers.length,
            itemBuilder: (context, index) {
              return TweenAnimationBuilder(
                duration: Duration(milliseconds: 400 + (index * 100)),
                tween: Tween<double>(begin: 0, end: 1),
                builder: (context, double value, child) {
                  return Transform.translate(
                    offset: Offset(0, 20 * (1 - value)),
                    child: Opacity(
                      opacity: value,
                      child: _buildClaimedRewardCard(
                        filteredOffers[index],
                        isDarkMode,
                        index,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
        loading: () => _buildLoadingWidget(isDarkMode),
        error: (error, _) => _buildNoConnectionWidget(l10n, isDarkMode),
      ),
    );
  }

  Widget _buildNoConnectionWidget(AppLocalizations? l10n, bool isDarkMode) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDarkMode
                  ? [const Color(0xFF1E2337), const Color(0xFF0F1425)]
                  : [Colors.white, const Color(0xFFF8F9FE)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.red.withValues(alpha: 0.3),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.red.withValues(alpha: 0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF6B6B), Color(0xFFEE5A6F)],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF6B6B).withValues(alpha: 0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.wifi_off_rounded,
                  size: 48,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                l10n?.somethingwrong ?? "Problème de connexion",
                style: TextStyle(
                  color: isDarkMode ? Colors.white : const Color(0xFF1A1F36),
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                "Vérifiez votre connexion internet",
                style: TextStyle(
                  color: isDarkMode ? Colors.white70 : Colors.black54,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF6B6B), Color(0xFFEE5A6F)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF6B6B).withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _checkConnectivity,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    l10n?.retry ?? 'Réessayer',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoRewardsWidget(
    AppLocalizations? l10n,
    bool isDarkMode,
    bool isUsed,
  ) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDarkMode
                  ? [const Color(0xFF1E2337), const Color(0xFF0F1425)]
                  : [Colors.white, const Color(0xFFF8F9FE)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isDarkMode ? Colors.white10 : Colors.black12,
              width: 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primary.withValues(alpha: 0.2),
                      AppColors.primary.withValues(alpha: 0.1),
                    ],
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isUsed ? Icons.history_rounded : Icons.emoji_events_rounded,
                  size: 56,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                isUsed
                    ? l10n?.aucunoffre ?? 'Aucune offre utilisée'
                    : l10n?.nooffre ?? 'Aucune récompense disponible',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isDarkMode ? Colors.white : const Color(0xFF1A1F36),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                "Revenez bientôt pour découvrir de nouvelles offres",
                style: TextStyle(
                  fontSize: 14,
                  color: isDarkMode ? Colors.white60 : Colors.black54,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingWidget(bool isDarkMode) {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: 3,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          height: 200,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDarkMode
                  ? [const Color(0xFF1E2337), const Color(0xFF0F1425)]
                  : [Colors.white, const Color(0xFFF8F9FE)],
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: AnimatedBuilder(
            animation: _shimmerController,
            builder: (context, child) {
              return ShaderMask(
                shaderCallback: (bounds) {
                  return LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.transparent,
                      Colors.white.withValues(alpha: 0.1),
                      Colors.transparent,
                    ],
                    stops: [
                      _shimmerController.value - 0.3,
                      _shimmerController.value,
                      _shimmerController.value + 0.3,
                    ],
                  ).createShader(bounds);
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildConnectivityCheckWidget() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.primary.withValues(alpha: 0.1),
              AppColors.primary.withValues(alpha: 0.05),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
            const SizedBox(width: 16),
            Text(
              'Vérification de la connexion...',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRewardCard(RewardEntity reward, bool isDarkMode, int index) {
    final titleColor = isDarkMode ? Colors.white : const Color(0xFF111827);
    final descColor = isDarkMode ? Colors.white70 : const Color(0xFF6B7280);
    
    // Palette très douce pour les icônes
    final palettes = [
      (bg: const Color(0xFFEEF2FF), iconColor: const Color(0xFF4F46E5), icon: Icons.local_offer_rounded), // Indigo pastel
      (bg: const Color(0xFFFEF2F2), iconColor: const Color(0xFFE11D48), icon: Icons.local_offer_rounded), // Rose pastel
      (bg: const Color(0xFFF0FDF4), iconColor: const Color(0xFF16A34A), icon: Icons.card_giftcard_rounded), // Vert pastel
      (bg: const Color(0xFFFDF4FF), iconColor: const Color(0xFFC026D3), icon: Icons.local_offer_rounded), // Fuchsia pastel
    ];
    final p = palettes[index % palettes.length];

    // Fond pastel très léger pour donner de la vie au lieu du blanc pur
    final bgColor = isDarkMode ? p.iconColor.withValues(alpha: 0.05) : p.bg;
    final shadowColor = isDarkMode ? Colors.transparent : p.iconColor.withValues(alpha: 0.1);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(
          color: isDarkMode ? Colors.white.withValues(alpha: 0.05) : Colors.grey.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: (reward.isActive && !reward.isExpired) ? () {} : null,
          borderRadius: BorderRadius.circular(20),
          child: Opacity(
            opacity: (reward.isActive && !reward.isExpired) ? 1.0 : 0.5,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: reward.storeLogoUrl == null ? LinearGradient(
                      colors: [p.iconColor.withValues(alpha: 0.6), p.iconColor],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ) : null,
                    color: isDarkMode ? p.iconColor.withValues(alpha: 0.2) : p.bg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: p.iconColor.withValues(alpha: 0.3),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: p.iconColor.withValues(alpha: 0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                    image: reward.storeLogoUrl != null
                        ? DecorationImage(
                            image: NetworkImage(reward.storeLogoUrl!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: reward.storeLogoUrl == null
                      ? Icon(
                          p.icon,
                          color: Colors.white,
                          size: 24,
                        )
                      : null,
                ),
                  const SizedBox(width: 16),
                  
                  // Textes
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reward.name,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: titleColor,
                            letterSpacing: -0.3,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          reward.storeName ?? 'Magasin',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: descColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (reward.storeAddress != null) ...[
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(Icons.location_on_rounded, size: 10, color: descColor.withValues(alpha: 0.8)),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  reward.storeAddress!,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w400,
                                    color: descColor.withValues(alpha: 0.8),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (reward.endDate != null) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                reward.isExpired ? Icons.error_outline_rounded : Icons.access_time_rounded,
                                size: 12,
                                color: reward.isExpired ? Colors.red.shade400 : Colors.orange.shade500,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                reward.isExpired 
                                    ? 'Expiré' 
                                    : 'Expire le ${reward.endDate!.day.toString().padLeft(2, '0')}/${reward.endDate!.month.toString().padLeft(2, '0')}/${reward.endDate!.year}',
                                style: TextStyle(
                                  color: reward.isExpired ? Colors.red.shade400 : Colors.orange.shade500,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ] else if (!reward.isActive) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                Icons.block_rounded,
                                size: 12,
                                color: Colors.red.shade400,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Épuisé',
                                style: TextStyle(
                                  color: Colors.red.shade400,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  
                  // Badge Minimaliste mais Vibrant de Points
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [p.iconColor.withValues(alpha: 0.8), p.iconColor],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: p.iconColor.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      '${reward.pointsRequired} pts',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildClaimedRewardCard(ClaimedOffer offer, bool isDarkMode, int index) {
    final titleColor = isDarkMode ? Colors.white : const Color(0xFF111827);
    final descColor = isDarkMode ? Colors.white70 : const Color(0xFF6B7280);
    
    final primaryColor = const Color(0xFF16A34A);
    final bgColor = isDarkMode ? primaryColor.withValues(alpha: 0.05) : const Color(0xFFF0FDF4); // Vert pastel très clair
    final shadowColor = isDarkMode ? Colors.transparent : primaryColor.withValues(alpha: 0.1);
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(
          color: isDarkMode ? Colors.white.withValues(alpha: 0.05) : Colors.grey.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: () {},
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Logo Magasin ou Icône Check
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: offer.reward.storeLogoUrl == null ? LinearGradient(
                      colors: [primaryColor.withValues(alpha: 0.6), primaryColor],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ) : null,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: primaryColor.withValues(alpha: 0.3),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withValues(alpha: 0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                    image: offer.reward.storeLogoUrl != null
                        ? DecorationImage(
                            image: NetworkImage(offer.reward.storeLogoUrl!),
                            fit: BoxFit.cover,
                            colorFilter: ColorFilter.mode(
                              Colors.black.withValues(alpha: 0.2),
                              BlendMode.darken,
                            ),
                          )
                        : null,
                  ),
                  child: offer.reward.storeLogoUrl == null
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: Colors.white,
                          size: 24,
                        )
                      : null,
                ),
                const SizedBox(width: 16),
                
                // Textes
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        offer.reward.name,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: titleColor,
                          letterSpacing: -0.3,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  offer.reward.storeName ?? 'Magasin',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: descColor,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (offer.reward.storeAddress != null) ...[
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Icon(Icons.location_on_rounded, size: 10, color: descColor.withValues(alpha: 0.8)),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          offer.reward.storeAddress!,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w400,
                                            color: descColor.withValues(alpha: 0.8),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _formatDate(offer.claimedAt),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: descColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}
