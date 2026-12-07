import 'package:flutter/foundation.dart';

class FavoriteService {
  static final ValueNotifier<int> favoriteChangeNotifier = ValueNotifier(0);

  static void notifyChanged() {
    favoriteChangeNotifier.value++;
  }
}
