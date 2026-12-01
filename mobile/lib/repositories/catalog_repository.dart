import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/product.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';

class CatalogRepository {
  final ApiService api;
  final bool demo;
  CatalogRepository(this.api, {bool? demo}) : demo = demo ?? Config.demo;
  Future<List<Product>> load() async {
    final List<dynamic> data = demo
        ? jsonDecode(await rootBundle.loadString('assets/catalog.json'))
        : await api.request('products/');
    return data
        .map((e) => Product.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}
