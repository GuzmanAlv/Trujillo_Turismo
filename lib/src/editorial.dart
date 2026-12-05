import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'event.dart';
import 'storage.dart';

/// The local registry is for device demos. Firestore rules enforce live roles.
class EditorialRepository {
  EditorialRepository(this.store);
  final LocalStore store;
  FirebaseFirestore? database;
  String? userId;
  bool admin = false, organizer = false;
  List<Map<String, dynamic>> applications = [], submissions = [];

  Future<Map<String, dynamic>> _local() async => Map<String, dynamic>.from(
    jsonDecode(await store.getString('editorial:v1') ?? '{}') as Map,
  );
  Future<void> refresh(String? id, {required bool isAdmin}) async {
    userId = id;
    admin = id != null && isAdmin;
    organizer = false;
    applications = [];
    submissions = [];
    if (id == null) return;
    if (database case final db?) {
      organizer =
          (await db.collection('roles').doc(id).get()).data()?['organizer'] ==
          true;
      final a = db.collection('organizerApplications');
      final s = db.collection('eventSubmissions');
      final aa = await (admin
          ? a.get()
          : a.where('ownerId', isEqualTo: id).get());
      final ss = await (admin
          ? s.get()
          : s.where('ownerId', isEqualTo: id).get());
      applications = aa.docs.map((d) => {...d.data(), 'id': d.id}).toList();
      submissions = ss.docs.map((d) => {...d.data(), 'id': d.id}).toList();
    } else {
      final data = await _local();
      organizer = (data['organizers'] as List? ?? []).contains(id);
      applications = _records(
        data['applications'],
      ).where((r) => admin || r['ownerId'] == id).toList();
      submissions = _records(
        data['submissions'],
      ).where((r) => admin || r['ownerId'] == id).toList();
    }
  }

  List<Map<String, dynamic>> _records(dynamic value) => (value as List? ?? [])
      .map((r) => Map<String, dynamic>.from(r as Map))
      .toList();
  void _requireUser() {
    if (userId == null) throw StateError('Inicia sesión para continuar.');
  }

  Future<void> _write(
    String collection,
    String id,
    Map<String, dynamic> record,
  ) async {
    if (database case final db?) {
      await db.collection(collection).doc(id).set(record);
    } else {
      final data = await _local();
      final key = collection == 'organizerApplications'
          ? 'applications'
          : 'submissions';
      final rows = _records(data[key]);
      rows.removeWhere((r) => r['id'] == id);
      rows.add({...record, 'id': id});
      data[key] = rows;
      await store.setString('editorial:v1', jsonEncode(data));
    }
    await refresh(userId, isAdmin: admin);
  }

  Future<void> apply(Map<String, dynamic> input) async {
    _requireUser();
    if (applications.any(
      (a) => a['ownerId'] == userId && a['status'] != 'rejected',
    )) {
      throw StateError('Ya tienes una solicitud pendiente o aprobada.');
    }
    final record = {
      for (final key in [
        'organization',
        'contact',
        'description',
        'phone',
        'email',
        'website',
      ])
        if (input[key] is String) key: input[key],
      'ownerId': userId,
      'status': 'pending',
      'submittedAt': DateTime.now().toUtc().toIso8601String(),
    };
    await _write('organizerApplications', userId!, record);
  }

