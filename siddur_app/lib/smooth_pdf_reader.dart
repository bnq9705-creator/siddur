import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'app_theme.dart';

/// רכיב תצוגת דפי PDF אחיד ומהיר לכל מסכי הקריאה באפליקציה (סידור, תהילים, תניא):
/// - יחס עמוד מדויק (425.2x637.8) ללא קפיצות גובה
/// - גלילה רציפה חלקה עם BouncingScrollPhysics, זום (Pinch-to-Zoom) וחימום מקדים של עמודים סמוכים
class SmoothPdfReader extends StatelessWidget {
  static const double pageAspectRatio = 425.2 / 637.8;

  final bool isContinuousScroll;
  final int itemCount;
  final ScrollController scrollController;
  final PageController pageController;
  final Widget Function(BuildContext context, int index, bool debounce) itemBuilder;
  final void Function(double itemExtent) onItemExtentResolved;
  final void Function(int index)? onPageChanged;

  const SmoothPdfReader({
    super.key,
    required this.isContinuousScroll,
    required this.itemCount,
    required this.scrollController,
    required this.pageController,
    required this.itemBuilder,
    required this.onItemExtentResolved,
    this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (isContinuousScroll) {
      return LayoutBuilder(
        builder: (ctx, constraints) {
          final pageHeight = (constraints.maxWidth / pageAspectRatio).clamp(400.0, 1400.0);
          onItemExtentResolved(pageHeight);
          return Container(
            color: Colors.white,
            child: InteractiveViewer(
              minScale: 1.0,
              maxScale: 3.5,
              panEnabled: true,
              child: ListView.builder(
                controller: scrollController,
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                scrollCacheExtent: ScrollCacheExtent.pixels(pageHeight * 2.5),
                padding: EdgeInsets.zero,
                itemCount: itemCount,
                itemExtent: pageHeight,
                itemBuilder: (ctx, idx) => DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: AppTheme.borderWarm.withValues(alpha: 0.45),
                        width: 0.6,
                      ),
                    ),
                  ),
                  child: itemBuilder(ctx, idx, false),
                ),
              ),
            ),
          );
        },
      );
    }

    return Container(
      color: Colors.white,
      child: PageView.builder(
        controller: pageController,
        physics: const BouncingScrollPhysics(),
        itemCount: itemCount,
        onPageChanged: onPageChanged,
        itemBuilder: (ctx, idx) => InteractiveViewer(
          minScale: 1.0,
          maxScale: 4.0,
          child: itemBuilder(ctx, idx, false),
        ),
      ),
    );
  }
}
