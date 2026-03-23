import 'package:flutter/material.dart';

import '../theme/app_design_system.dart';
import 'shimmer_loading.dart';

class RestaurantCardSkeleton extends StatelessWidget {
  const RestaurantCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF141A2F), AppDesignSystem.surface],
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppDesignSystem.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerLoading(
                width: 108,
                height: 122,
                borderRadius: BorderRadius.all(Radius.circular(24)),
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerLoading(height: 22, width: 150),
                    SizedBox(height: 10),
                    ShimmerLoading(height: 16, width: 90),
                    SizedBox(height: 10),
                    ShimmerLoading(height: 14, width: 180),
                    SizedBox(height: 8),
                    ShimmerLoading(height: 14, width: 160),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 14),
          ShimmerLoading(height: 46, width: double.infinity),
        ],
      ),
    );
  }
}
