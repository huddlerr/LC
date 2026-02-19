// business_type_data.dart
// business_type_field.dart
import 'package:flutter/material.dart';
import 'package:locals_only/consts/colors.dart';

class BusinessTypeData {
  static final List<String> categories = [
    // Food & Dining
    'Restaurant',
    'Fast Food',
    'Café',
    'Bakery',
    'Pizza Place',
    'Coffee Shop',
    'Ice Cream Shop',
    'Dessert Shop',
    'Food Truck',
    'Catering Service',
    'Bar & Grill',
    'Buffet',
    'Deli',
    'Juice Bar',
    'Sandwich Shop',

    // Retail & Shopping
    'Department Store',
    'Clothing Store',
    'Shoe Store',
    'Electronics Store',
    'Jewelry Store',
    'Bookstore',
    'Gift Shop',
    'Toy Store',
    'Sporting Goods Store',
    'Furniture Store',
    'Beauty Supply Store',
    'Pharmacy',
    'Convenience Store',
    'Grocery Store',
    'Supermarket',
    'Boutique',
    'Thrift Store',

    // Health & Wellness
    'Gym',
    'Fitness Center',
    'Yoga Studio',
    'Spa',
    'Massage Therapy',
    'Salon',
    'Barber Shop',
    'Nail Salon',
    'Dental Clinic',
    'Chiropractor',
    'Physical Therapy',
    'Nutritionist',
    'Mental Health Counseling',

    // Entertainment
    'Movie Theater',
    'Bowling Alley',
    'Arcade',
    'Theme Park',
    'Amusement Park',
    'Mini Golf',
    'Escape Room',
    'Trampoline Park',
    'Laser Tag',
    'Gaming Center',
    'Concert Venue',
    'Comedy Club',
    'Sports Arena',

    // Services
    'Dry Cleaning',
    'Laundromat',
    'Car Wash',
    'Photography Studio',
    'Event Planning',
    'Travel Agency',
    'Moving Service',
    'Storage Facility',
    'Printing Service',
    'Courier Service',
    'Tailoring Service',

    // Automotive
    'Auto Repair',
    'Oil Change',
    'Tire Shop',
    'Car Dealership',
    'Auto Parts Store',
    'Car Detailing',
    'Towing Service',
    'Smog Check',
    'Auto Body Shop',

    // Education
    'Tutoring Center',
    'Music School',
    'Dance Studio',
    'Art School',
    'Driving School',
    'Language School',
    'Preschool',
    'Daycare',
    'Martial Arts School',
    'Cooking School',

    // Home & Garden
    'Hardware Store',
    'Garden Center',
    'Home Improvement Store',
    'Landscaping Service',
    'Interior Design',
    'Cleaning Service',
    'Pest Control',
    'Plumbing Service',
    'Electrical Service',
    'HVAC Service',
    'Painting Service',
    'Roofing Service',

    // Professional Services
    'Accounting Firm',
    'Law Office',
    'Real Estate Agency',
    'Insurance Agency',
    'Tax Service',
    'Consulting Firm',
    'Marketing Agency',
    'IT Support',
    'Web Design',
    'Financial Planning',

    // Pet Services
    'Pet Store',
    'Veterinary Clinic',
    'Pet Grooming',
    'Dog Training',
    'Pet Boarding',
    'Pet Daycare',
    'Pet Sitting',
    'Aquarium Store',
    'Pet Photography',
  ];
}

class BusinessTypeField extends StatelessWidget {
  final String? selectedValue;
  final Function(String) onChanged;

  const BusinessTypeField({
    Key? key,
    this.selectedValue,
    required this.onChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const BusinessTypeSelectorScreen(),
          ),
        );
        if (result != null) {
          onChanged(result);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                selectedValue ?? 'Select Business Type',
                style: TextStyle(
                  color: selectedValue != null
                      ? Colors.black
                      : Colors.grey[600],
                  fontSize: 15,
                ),
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[600]),
          ],
        ),
      ),
    );
  }
}

// business_type_selector_screen.dart
class BusinessTypeSelectorScreen extends StatefulWidget {
  const BusinessTypeSelectorScreen({Key? key}) : super(key: key);

  @override
  State<BusinessTypeSelectorScreen> createState() =>
      _BusinessTypeSelectorScreenState();
}

class _BusinessTypeSelectorScreenState
    extends State<BusinessTypeSelectorScreen> {
  String searchQuery = '';

  List<String> get filteredCategories {
    if (searchQuery.isEmpty) {
      return BusinessTypeData.categories;
    }

    return BusinessTypeData.categories.where((category) {
      return category.toLowerCase().contains(searchQuery.toLowerCase());
    }).toList();
  }

  void handleParentSelect(String parent) {
    Navigator.pop(context, parent);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Header
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Appcolors.primary, Appcolors.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.only(top: 10.0),
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Select Business Type',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.white),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: TextField(
                          onChanged: (value) {
                            setState(() {
                              searchQuery = value;
                            });
                          },
                          decoration: InputDecoration(
                            hintText: 'Search categories...',
                            hintStyle: TextStyle(color: Colors.grey[400]),
                            prefixIcon: Icon(
                              Icons.search,
                              color: Colors.grey[400],
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Content
          Expanded(child: _buildParentList()),
        ],
      ),
    );
  }

  Widget _buildParentList() {
    return ListView.builder(
      key: const ValueKey('parent'),
      padding: const EdgeInsets.all(16),
      itemCount: filteredCategories.length,
      itemBuilder: (context, index) {
        final category = filteredCategories[index];

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            elevation: 2,
            child: InkWell(
              onTap: () => handleParentSelect(category),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        category,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.check_circle_outline,
                      size: 20,
                      color: Colors.grey[400],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// USAGE EXAMPLE in your form:
/*
class YourFormScreen extends StatefulWidget {
  @override
  _YourFormScreenState createState() => _YourFormScreenState();
}

class _YourFormScreenState extends State<YourFormScreen> {
  String? selectedBusinessType;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Business Type',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 8),
            BusinessTypeField(
              selectedValue: selectedBusinessType,
              onChanged: (value) {
                setState(() {
                  selectedBusinessType = value;
                });
                print('Selected: $value');
              },
            ),
          ],
        ),
      ),
    );
  }
}
*/
