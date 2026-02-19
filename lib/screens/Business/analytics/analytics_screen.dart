import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:get/get.dart';
import 'package:locals_only/controllers/analytics_controller.dart';
import 'package:locals_only/consts/colors.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Initialize the controller if not already initialized
    final AnalyticsController controller = Get.put(
      AnalyticsController(),
      tag: 'analytics',
    );

    return Scaffold(
      body: Stack(
        children: [
          // Purple gradient background
          Container(decoration: BoxDecoration(color: Appcolors.primary)),
          // Header in purple section
          SafeArea(child: _buildHeader(controller)),
          // White content area with rounded corners
          Positioned(
            top: 140,
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Appcolors.lightGray,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
              ),
              child: Obx(() {
                if (controller.isLoading) {
                  return Center(
                    child: CircularProgressIndicator(color: Appcolors.primary),
                  );
                }

                if (controller.errorMessage.isNotEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          controller.errorMessage,
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey.shade600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => controller.refreshData(),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => controller.refreshData(),
                  color: Appcolors.primary,
                  backgroundColor: Colors.white,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildStatsGrid(controller),
                        const SizedBox(height: 24),
                        _buildRedemptionStats(controller),
                        const SizedBox(height: 24),
                        _buildMostRedeemedOffers(controller),
                        const SizedBox(height: 24),
                        _buildOffersPerformance(context, controller),
                        const SizedBox(height: 24),
                        _buildCustomerFeedback(controller),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(AnalyticsController controller) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: const BoxDecoration(),
      child: Row(
        children: [
          const Text(
            'Analytics',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          // Refresh Button
          Container(
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white, size: 20),
              onPressed: () => controller.refreshData(),
              tooltip: 'Refresh Data',
            ),
          ),
          // Search Container
          // Container(
          //   padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          //   decoration: BoxDecoration(
          //     color: Colors.white.withOpacity(0.2),
          //     borderRadius: BorderRadius.circular(24),
          //   ),
          //   child: const Row(
          //     children: [
          //       Icon(Icons.search, color: Colors.white, size: 20),
          //       SizedBox(width: 8),
          //       Text(
          //         'Search...',
          //         style: TextStyle(color: Colors.white70, fontSize: 14),
          //       ),
          //     ],
          //   ),
          // ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(AnalyticsController controller) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Calculate responsive grid based on screen width
        final screenWidth = constraints.maxWidth;
        final crossAxisCount = screenWidth > 600 ? 4 : 2;
        final childAspectRatio = screenWidth > 600 ? 1.2 : 1.5;
        final spacing = screenWidth > 600 ? 12.0 : 16.0;

        return GridView.count(
          crossAxisCount: crossAxisCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: spacing,
          mainAxisSpacing: spacing,
          childAspectRatio: childAspectRatio,
          children: [
            _buildStatCard('${controller.totalOffers}', 'Total Offers Created'),
            _buildStatCard('${controller.activeOffers}', 'Active Offers'),
            _buildStatCard(
              '${controller.totalRedemptions}',
              'Total Redemptions',
            ),
            _buildStatCard(
              controller.averageRating.toStringAsFixed(1),
              'Average Ratings',
              icon: Icons.star,
              iconColor: Colors.amber,
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(
    String value,
    String label, {
    IconData? icon,
    Color? iconColor,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Calculate responsive sizes based on available space
        final cardWidth = constraints.maxWidth;
        final cardHeight = constraints.maxHeight;

        // Responsive font sizes
        final valueFontSize = cardWidth > 120 ? 36.0 : 28.0;
        final labelFontSize = cardWidth > 120 ? 13.0 : 11.0;
        final iconSize = cardWidth > 120 ? 16.0 : 14.0;

        // Responsive padding
        final horizontalPadding = cardWidth > 120 ? 20.0 : 16.0;
        final verticalPadding = cardHeight > 100 ? 20.0 : 16.0;

        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: verticalPadding,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: valueFontSize,
                  fontWeight: FontWeight.bold,
                  color: Appcolors.slateDark,
                ),
              ),
              SizedBox(height: cardHeight > 100 ? 8 : 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: iconColor, size: iconSize),
                    SizedBox(width: cardWidth > 120 ? 4 : 2),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: labelFontSize,
                        color: Appcolors.slateGray,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRedemptionStats(AnalyticsController controller) {
    final weeklyData = controller.weeklyRedemptions;
    final maxValue = weeklyData.isNotEmpty
        ? weeklyData
              .map((e) => (e['value'] as num).toDouble())
              .fold<double>(0, (p, c) => c > p ? c : p)
        : 50.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Redemption Stats',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Appcolors.slateDark,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 200,
            child: weeklyData.isEmpty
                ? const Center(child: Text('No data available'))
                : BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: maxValue + 10,
                      barTouchData: BarTouchData(enabled: false),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              if (value.toInt() >= 0 &&
                                  value.toInt() < weeklyData.length) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    weeklyData[value.toInt()]['day'] as String,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Appcolors.slateGray,
                                    ),
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 30,
                            getTitlesWidget: (value, meta) {
                              return Text(
                                value.toInt().toString(),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Appcolors.slateGray,
                                ),
                              );
                            },
                          ),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: maxValue > 0 ? maxValue / 5 : 10,
                        getDrawingHorizontalLine: (value) {
                          return FlLine(
                            color: Appcolors.slateBorder,
                            strokeWidth: 1,
                          );
                        },
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: weeklyData.asMap().entries.map((entry) {
                        final index = entry.key;
                        final data = entry.value;
                        return _buildBarGroup(
                          index,
                          (data['value'] as num).toDouble(),
                        );
                      }).toList(),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  BarChartGroupData _buildBarGroup(int x, double y) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: Appcolors.teal,
          width: 24,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(6),
            topRight: Radius.circular(6),
          ),
        ),
      ],
    );
  }

  Widget _buildMostRedeemedOffers(AnalyticsController controller) {
    final pieData = controller.mostRedeemedOffers;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Most Redeemed Offers',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Appcolors.slateDark,
            ),
          ),
          const SizedBox(height: 24),
          pieData.isEmpty
              ? const Center(child: Text('No data available'))
              : Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: pieData
                            .map(
                              (item) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _buildLegendItem(
                                  item['label'] as String,
                                  item['color'] as Color,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    SizedBox(
                      width: 150,
                      height: 150,
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 0,
                          sections: pieData
                              .map(
                                (item) => PieChartSectionData(
                                  value: item['percentage'] as double,
                                  title:
                                      '${(item['percentage'] as double).toInt()}%',
                                  color: item['color'] as Color,
                                  radius: 75,
                                  titleStyle: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  ],
                ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(fontSize: 14, color: Color(0xFF2D3748)),
        ),
      ],
    );
  }

  Widget _buildOffersPerformance(
    BuildContext context,
    AnalyticsController controller,
  ) {
    final offers = controller.offersPerformance;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              'Offers Performance',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Appcolors.slateDark,
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: MediaQuery.of(context).size.width - 32,
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Appcolors.teal,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                      ),
                    ),
                    child: const Row(
                      children: [
                        SizedBox(
                          width: 200,
                          child: Text(
                            'Offer Title',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        SizedBox(width: 16),
                        SizedBox(
                          width: 150,
                          child: Text(
                            'Created Date',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        SizedBox(width: 16),
                        SizedBox(
                          width: 150,
                          child: Text(
                            'Redemptions',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        SizedBox(width: 16),
                        SizedBox(
                          width: 120,
                          child: Text(
                            'Status',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                            textAlign: TextAlign.left,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (offers.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: Text('No offers available')),
                    )
                  else
                    Column(
                      children: [
                        ...offers
                            .map(
                              (offer) => _buildTableRow(
                                offer.title,
                                _formatDate(offer.createdAt),
                                '${offer.totalRedemptions}',
                                controller.getStatusText(offer.status),
                                offer.status.toLowerCase() == 'active',
                              ),
                            )
                            .toList(),
                        // Show More Button
                        if (controller.hasMoreItems)
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Center(
                              child: ElevatedButton(
                                onPressed: () => controller.loadMoreOffers(),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Appcolors.primary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: const Text(
                                  'Show More',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerFeedback(AnalyticsController controller) {
    final items = controller.recentFeedbacks;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Customer's Feedback",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Appcolors.slateDark,
          ),
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Center(child: Text('No feedback yet')),
          )
        else
          Column(
            children: items
                .map(
                  (f) => _buildFeedbackCard(
                    name: (f['name'] as String?) ?? 'Customer',
                    photoUrl: f['photoUrl'] as String?,
                    rating: (f['rating'] as num?)?.toDouble() ?? 0.0,
                    feedback: (f['feedback'] as String?) ?? '',
                    createdAt: f['createdAt'],
                  ),
                )
                .toList(),
          ),
      ],
    );
  }

  Widget _buildFeedbackCard({
    required String name,
    String? photoUrl,
    required double rating,
    required String feedback,
    required dynamic createdAt,
  }) {
    DateTime? dt;
    if (createdAt is Timestamp) dt = createdAt.toDate();
    if (createdAt is String) dt = DateTime.tryParse(createdAt);
    final dateText = dt != null ? _formatFullDate(dt) : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(shape: BoxShape.circle),
            clipBehavior: Clip.antiAlias,
            child: photoUrl != null && photoUrl.isNotEmpty
                ? Image.network(photoUrl, fit: BoxFit.cover)
                : Container(
                    color: Colors.grey[200],
                    child: const Icon(Icons.person, color: Colors.grey),
                  ),
          ),
          const SizedBox(width: 12),
          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Appcolors.slateDark,
                      ),
                    ),
                    if (dateText.isNotEmpty)
                      Text(
                        dateText,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                _buildStars(rating),
                const SizedBox(height: 6),
                Text(
                  feedback.isNotEmpty ? feedback : '—',
                  style: TextStyle(fontSize: 14, color: Appcolors.slateMedium),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStars(double rating) {
    final full = rating.floor();
    final half = (rating - full) >= 0.5;
    return Row(
      children: List.generate(5, (index) {
        if (index < full) {
          return const Icon(Icons.star, color: Colors.amber, size: 18);
        } else if (index == full && half) {
          return const Icon(Icons.star_half, color: Colors.amber, size: 18);
        }
        return const Icon(Icons.star_border, color: Colors.amber, size: 18);
      }),
    );
  }

  String _formatFullDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  Widget _buildTableRow(
    String title,
    String date,
    String redemptions,
    String status,
    bool isActive,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Appcolors.slateBorder, width: 1),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 200,
            child: Text(
              title,
              style: TextStyle(fontSize: 13, color: Appcolors.slateDark),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 150,
            child: Text(
              date,
              style: TextStyle(fontSize: 13, color: Appcolors.slateDark),
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 150,
            child: Text(
              redemptions,
              style: TextStyle(fontSize: 13, color: Appcolors.slateDark),
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 120,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _buildStatusChip(status, isActive),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String status, bool isActive) {
    final controller = Get.find<AnalyticsController>(tag: 'analytics');
    final bg = controller.getStatusColor(status).withOpacity(0.18);
    final fg = controller.getStatusTextColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        controller.getStatusText(status),
        style: TextStyle(fontSize: 12, color: fg, fontWeight: FontWeight.w600),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day.toString().padLeft(2, '0')}, ${date.year}';
  }
}
