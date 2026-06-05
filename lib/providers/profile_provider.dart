import 'package:flutter/foundation.dart';

import '../database/database_helper.dart';
import '../models/contact_model.dart';
import '../models/user_profile_model.dart';

/// Exposes the local user's profile and saved contacts, backed by SQLite.
class ProfileProvider extends ChangeNotifier {
  ProfileProvider({DatabaseHelper? db})
      : _db = db ?? DatabaseHelper.instance;

  final DatabaseHelper _db;

  UserProfile? _profile;
  List<Contact> _contacts = <Contact>[];

  /// The current profile (null until [load] completes).
  UserProfile? get profile => _profile;

  /// Saved transfer partners, most recent first.
  List<Contact> get contacts => _contacts;

  /// Top 5 contacts by transfer count (for analytics).
  List<Contact> get topContacts {
    final sorted = [..._contacts]
      ..sort((a, b) => b.transferCount.compareTo(a.transferCount));
    return sorted.take(5).toList();
  }

  /// Loads (or creates) the profile and contacts.
  Future<void> load() async {
    _profile = await _db.getOrCreateProfile();
    _contacts = await _db.getAllContacts();
    notifyListeners();
  }

  /// Persists an updated profile.
  Future<void> updateProfile(UserProfile updated) async {
    await _db.updateProfile(updated);
    _profile = updated;
    notifyListeners();
  }

  /// Reloads contacts from the database.
  Future<void> refreshContacts() async {
    _contacts = await _db.getAllContacts();
    notifyListeners();
  }

  /// Records a transfer with [deviceName], creating/updating its contact.
  Future<void> registerTransfer(String deviceName) async {
    await _db.updateContactTransferCount(deviceName);
    await refreshContacts();
  }

  /// Deletes a contact and refreshes the list.
  Future<void> deleteContact(String id) async {
    await _db.deleteContact(id);
    await refreshContacts();
  }
}
