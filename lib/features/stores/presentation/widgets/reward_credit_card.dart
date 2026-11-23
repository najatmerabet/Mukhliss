/// ============================================================
/// Reward Card Widget - Presentation Layer (Pastel Minimalist Style)
/// ============================================================
///
/// Carte affichant une récompense avec un style pastel très doux,
/// inspiré par l'image fournie par l'utilisateur.
library;

import 'package:flutter/material.dart';
import 'package:mukhliss/features/rewards/domain/entities/reward_entity.dart';


/// Définition des palettes de couleurs pastel
class PastelPalette {
  final Color background;
  final Color primary;

  const PastelPalette(this.background, this.primary);
}

const List<PastelPalette> _palettes = [
  // Violet
  PastelPalette(Color(0xFFF3E8FF), Color(0xFF6B21A8)),
  // Rouge/Rose clair
  PastelPalette(Color(0xFFFFE4E6), Color(0xFFE11D48)),
  // Bleu clair
  PastelPalette(Color(0xFFE0F2FE), Color(0xFF0284C7)),
  // Vert clair
  PastelPalette(Color(0xFFDCFCE7), Color(0xFF16A34A)),
  // Orange clair
  PastelPalette(Color(0xFFFFEDD5), Color(0xFFC2410C)),
];

/// Widget carte de récompense style "Pastel"
class RewardCreditCard extends StatelessWidget {
  final RewardEntity reward;
  final int index;
  final bool isDarkMode;
  final VoidCallback? onTap;

  const RewardCreditCard({
    super.key,
    required this.reward,
    required this.index,
    required this.isDarkMode,
    this.onTap,
  });

  IconData _getIconForIndex(int idx) {
    final icons = [
      Icons.headphones,
      Icons.local_offer_rounded,
      Icons.local_shipping_rounded,
      Icons.card_giftcard_rounded,
      Icons.star_rounded,
    ];
    return icons[idx % icons.length];
  }

  @override
  Widget build(BuildContext context) {
    final isActive = reward.isActive;
    
    // Sélectionner la palette en fonction de l'index
    final palette = _palettes[index % _palettes.length];
    
    // En mode sombre, on peut assombrir légèrement le fond ou garder les couleurs
    // pastel mais avec une opacité si besoin. Pour rester fidèle à l'image, on
    // utilise les pastels avec ajustement.
    final bgColor = isDarkMode ? palette.background.withValues(alpha: 0.15) : palette.background;
    final textColor = isDarkMode ? Colors.white : palette.primary;
    final descriptionColor = isDarkMode ? Colors.white70 : palette.primary.withValues(alpha: 0.7);

    return Container(
      width: 170, // Largeur carte verticale (comme l'image)
      margin: const EdgeInsets.only(right: 16, bottom: 8, top: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDarkMode ? Colors.white10 : Colors.transparent,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: isActive ? onTap : null,
          borderRadius: BorderRadius.circular(20),
          child: Opacity(
            opacity: isActive ? 1.0 : 0.6,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Icône dans un cercle blanc
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: isDarkMode ? Colors.white12 : Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _getIconForIndex(index),
                      color: palette.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Titre
                  Text(
                    reward.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                      height: 1.2,
                    ),
                  ),
                  
                  const SizedBox(height: 8),
                  
                  // Description
                  Expanded(
                    child: Text(
                      reward.description ?? 'Une récompense offerte pour votre fidélité.',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: descriptionColor,
                        height: 1.4,
                      ),
                    ),
                  ),
                  
                  // Pastille des points
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDarkMode ? Colors.white12 : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome, // Icône "sparkles"
                          color: palette.primary,
                          size: 14,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${reward.pointsRequired} Points',
                          style: TextStyle(
                            color: palette.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ],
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
}

/// Liste horizontale de cartes de récompenses
class RewardCardsList extends StatelessWidget {
  final List<RewardEntity> rewards;
  final bool isDarkMode;
  final void Function(RewardEntity)? onRewardTap;

  const RewardCardsList({
    super.key,
    required this.rewards,
    required this.isDarkMode,
    this.onRewardTap,
  });

  @override
  Widget build(BuildContext context) {
    if (rewards.isEmpty) {
      return _buildEmptyState(context);
    }

    return SizedBox(
      height: 240, // Hauteur ajustée pour les cartes verticales pastel
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: rewards.length,
        itemBuilder: (context, index) {
          final reward = rewards[index];
          return TweenAnimationBuilder(
            duration: Duration(milliseconds: 300 + (index * 100)),
            tween: Tween<double>(begin: 0, end: 1),
            builder: (context, double value, child) {
              return Transform.translate(
                offset: Offset(20 * (1 - value), 0),
                child: Opacity(
                  opacity: value,
                  child: RewardCreditCard(
                    reward: reward,
                    index: index,
                    isDarkMode: isDarkMode,
                    onTap:
                        onRewardTap != null ? () => onRewardTap!(reward) : null,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDarkMode
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.card_giftcard_outlined,
              size: 32,
              color: isDarkMode ? Colors.grey.shade500 : Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Aucune récompense',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }
}
