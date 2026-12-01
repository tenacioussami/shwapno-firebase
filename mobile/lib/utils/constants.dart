abstract final class Config {
  static const apiUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:5000/api',
  );
  static const demo = bool.fromEnvironment('DEMO_MODE', defaultValue: false);
  static const categories = [
    'Fruits',
    'Vegetables',
    'Dairy & Eggs',
    'Meat & Fish',
    'Pantry',
    'Snacks',
    'Beverages',
    'Bakery',
    'Household',
  ];
}

String bdt(int paisa) =>
    '৳${(paisa / 100).toStringAsFixed(paisa % 100 == 0 ? 0 : 2)}';
int toPaisa(dynamic value) => (double.parse(value.toString()) * 100).round();