  Future<void> save(Map<String, dynamic> input) async {
    _requireUser();
    if (!organizer && !admin) {
      throw StateError(
        'Tu solicitud de organizador debe estar aprobada para crear eventos.',
      );
    }
    final existing = input['id'] == null
        ? null
        : submissions.firstWhere(
            (r) => r['id'] == input['id'] && r['ownerId'] == userId,
          );
    if (existing != null &&
        !['draft', 'rejected'].contains(existing['status'])) {
      throw StateError('Solo puedes editar borradores o eventos rechazados.');
    }
    final id =
        existing?['id'] as String? ??
        '${DateTime.now().microsecondsSinceEpoch}';
    await _write('eventSubmissions', id, {
      ...?existing,
      ...input,
      'ownerId': userId,
      'status': 'draft',
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<void> submit(String id) async {
    _requireUser();
    if (!organizer && !admin) {
      throw StateError('Tu solicitud de organizador debe estar aprobada.');
    }
    final item = submissions.firstWhere(
      (s) => s['id'] == id && s['ownerId'] == userId,
    );
    if (!['draft', 'rejected'].contains(item['status'])) {
      throw StateError('El evento ya fue enviado.');
    }
    validateEvent(item);
    await _write('eventSubmissions', id, {
      ...item,
      'status': 'pending',
      'reviewNote': '',
    });
  }

  static void validateEvent(Map<String, dynamic> data) {
    final photo = data['imageBase64'];
    if (photo is! String || photo.isEmpty || photo.length > 280000) {
      throw StateError('Añade una foto del evento (máximo 200 KB).');
    }
    try {
      base64Decode(photo);
    } on FormatException {
      throw StateError('La foto del evento no es válida.');
    }
    for (final key in ['title', 'organizer', 'venue', 'description']) {
      if ((data[key] as String? ?? '').trim().isEmpty) {
        throw StateError('Completa los datos del evento.');
      }
    }
    if (!categories.contains(data['category']) ||
        !(DateTime.tryParse(
              data['start'] as String? ?? '',
            )?.isAfter(DateTime.now()) ??
            false)) {
      throw StateError('Elige una categoría y fecha futura válidas.');
    }
    for (final entry in {'latitude': 90, 'longitude': 180}.entries) {
      final value = data[entry.key];
      if (value is! num || !value.isFinite || value.abs() > entry.value) {
        throw StateError('Coordenadas inválidas.');
      }
    }
    final price = data['price'];
    if (price is! num || !price.isFinite || price < 0) {
      throw StateError('Precio inválido.');
    }
  }

  Future<void> review(
    String id, {
    required bool application,
    required bool approve,
    String note = '',
  }) async {
    if (!admin) throw StateError('Solo el administrador puede revisar.');
    if (!approve && note.trim().isEmpty) {
      throw StateError('Indica el motivo del rechazo.');
    }
    final list = application ? applications : submissions;
    final item = list.firstWhere((r) => r['id'] == id);
    if (item['status'] != 'pending') {
      throw StateError('Este registro ya fue revisado.');
    }
    if (!application && approve) validateEvent(item);
    final record = {
      ...item,
      'status': approve ? (application ? 'approved' : 'published') : 'rejected',
      'reviewNote': note.trim(),
      'reviewedBy': userId,
      'reviewedAt': DateTime.now().toUtc().toIso8601String(),
    };
    if (database case final db?) {
      final ref = db
          .collection(
            application ? 'organizerApplications' : 'eventSubmissions',
          )
          .doc(id);
      await db.runTransaction((tx) async {
        final current = (await tx.get(ref)).data();
        if (current?['status'] != 'pending') {
          throw StateError('Este registro ya fue revisado.');
        }
        tx.set(ref, record);
        if (approve && application) {
          tx.set(db.collection('roles').doc(item['ownerId'] as String), {
            'organizer': true,
          });
        }
        if (approve && !application) {
          tx.set(db.collection('events').doc(id), {
            ...record,
            'published': true,
          });
        }
      });
    } else {
      final data = await _local();
      final key = application ? 'applications' : 'submissions';
      final rows = _records(data[key]);
      rows.removeWhere((r) => r['id'] == id);
      rows.add(record);
      data[key] = rows;
      if (approve && application) {
        data['organizers'] = {
          ...(data['organizers'] as List? ?? []),
          item['ownerId'],
        }.toList();
      }
      await store.setString('editorial:v1', jsonEncode(data));
    }
    await refresh(userId, isAdmin: admin);
  }

  Future<List<CulturalEvent>> publishedLocal() async =>
      _records((await _local())['submissions'])
          .where((r) => r['status'] == 'published')
          .map((r) => CulturalEvent.fromJson(r['id'] as String, r))
          .toList();
}
