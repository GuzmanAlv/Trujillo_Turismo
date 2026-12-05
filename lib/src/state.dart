import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'package:flutter/foundation.dart';

import 'storage.dart';
import 'editorial.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'event.dart';
import 'district.dart';
import 'services.dart';

class AppState extends ChangeNotifier {
  AppState({LocalStore? store, ReminderService? reminderService})
    : prefs = store ?? PreferencesStore(),
      reminders = reminderService ?? ReminderService();
  late final EditorialRepository editorial = EditorialRepository(prefs);
  bool get isAdministrator => loggedIn && editorial.admin;
  bool get isOrganizer => loggedIn && editorial.organizer;
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );
  static Future<void>? _googleInitialization;
  bool get googleSignInAvailable =>
      firebaseReady &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      googleWebClientId.isNotEmpty;

  Future<bool> authenticateGoogle() async {
    if (!googleSignInAvailable) {
      throw StateError('El acceso con Google no está configurado.');
    }
    try {
      await (_googleInitialization ??= GoogleSignIn.instance.initialize(
        serverClientId: googleWebClientId,
      ));
      // Clear a stale Credential Manager session before a fresh account choice.
      await GoogleSignIn.instance.signOut();
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw StateError('Google no devolvió una sesión válida.');
      }
      final credential = await FirebaseAuth.instance.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
      await _savePersonalData();
      name = credential.user!.displayName ?? 'Explorador';
      email = credential.user!.email;
      await _loadPersonalData();
      await refreshEditorial();
      for (final event in events.where((e) => saved.contains(e.id))) {
        await _schedulePreferredReminders(event);
      }
      notifyListeners();
      return true;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return false;
      throw StateError(
        'No pudimos entrar con Google. Revisa la conexión e inténtalo de nuevo.',
      );
    }
  }

  Future<void> refreshEditorial() async {
    editorial.database = firebaseReady ? FirebaseFirestore.instance : null;
    final user = firebaseReady ? FirebaseAuth.instance.currentUser : null;
    editorial.admin = false;
    editorial.organizer = false;
    final legacyDrafts = List<Map<String, dynamic>>.of(drafts);
    final legacyApplication = organizerApplication;
    final token = await user?.getIdTokenResult(true);
    const demoAdmin = String.fromEnvironment('DEMO_ADMIN_EMAIL');
    await editorial.refresh(
      loggedIn ? (user?.uid ?? email ?? name) : null,
      isAdmin: firebaseReady
          ? (token?.claims?['admin'] == true)
          : !live && demoAdmin.isNotEmpty && email == demoAdmin.toLowerCase(),
    );
    if (!firebaseReady && editorial.userId != null) {
      final migrationKey = 'editorialMigrated:${editorial.userId!}';
      if (await prefs.getBool(migrationKey) != true) {
        if (editorial.applications.isEmpty && legacyApplication != null) {
          await editorial.apply({
            ...legacyApplication,
            'description':
                legacyApplication['description'] ??
                legacyApplication['activity'] ??
                '',
            'website':
                legacyApplication['website'] ??
                legacyApplication['evidence'] ??
                '',
          });
        }
        if (editorial.submissions.isEmpty) {
          for (final draft in legacyDrafts.where((d) => d['id'] == null)) {
            await editorial.save(draft);
          }
        }
        await prefs.setBool(migrationKey, true);
      }
    }
    organizerApplication = editorial.applications
        .where((a) => a['ownerId'] == editorial.userId)
        .firstOrNull;
    drafts = editorial.submissions
        .where((d) => d['ownerId'] == editorial.userId)
        .toList();
    notifyListeners();
  }

  static const live = bool.fromEnvironment('FIREBASE_ENABLED');
  static const includeBundledFlyers = bool.fromEnvironment(
    'INCLUDE_BUNDLED_FLYERS',
    defaultValue: true,
  );
  static const mapsEnabled = bool.fromEnvironment('MAPS_ENABLED');
  final LocalStore prefs;
  final ReminderService reminders;
  List<CulturalEvent> events = [];
  List<CulturalEvent> _bundledEvents = [];
  Set<String> saved = {},
      liked = {},
      reminderIds = {},
      dayBeforeReminderIds = {},
      interests = {'Danza', 'Arte'};
  List<Map<String, dynamic>> drafts = [];
  Map<String, dynamic>? organizerApplication;
  String? name, email, startupMessage;
  String? profileAvatarId, profilePhotoPath;
  bool firebaseReady = false;
  bool hourRemindersEnabled = false, dayRemindersEnabled = false;
  bool demoCatalog = true;
  bool interestsChosen = false;
  double? latitude, longitude;
  String district = 'Trujillo';
  bool get loggedIn => name != null;
  Future<void> initialize() async {
    final anchorText = await prefs.getString('demoAnchor');
    final anchor = DateTime.tryParse(anchorText ?? '') ?? DateTime.now();
    final earliestAnchor = DateTime(2026, 11, 26);
    final demoAnchor = anchor.isBefore(earliestAnchor)
        ? earliestAnchor
        : anchor;
    await prefs.setString('demoAnchor', demoAnchor.toIso8601String());
    _bundledEvents = [...demoEvents(demoAnchor), ...flyerEvents()];
    events = List.of(_bundledEvents);
    saved = (await prefs.getStringList('saved') ?? []).toSet();
    liked = (await prefs.getStringList('liked') ?? []).toSet();
    reminderIds = (await prefs.getStringList('reminders') ?? []).toSet();
    dayBeforeReminderIds =
        (await prefs.getStringList('dayBeforeReminders') ?? []).toSet();
    hourRemindersEnabled =
        await prefs.getBool('hourRemindersEnabled') ?? reminderIds.isNotEmpty;
    dayRemindersEnabled =
        await prefs.getBool('dayRemindersEnabled') ??
        dayBeforeReminderIds.isNotEmpty;
    interests = (await prefs.getStringList('interests') ?? ['Danza', 'Arte'])
        .toSet();
    name = await prefs.getString('demoName');
    email = await prefs.getString('demoEmail');
    profileAvatarId = await prefs.getString('profileAvatarId');
    profilePhotoPath = await prefs.getString('profilePhotoPath');
    interestsChosen = await prefs.getBool('interestsChosen') ?? false;
    district = await prefs.getString('currentDistrict') ?? 'Trujillo';
    await prefs.remove('nearby');
    final storedDrafts = await prefs.getString('drafts');
    if (storedDrafts != null) {
      drafts = (jsonDecode(storedDrafts) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    }
    final storedApplication = await prefs.getString('organizerApplication');
    if (storedApplication != null) {
      organizerApplication = Map<String, dynamic>.from(
        jsonDecode(storedApplication) as Map,
      );
    }
    try {
      await reminders.initialize();
    } catch (_) {
      startupMessage =
          'Los recordatorios del dispositivo no están disponibles.';
    }
    if (live) {
      try {
        await Firebase.initializeApp(
          options: const FirebaseOptions(
            apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
            appId: String.fromEnvironment('FIREBASE_APP_ID'),
            messagingSenderId: String.fromEnvironment('FIREBASE_SENDER_ID'),
            projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
          ),
        );
        firebaseReady = true;
        final user = FirebaseAuth.instance.currentUser;
        name = user == null ? null : (user.displayName ?? 'Explorador');
        email = user?.email;
      } catch (_) {
        startupMessage =
            'No se pudo conectar con Firebase. Mostramos la agenda de ejemplo.';
      }
    }
    try {
      await refreshEditorial();
      await refreshEvents();
    } catch (_) {
      editorial.admin = false;
      editorial.organizer = false;
      startupMessage =
          'No se pudo actualizar el catálogo o tus permisos. Revisa la conexión e inténtalo nuevamente.';
    }
  }

  Future<void> refreshEvents() async {
    if (firebaseReady) {
      final snapshot = await FirebaseFirestore.instance
          .collection('events')
          .where('published', isEqualTo: true)
          .get();
      final published = snapshot.docs
          .map((d) => CulturalEvent.fromJson(d.id, d.data()))
          .toList();
      events = catalogWithPublishedEvents(
        _bundledEvents,
        published,
        includeBundled: includeBundledFlyers,
      );
      demoCatalog = published.isEmpty && includeBundledFlyers;
    } else {
      final published = await editorial.publishedLocal();
      events.removeWhere((e) => published.any((p) => p.id == e.id));
      events.addAll(published);
    }
    notifyListeners();
  }

  Future<void> toggleSaved(String id) async {
    if (!loggedIn) return;
    final event = events.where((e) => e.id == id).firstOrNull;
    if (!saved.contains(id) &&
        (event == null || event.hasFinishedAt(DateTime.now()))) {
      return;
    }
    if (saved.add(id)) {
      if (event != null) {
        await _schedulePreferredReminders(event);
      }
    } else {
      saved.remove(id);
      await reminders.cancel(id);
      reminderIds.remove(id);
      await prefs.setStringList('reminders', reminderIds.toList());
      await reminders.cancel(id, dayBefore: true);
      dayBeforeReminderIds.remove(id);
      await prefs.setStringList(
        'dayBeforeReminders',
        dayBeforeReminderIds.toList(),
      );
    }
    await prefs.setStringList('saved', saved.toList());
    notifyListeners();
  }

  Future<void> toggleLiked(String id) async {
    if (!loggedIn) return;
    if (!liked.add(id)) liked.remove(id);
    await prefs.setStringList('liked', liked.toList());
    notifyListeners();
  }

  Future<void> toggleInterest(String category) async {
    if (!loggedIn) return;
    if (!interests.add(category)) interests.remove(category);
    await prefs.setStringList('interests', interests.toList());
    notifyListeners();
  }

  Future<bool> setReminderPreference({
    required bool dayBefore,
    required bool enabled,
  }) async {
    if (!loggedIn) return false;
    if (enabled && !await reminders.requestPermission()) return false;
    final ids = dayBefore ? dayBeforeReminderIds : reminderIds;
    if (dayBefore) {
      dayRemindersEnabled = enabled;
    } else {
      hourRemindersEnabled = enabled;
    }
    await prefs.setBool(
      dayBefore ? 'dayRemindersEnabled' : 'hourRemindersEnabled',
      enabled,
    );
    if (enabled) {
      for (final event in events.where((e) => saved.contains(e.id))) {
        await _scheduleIfPossible(event, dayBefore: dayBefore);
      }
    } else {
      for (final id in ids.toList()) {
        await reminders.cancel(id, dayBefore: dayBefore);
      }
      ids.clear();
    }
    await prefs.setStringList(
      dayBefore ? 'dayBeforeReminders' : 'reminders',
      ids.toList(),
    );
    notifyListeners();
    return true;
  }

  Future<void> _schedulePreferredReminders(CulturalEvent event) async {
    if (dayRemindersEnabled) {
      await _scheduleIfPossible(event, dayBefore: true);
    }
    if (hourRemindersEnabled) {
      await _scheduleIfPossible(event, dayBefore: false);
    }
    await prefs.setStringList('reminders', reminderIds.toList());
    await prefs.setStringList(
      'dayBeforeReminders',
      dayBeforeReminderIds.toList(),
    );
  }

  Future<void> _scheduleIfPossible(
    CulturalEvent event, {
    required bool dayBefore,
  }) async {
    if (event.hasFinishedAt(DateTime.now())) return;
    final ids = dayBefore ? dayBeforeReminderIds : reminderIds;
    if (ids.contains(event.id)) return;
    try {
      if (await reminders.schedule(event, dayBefore: dayBefore)) {
        ids.add(event.id);
      }
    } catch (_) {
      // A saved event remains in the agenda if Android cannot schedule its alert.
    }
  }

  Future<void> finishInterests() async {
    if (!loggedIn) return;
    await prefs.setBool('interestsChosen', true);
    interestsChosen = true;
    notifyListeners();
  }

  Future<void> demoLogin(String displayName) async {
    name = displayName.trim().isEmpty ? 'Explorador' : displayName.trim();
    await prefs.setString('demoName', name!);
    await refreshEditorial();
    notifyListeners();
  }

  Future<void> authenticate(
    String emailInput,
    String password, {
    required bool register,
    required String displayName,
  }) async {
    if (!firebaseReady) {
      if (live) {
        throw StateError(
          'Firebase no está disponible. Revisa la conexión y configuración.',
        );
      }
      await authenticateDemo(
        emailInput,
        password,
        register: register,
        displayName: displayName,
      );
      return;
    }
    final credential = register
        ? await FirebaseAuth.instance.createUserWithEmailAndPassword(
            email: emailInput.trim(),
            password: password,
          )
        : await FirebaseAuth.instance.signInWithEmailAndPassword(
            email: emailInput.trim(),
            password: password,
          );
    if (register) await credential.user!.updateDisplayName(displayName.trim());
    name = credential.user!.displayName ?? displayName;
    email = credential.user!.email;
    await _loadProfileData();
    await refreshEditorial();
    notifyListeners();
  }

  // Demo credentials stay on this device; Firebase remains the production path.
  Future<void> authenticateDemo(
    String emailInput,
    String password, {
    required bool register,
    required String displayName,
  }) async {
    final normalized = emailInput.trim().toLowerCase();
    final encoded = await prefs.getString('demoAccounts');
    final accounts = encoded == null
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(jsonDecode(encoded) as Map);
    if (register) {
      if (accounts.containsKey(normalized)) {
        throw StateError('Este correo ya está registrado en este dispositivo.');
      }
      final salt = base64UrlEncode(
        List<int>.generate(24, (_) => Random.secure().nextInt(256)),
      );
      accounts[normalized] = {
        'name': displayName.trim(),
        'salt': salt,
        'hash': sha256.convert(utf8.encode('$salt:$password')).toString(),
      };
      await prefs.setString('demoAccounts', jsonEncode(accounts));
    } else {
      final account = accounts[normalized] as Map<String, dynamic>?;
      if (account == null ||
          account['hash'] !=
              sha256
                  .convert(utf8.encode('${account['salt']}:$password'))
                  .toString()) {
        throw StateError(
          'Correo o contraseña incorrectos. Si aún no tienes una cuenta, regístrate aquí.',
        );
      }
    }
    final account = accounts[normalized] as Map<String, dynamic>;
    // Keep each demo account's plans and preferences separate on the device.
    await _savePersonalData();
    email = normalized;
    await _loadPersonalData();
    name = account['name'] as String;
    for (final event in events.where((e) => saved.contains(e.id))) {
      await _schedulePreferredReminders(event);
    }
    await prefs.setString('demoName', name!);
    await prefs.setString('demoEmail', email!);
    await refreshEditorial();
    notifyListeners();
  }

  String get _personalKey => 'demoPersonal:${email ?? 'legacy'}';

  Future<void> setProfileAvatar(String? id) async {
    if (!loggedIn) return;
    profileAvatarId = id;
    profilePhotoPath = null;
    await _saveProfileData();
    notifyListeners();
  }

  Future<void> setProfilePhoto(String path) async {
    if (!loggedIn) return;
    profilePhotoPath = path;
    profileAvatarId = null;
    await _saveProfileData();
    notifyListeners();
  }

  Future<void> _saveProfileData() async {
    if (profileAvatarId == null) {
      await prefs.remove('profileAvatarId');
    } else {
      await prefs.setString('profileAvatarId', profileAvatarId!);
    }
    if (profilePhotoPath == null) {
      await prefs.remove('profilePhotoPath');
    } else {
      await prefs.setString('profilePhotoPath', profilePhotoPath!);
    }
    await _savePersonalData();
  }

  Future<void> _loadProfileData() async {
    final encoded = await prefs.getString(_personalKey);
    final data = encoded == null
        ? <String, dynamic>{}
        : jsonDecode(encoded) as Map<String, dynamic>;
    profileAvatarId = data['profileAvatarId'] as String?;
    profilePhotoPath = data['profilePhotoPath'] as String?;
    if (profileAvatarId == null) {
      await prefs.remove('profileAvatarId');
    } else {
      await prefs.setString('profileAvatarId', profileAvatarId!);
    }
    if (profilePhotoPath == null) {
      await prefs.remove('profilePhotoPath');
    } else {
      await prefs.setString('profilePhotoPath', profilePhotoPath!);
    }
  }

  Future<void> _savePersonalData() async {
    await prefs.setString(
      _personalKey,
      jsonEncode({
        'saved': saved.toList(),
        'liked': liked.toList(),
        'interests': interests.toList(),
        'drafts': drafts,
        'organizerApplication': organizerApplication,
        'interestsChosen': interestsChosen,
        'profileAvatarId': profileAvatarId,
        'profilePhotoPath': profilePhotoPath,
        'hourRemindersEnabled': hourRemindersEnabled,
        'dayRemindersEnabled': dayRemindersEnabled,
      }),
    );
  }

  Future<void> _loadPersonalData() async {
    final encoded = await prefs.getString(_personalKey);
    final data = encoded == null
        ? <String, dynamic>{}
        : jsonDecode(encoded) as Map<String, dynamic>;
    saved = Set<String>.from(data['saved'] as List? ?? []);
    liked = Set<String>.from(data['liked'] as List? ?? []);
    interests = Set<String>.from(
      data['interests'] as List? ?? ['Danza', 'Arte'],
    );
    drafts = (data['drafts'] as List? ?? [])
        .map((d) => Map<String, dynamic>.from(d as Map))
        .toList();
    organizerApplication = data['organizerApplication'] == null
        ? null
        : Map<String, dynamic>.from(data['organizerApplication'] as Map);
    interestsChosen = data['interestsChosen'] as bool? ?? false;
    profileAvatarId = data['profileAvatarId'] as String?;
    profilePhotoPath = data['profilePhotoPath'] as String?;
    hourRemindersEnabled = data['hourRemindersEnabled'] as bool? ?? false;
    dayRemindersEnabled = data['dayRemindersEnabled'] as bool? ?? false;
    // Pending device notifications belong to the session that scheduled them.
    reminderIds = {};
    dayBeforeReminderIds = {};
    await prefs.setStringList('saved', saved.toList());
    await prefs.setStringList('liked', liked.toList());
    await prefs.setStringList('interests', interests.toList());
    await prefs.setString('drafts', jsonEncode(drafts));
    if (organizerApplication == null) {
      await prefs.remove('organizerApplication');
    } else {
      await prefs.setString(
        'organizerApplication',
        jsonEncode(organizerApplication),
      );
    }
    await prefs.setBool('interestsChosen', interestsChosen);
    await prefs.setBool('hourRemindersEnabled', hourRemindersEnabled);
    await prefs.setBool('dayRemindersEnabled', dayRemindersEnabled);
    await prefs.setStringList('reminders', []);
    await prefs.setStringList('dayBeforeReminders', []);
    if (profileAvatarId == null) {
      await prefs.remove('profileAvatarId');
    } else {
      await prefs.setString('profileAvatarId', profileAvatarId!);
    }
    if (profilePhotoPath == null) {
      await prefs.remove('profilePhotoPath');
    } else {
      await prefs.setString('profilePhotoPath', profilePhotoPath!);
    }
  }

  Future<void> signOut() async {
    if (firebaseReady) await FirebaseAuth.instance.signOut();
    if (_googleInitialization != null) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        /* Firebase session is already closed. */
      }
    }
    await _savePersonalData();
    for (final id in reminderIds) {
      await reminders.cancel(id);
    }
    for (final id in dayBeforeReminderIds) {
      await reminders.cancel(id, dayBefore: true);
    }
    reminderIds = {};
    dayBeforeReminderIds = {};
    await prefs.setStringList('reminders', []);
    await prefs.setStringList('dayBeforeReminders', []);
    name = null;
    email = null;
    profileAvatarId = null;
    profilePhotoPath = null;
    hourRemindersEnabled = false;
    dayRemindersEnabled = false;
    organizerApplication = null;
    await prefs.remove('demoName');
    await prefs.remove('demoEmail');
    await prefs.remove('profileAvatarId');
    await prefs.remove('profilePhotoPath');
    await prefs.remove('hourRemindersEnabled');
    await prefs.remove('dayRemindersEnabled');
    await refreshEditorial();
    notifyListeners();
  }

  Future<void> setDistrict(String value) async {
    final selected = value.trim();
    if (selected.isEmpty) return;
    district = selected;
    await prefs.setString('currentDistrict', selected);
    notifyListeners();
  }

  Future<String?> locate() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError('Activa la ubicación de tu dispositivo.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw StateError(
        'No tenemos permiso de ubicación. Puedes seguir explorando todos los eventos.',
      );
    }
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 15),
      ),
    );
    latitude = p.latitude;
    longitude = p.longitude;
    notifyListeners();
    try {
      final places = await Geocoding()
          .placemarkFromCoordinates(p.latitude, p.longitude)
          .timeout(const Duration(seconds: 5));
      final detected = districtFromPlacemarks(places);
      if (detected != null) await setDistrict(detected);
      return detected;
    } catch (_) {
      // The map can still use the coordinates when address lookup is unavailable.
      return null;
    }
  }

  Future<void> saveDraft(Map<String, dynamic> draft) async {
    if (!loggedIn) return;
    await editorial.save(draft);
    await refreshEditorial();
  }

  Future<void> applyAsOrganizer(Map<String, dynamic> application) async {
    if (!loggedIn) throw StateError('Inicia sesión para continuar.');
    await editorial.apply(application);
    await refreshEditorial();
  }

  Future<void> submitDraft(String id) async {
    await editorial.submit(id);
    await refreshEditorial();
  }

  Future<void> reviewEditorial(
    String id, {
    required bool application,
    required bool approve,
    String note = '',
  }) async {
    await editorial.review(
      id,
      application: application,
      approve: approve,
      note: note,
    );
    await refreshEditorial();
    await refreshEvents();
  }
}
