import 'package:flutter/material.dart';
import 'package:locals_only/controllers/customer_home_controller.dart';

class FilterDialogContent extends StatefulWidget {
  final double initialRadius;
  final double initialDiscount;
  final String initialPopularity;
  final String initialSort;
  final CustomerHomeController controller;

  const FilterDialogContent({
    Key? key,
    required this.initialRadius,
    required this.initialDiscount,
    required this.initialPopularity,
    required this.initialSort,
    required this.controller,
  }) : super(key: key);

  @override
  State<FilterDialogContent> createState() => _FilterDialogContentState();
}

class _FilterDialogContentState extends State<FilterDialogContent> {
  late double radiusValue;
  late double discountValue;
  late String popularityValue;
  late String sortValue;

  @override
  void initState() {
    super.initState();
    radiusValue = widget.initialRadius;
    discountValue = widget.initialDiscount;
    popularityValue = widget.initialPopularity;
    sortValue = widget.initialSort;
  }

  Widget _buildSortOption(
    String label,
    String value,
    String groupValue,
    Function(String) onChanged,
  ) {
    final isSelected = value == groupValue;
    return GestureDetector(
      onTap: () => onChanged(value),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? const Color(0xFF14B8A6) : Colors.grey[400]!,
                width: 2,
              ),
            ),
            child: Center(
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? const Color(0xFF14B8A6)
                      : Colors.transparent,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.black87,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Color(0xFF14B8A6),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'RADIUS',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.black54,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: const Color(0xFF14B8A6),
              inactiveTrackColor: Colors.grey[300],
              thumbColor: const Color(0xFF14B8A6),
              overlayColor: const Color(0xFF14B8A6).withOpacity(0.2),
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 8,
              ),
            ),
            child: Slider(
              value: radiusValue,
              min: 1,
              max: 20,
              onChanged: (value) {
                setState(() {
                  radiusValue = value;
                });
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  radiusValue >= 20.0
                      ? 'No Limit'
                      : '${radiusValue.toInt()} mile${radiusValue.toInt() > 1 ? 's' : ''}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
                const Text(
                  '20 miles',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'DISCOUNT',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.black54,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: const Color(0xFF14B8A6),
              inactiveTrackColor: Colors.grey[300],
              thumbColor: const Color(0xFF14B8A6),
              overlayColor: const Color(0xFF14B8A6).withOpacity(0.2),
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 8,
              ),
            ),
            child: Slider(
              value: discountValue,
              min: 0,
              max: 80,
              onChanged: (value) {
                setState(() {
                  discountValue = value;
                });
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${discountValue.toInt()}% min',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
                const Text(
                  '80%',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _buildSortOption('ALL', 'all', sortValue, (value) {
                  setState(() {
                    sortValue = value;
                  });
                }),
              ),
              Expanded(
                child: _buildSortOption(
                  'NEWEST',
                  'newest',
                  sortValue,
                  (value) {
                    setState(() {
                      sortValue = value;
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    widget.controller.resetFilters();
                  },
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.grey[400]!),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Reset',
                    style: TextStyle(
                      color: Colors.black87,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    // Apply filters
                    // If radiusValue is 20.0, treat it as "No Limit" (infinity)
                    // Otherwise use the value
                    final appliedRadius =
                        radiusValue >= 20.0 ? double.infinity : radiusValue;
                    widget.controller.applyFilters(
                      radius: appliedRadius,
                      discount: discountValue,
                      popularity: popularityValue,
                      sort: sortValue,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF14B8A6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Apply Filters',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

