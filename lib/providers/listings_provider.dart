import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/listing.dart';
import '../services/listing_service.dart';

class ListingsProvider extends ChangeNotifier {
  final ListingService _service;

  ListingsProvider(this._service);

  bool busy = false;
  String? error;

  Stream<List<Listing>> watchAvailable() => _service.watchAvailable();
  Stream<List<Listing>> watchByCategory(String category) =>
      _service.watchByCategory(category);
  Stream<List<Listing>> watchMine(String uid) => _service.watchMine(uid);
  Stream<Listing?> watchOne(String id) => _service.watchOne(id);

  String query = '';
  String? filterCategory;
  String? filterCondition;

  List<Listing> applySearch(List<Listing> all) {
    var result = all;
    if (filterCategory != null) {
      result = result.where((l) => l.category == filterCategory).toList();
    }
    if (filterCondition != null) {
      result = result.where((l) => l.condition == filterCondition).toList();
    }
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty) {
      result = result
          .where(
            (l) =>
                l.title.toLowerCase().contains(q) ||
                l.description.toLowerCase().contains(q),
          )
          .toList();
    }
    return result;
  }

  void setQuery(String value) {
    query = value;
    notifyListeners();
  }

  void setFilters({String? category, String? condition}) {
    filterCategory = category;
    filterCondition = condition;
    notifyListeners();
  }

  void clearFilters() {
    filterCategory = null;
    filterCondition = null;
    notifyListeners();
  }

  Future<bool> createListing(Listing listing, List<File> photos) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _service.createListing(listing, photos);
      return true;
    } catch (e) {
      error = e.toString();
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> deleteListing(String id) => _service.deleteListing(id);
}
