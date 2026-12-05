import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class MixMatchScreen extends StatefulWidget {
  const MixMatchScreen({super.key});

  @override
  State<MixMatchScreen> createState() => _MixMatchScreenState();
}

class _MixMatchScreenState extends State<MixMatchScreen> {
  Widget _header() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 7,
          runSpacing: 8,
          children: [
            const Text(
              'Mix',
              style: TextStyle(
                color: AppColors.azureSanMarino,
                fontWeight: FontWeight.w800,
                fontSize: 36,
              ),
            ),
            Container(
              width: 39,
              height: 39,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Color(0xFFA3C96A),
                shape: BoxShape.circle,
              ),
              child: const Text(
                '&',
                style: TextStyle(
                  color: AppColors.azureMartinique,
                  fontWeight: FontWeight.w900,
                  fontSize: 26,
                ),
              ),
            ),
            Transform.rotate(
              angle: -0.045,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAE0C6),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Text(
                  'Match',
                  style: TextStyle(
                    color: AppColors.azureMartinique,
                    fontWeight: FontWeight.w800,
                    fontSize: 31,
                  ),
                ),
              ),
            ),
            Transform.rotate(
              angle: 0.06,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE6AF),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Text(
                  'your way',
                  style: TextStyle(
                    color: AppColors.azureSanMarino,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Create, save, and share outfits from your own closet!',
          style: TextStyle(color: AppColors.azureDolphin, fontSize: 13),
        ),
      ],
    );
  }

  Widget _panel(String title, Widget child) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.whiteSolid,
        border: Border.all(color: AppColors.azureStBlue, width: 1.6),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.azureSanMarino,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.orangeLinen,
      appBar: AppBar(
        title: const Text('Mix & Match'),
        backgroundColor: AppColors.orangeLinen,
        foregroundColor: AppColors.azureMartinique,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _header(),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final closet = _panel(
                'Your closet',
                const Center(child: Text('Your clothes will appear here.')),
              );

              final builder = _panel(
                'Outfit builder',
                const Center(child: Text('Build your outfit here.')),
              );

              final details = _panel(
                'Outfit details',
                const Center(child: Text('Outfit form will appear here.')),
              );

              if (constraints.maxWidth <= 1000) {
                return Column(
                  children: [
                    closet,
                    const SizedBox(height: 16),
                    builder,
                    const SizedBox(height: 16),
                    details,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: closet),
                  const SizedBox(width: 14),
                  Expanded(flex: 4, child: builder),
                  const SizedBox(width: 14),
                  Expanded(flex: 3, child: details),
                ],
              );
            },
          ),
          const SizedBox(height: 28),
          const Text(
            'Saved outfits ★',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.azureSanMarino,
            ),
          ),
          const SizedBox(height: 14),
          _panel(
            'No saved outfits yet',
            const Text(
              'Your saved outfits will appear here.',
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }
}