import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class RestyleAuthShell extends StatelessWidget {
  const RestyleAuthShell({
    required this.bubbleText,
    required this.panelText,
    required this.title,
    required this.subtitle,
    required this.formChild,
    required this.footerChild,
    super.key,
  });

  final String bubbleText;
  final String panelText;
  final String title;
  final String subtitle;
  final Widget formChild;
  final Widget footerChild;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.orangeLinen,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 680;
                  return Container(
                    decoration: BoxDecoration(
                      gradient: isWide
                          ? const LinearGradient(
                              stops: [0.0, 0.476, 0.476, 1.0],
                              colors: [
                                AppColors.azureSanMarino,
                                AppColors.azureSanMarino,
                                AppColors.whiteSolid,
                                AppColors.whiteSolid,
                              ],
                            )
                          : null,
                      color: AppColors.whiteSolid,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: AppColors.azureMartinique,
                        width: 1.5,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.azureMartinique,
                          offset: Offset(0, 7),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: isWide
                        ? Row(
                            children: [
                              Expanded(
                                flex: 10,
                                child: _buildMascotPanel(isWide: true),
                              ),
                              Expanded(
                                flex: 11,
                                child: _buildFormPanel(),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                color: AppColors.azureSanMarino,
                                child: _buildMascotPanel(isWide: false),
                              ),
                              _buildFormPanel(),
                            ],
                          ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMascotPanel({required bool isWide}) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 24,
        vertical: isWide ? 36 : 24,
      ),
      child: Stack(
        children: [
          const Positioned(
            top: 8,
            left: 10,
            child: Icon(
              Icons.auto_awesome,
              size: 20,
              color: Color(0x55F9D27A),
            ),
          ),
          const Positioned(
            top: 42,
            left: 68,
            child: Icon(
              Icons.auto_awesome,
              size: 16,
              color: Color(0x55F9D27A),
            ),
          ),
          const Positioned(
            bottom: 8,
            right: 16,
            child: Icon(
              Icons.auto_awesome,
              size: 22,
              color: Color(0x55F9D27A),
            ),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    margin: const EdgeInsets.only(right: 12, bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.whiteSolid,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.azureMartinique,
                        width: 1.3,
                      ),
                    ),
                    child: Text(
                      bubbleText,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.azureMartinique,
                      ),
                    ),
                  ),
                ),
                Image.network(
                  'https://aulia-nur51-restyle.pws.cs.ui.ac.id/static/img/bunglon_hires.png',
                  height: isWide ? 210 : 140,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.checkroom_rounded,
                    size: 96,
                    color: AppColors.yellowPeachYellow,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  panelText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.whiteSolid,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormPanel() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.azureMartinique,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.azureDolphin,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 24),
          formChild,
          const SizedBox(height: 20),
          Center(child: footerChild),
        ],
      ),
    );
  }
}