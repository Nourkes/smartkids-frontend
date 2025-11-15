// lib/state/selected_child_store.dart
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SelectedChild {
  final int id;
  final String label;
  const SelectedChild({required this.id, required this.label});

  Map<String, dynamic> toJson() => {'id': id, 'label': label};
  static SelectedChild? fromJson(Map<String, dynamic>? j) =>
      (j == null) ? null : SelectedChild(id: j['id'], label: j['label']);
}

class SelectedChildStore extends ChangeNotifier {
  SelectedChild? _current;
  SelectedChild? get current => _current;

  Future<void> loadFromDisk() async {
    final sp = await SharedPreferences.getInstance();
    final id = sp.getInt('child_id');
    final label = sp.getString('child_label');
    if (id != null && label != null) {
      _current = SelectedChild(id: id, label: label);
      notifyListeners();
    }
  }

  Future<void> set(SelectedChild? v) async {
    _current = v;
    final sp = await SharedPreferences.getInstance();
    if (v == null) {
      await sp.remove('child_id');
      await sp.remove('child_label');
    } else {
      await sp.setInt('child_id', v.id);
      await sp.setString('child_label', v.label);
    }
    notifyListeners();
  }

  bool get hasChild => _current != null;
}
