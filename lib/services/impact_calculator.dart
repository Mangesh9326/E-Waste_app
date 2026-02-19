import '../screens/recycle_screen.dart'; // Ensure this points to your RecycleItem model definition

class ImpactCalculator {
  /// Coefficients: Environmental impact saved per 1 unit of item.
  ///
  /// Metrics:
  /// - trees: Trees saved
  /// - oil: Liters of oil saved
  /// - electricity: kWh of electricity saved
  /// - co2: kg of CO2 emissions reduced
  /// - landfill: Cubic feet of landfill space saved
  /// - water: Liters of water saved/purified
  /// - biodiesel: Liters of biodiesel potential
  /// - compost: kg of compost (mostly 0 for e-waste, kept for schema consistency)
  static const Map<String, Map<String, double>> _coefficients = {
    'Mobile': {
      'trees': 0.5,
      'oil': 0.2,
      'electricity': 5.0,
      'co2': 1.5,
      'landfill': 0.02,
      'water': 20.0,
      'biodiesel': 0.1,
      'compost': 0.0
    },
    'Laptop': {
      'trees': 0.5,
      'oil': 2.0,
      'electricity': 50.0,
      'co2': 15.0,
      'landfill': 0.5,
      'water': 200.0,
      'biodiesel': 1.0,
      'compost': 0.0
    },
    'Tablet': {
      'trees': 0.1,
      'oil': 0.5,
      'electricity': 15.0,
      'co2': 5.0,
      'landfill': 0.1,
      'water': 50.0,
      'biodiesel': 0.3,
      'compost': 0.0
    },
    'Battery': {
      'trees': 0.02,
      'oil': 0.1,
      'electricity': 2.0,
      'co2': 1.0,
      'landfill': 0.05, // High impact relative to size due to toxicity
      'water': 10.0,
      'biodiesel': 0.0,
      'compost': 0.0
    },
    'Appliances': {
      'trees': 1.2,
      'oil': 5.0,
      'electricity': 100.0,
      'co2': 30.0,
      'landfill': 2.0,
      'water': 500.0,
      'biodiesel': 2.5,
      'compost': 0.0
    },
    'Accessories': {
      'trees': 0.01,
      'oil': 0.05,
      'electricity': 1.0,
      'co2': 0.5,
      'landfill': 0.01,
      'water': 5.0,
      'biodiesel': 0.0,
      'compost': 0.0
    },
    'Other': {
      'trees': 0.01,
      'oil': 0.05,
      'electricity': 1.0,
      'co2': 0.5,
      'landfill': 0.01,
      'water': 5.0,
      'biodiesel': 0.0,
      'compost': 0.0
    }
  };

  /// Calculates the total impact for a list of [RecycleItem] objects.
  static Map<String, double> calculateTotalImpact(List<RecycleItem> items) {
    // Initialize totals with 0.0
    Map<String, double> total = {
      'trees': 0.0,
      'oil': 0.0,
      'electricity': 0.0,
      'co2': 0.0,
      'landfill': 0.0,
      'water': 0.0,
      'biodiesel': 0.0,
      'compost': 0.0
    };

    for (var item in items) {
      // Fetch coefficients for the item's category, default to 'Other' if not found
      // Note: This is case-sensitive, ensure category names match exactly (e.g. "Mobile")
      var coeff = _coefficients[item.category] ?? _coefficients['Other']!;

      int qty = item.quantity;

      // Accumulate impact: (Coefficient * Quantity)
      total.update('trees', (val) => val + (coeff['trees']! * qty));
      total.update('oil', (val) => val + (coeff['oil']! * qty));
      total.update('electricity', (val) => val + (coeff['electricity']! * qty));
      total.update('co2', (val) => val + (coeff['co2']! * qty));
      total.update('landfill', (val) => val + (coeff['landfill']! * qty));
      total.update('water', (val) => val + (coeff['water']! * qty));
      total.update('biodiesel', (val) => val + (coeff['biodiesel']! * qty));
      total.update('compost', (val) => val + (coeff['compost']! * qty));
    }

    return total;
  }
}