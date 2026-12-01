import 'package:flutter/foundation.dart';

import '../models/product.dart';
import '../repositories/catalog_repository.dart';

class CatalogProvider extends ChangeNotifier {
  final CatalogRepository repository;
  List<Product> products = [];
  bool loading = false;
  String? error;
  CatalogProvider(this.repository);
  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      products = await repository.load();
    } catch (e) {
      error = e.toString();
    }
    loading = false;
    notifyListeners();
  }

  Product? byId(String id) {
    for (final p in products) {
      if (p.id == id) return p;
    }
    return null;
  }
}
