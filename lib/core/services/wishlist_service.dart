import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/dashboard_models.dart';

class WishlistService extends ChangeNotifier {
  static final WishlistService instance = WishlistService._();
  WishlistService._();

  static const String _storageKey = 'user_wishlist_properties_v1';
  final Map<String, PropertyModel> _items = {};
  bool _loaded = false;

  List<PropertyModel> get items => _items.values.toList();

  bool isWishlisted(String propertyId) => _items.containsKey(propertyId);

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_storageKey) ?? [];
      _items.clear();
      for (final entry in raw) {
        final decoded = jsonDecode(entry);
        if (decoded is Map<String, dynamic>) {
          final prop = PropertyModel.fromJson(decoded);
          if (prop.id.isNotEmpty) {
            _items[prop.id] = prop;
          }
        }
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> toggle(PropertyModel property) async {
    await ensureLoaded();
    if (_items.containsKey(property.id)) {
      _items.remove(property.id);
    } else {
      _items[property.id] = property;
    }
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = _items.values.map((p) => jsonEncode(p.toJson())).toList();
      await prefs.setStringList(_storageKey, encoded);
    } catch (_) {}
  }
}
