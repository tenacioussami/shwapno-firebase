import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwapno/models/product.dart';
import 'package:shwapno/providers/shop_provider.dart';
import 'package:shwapno/services/api_service.dart';
import 'package:shwapno/utils/constants.dart';

void main() {
  const rice = Product(
    id: 'rice',
    name: 'Rice',
    category: 'Pantry',
    image: '',
    description: '',
    unit: '5 kg',
    price: 36000,
    discount: 5,
    stock: 3,
    popularity: 1,
    rating: 4.5,
  );
  test('Discounts use integer paisa and delivery thresholds', () {
    expect(rice.salePrice, 34200);
    expect(CartQuote.calculate(68400, coupon: 'WELCOME10').total, 67560);
    expect(CartQuote.calculate(99999).delivery, 6000);
    expect(CartQuote.calculate(100000).delivery, 0);
    expect(CartQuote.calculate(100000, express: true).delivery, 10000);
    expect(CartQuote.calculate(0).total, 0);
    expect(bdt(67560), '৳675.60');
  });
  test('Stock limits, quantity changes and removal', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final shop = ShopProvider(
      prefs,
      ApiService(client: MockClient((_) async => http.Response('[]', 200))),
    )..setUser(null);
    shop.add(rice, 2);
    expect(shop.count, 2);
    expect(shop.quote([rice]).total, 74400);
    expect(() => shop.add(rice, 2), throwsA(isA<ApiException>()));
    shop.quantity(rice, 1);
    expect(shop.count, 1);
    shop.quantity(rice, 0);
    expect(shop.cart, isEmpty);
  });
  test('Cart and wishlist persist in isolated account scopes', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final shop = ShopProvider(
      prefs,
      ApiService(client: MockClient((_) async => http.Response('[]', 200))),
    )..setUser(null);
    shop.add(rice);
    await shop.toggleWish('rice');
    shop.setUser('12');
    expect(shop.cart, isEmpty);
    expect(shop.wishlist, isEmpty);
    shop.setUser(null);
    expect(shop.count, 1);
    expect(shop.wishlist, contains('rice'));
  });
}
