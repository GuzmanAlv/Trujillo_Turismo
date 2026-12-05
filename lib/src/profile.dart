import 'dart:io';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'event_location_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'design.dart';
import 'event.dart';
import 'state.dart';
import 'access.dart';
import 'editorial_views.dart';

class _AvatarOption {
  final String id, label;
  const _AvatarOption(this.id, this.label);

  String get asset => 'assets/images/avatars/$id.webp';
}

const _avatarOptions = [
  _AvatarOption('chica-rizos', 'Rizos'),
  _AvatarOption('chico-sonrisa', 'Sonrisa'),
  _AvatarOption('chica-lentes', 'Lentes'),
  _AvatarOption('chico-barba', 'Barba'),
  _AvatarOption('chica-mono', 'Moño'),
  _AvatarOption('chico-ondas', 'Ondas'),
];

Widget profileImage(AppState state, {double radius = 30}) {
  final option = _avatarOptions
      .where((a) => a.id == state.profileAvatarId)
      .firstOrNull;
  final path = state.profilePhotoPath;
  final photo = path != null && File(path).existsSync()
      ? FileImage(File(path))
      : null;
  final ImageProvider? image =
      photo ?? (option == null ? null : AssetImage(option.asset));
  final initial = (state.name?.trim().isNotEmpty ?? false)
      ? state.name!.trim().characters.first.toUpperCase()
      : 'T';
  return CircleAvatar(
    radius: radius,
    backgroundColor: gold,
    backgroundImage: image,
    child: image == null
        ? Text(
            initial,
            style: TextStyle(
              color: ink,
              fontSize: radius,
              fontWeight: FontWeight.bold,
            ),
          )
        : null,
  );
}

Future<void> _chooseProfileImage(BuildContext context, AppState state) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tu imagen de perfil',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            const Text(
              'Elige una foto o un avatar inspirado en Trujillo.',
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _pickProfilePhoto(context, state);
                },
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Elegir foto de galería'),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Avatares',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 3,
              childAspectRatio: 1.05,
              children: [
                for (final avatar in _avatarOptions)
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      final oldPath = state.profilePhotoPath;
                      await state.setProfileAvatar(avatar.id);
                      await _removeOldPhoto(oldPath);
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundImage: AssetImage(avatar.asset),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          avatar.label,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            Center(
              child: TextButton(
                onPressed: () async {
                  Navigator.pop(sheetContext);
                  final oldPath = state.profilePhotoPath;
                  await state.setProfileAvatar(null);
                  await _removeOldPhoto(oldPath);
                },
                child: const Text('Usar mi inicial'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> _pickProfilePhoto(BuildContext context, AppState state) async {
  try {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 640,
      maxHeight: 640,
      imageQuality: 80,
      requestFullMetadata: false,
    );
    if (picked == null) return;
    final directory = await getApplicationSupportDirectory();
    final account = sha256
        .convert((state.email ?? 'local').codeUnits)
        .toString()
        .substring(0, 12);
    final extension = picked.path.split('.').last.toLowerCase();
    final safeExtension = {'jpg', 'jpeg', 'png', 'webp'}.contains(extension)
        ? extension
        : 'jpg';
    final destination = File(
      '${directory.path}${Platform.pathSeparator}profile_${account}_${DateTime.now().microsecondsSinceEpoch}.$safeExtension',
    );
    await destination.writeAsBytes(await picked.readAsBytes());
    final oldPath = state.profilePhotoPath;
    await state.setProfilePhoto(destination.path);
    await _removeOldPhoto(oldPath);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo guardar la foto. Inténtalo de nuevo.'),
        ),
      );
    }
  }
}

Future<void> _removeOldPhoto(String? path) async {
  if (path == null) {
    return;
  }
  final directory = await getApplicationSupportDirectory();
  if (!path.startsWith('${directory.path}${Platform.pathSeparator}profile_')) {
    return;
  }
  final file = File(path);
  if (await file.exists()) {
    await file.delete();
  }
}

class ProfileView extends StatelessWidget {
  final AppState state;
  const ProfileView({super.key, required this.state});
  @override
  Widget build(BuildContext context) => !state.loggedIn
      ? AccessPrompt(state: state, action: 'personalizar tu perfil e intereses')
      : ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Eyebrow('Tu propia forma de vivir Trujillo'),
            const SizedBox(height: 10),
            Text(
              'Este es tu espacio',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: ink,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Tooltip(
                        message: 'Cambiar foto o avatar',
                        child: InkWell(
                          key: const Key('profile-avatar-button'),
                          onTap: () => _chooseProfileImage(context, state),
                          customBorder: const CircleBorder(),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              profileImage(state),
                              Positioned(
                                right: -3,
                                bottom: -3,
                                child: CircleAvatar(
                                  radius: 11,
                                  backgroundColor: cream,
                                  child: Icon(
                                    Icons.edit_rounded,
                                    size: 13,
                                    color: ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: TextButton(
                          onPressed: () => _chooseProfileImage(context, state),
                          style: TextButton.styleFrom(foregroundColor: cream),
                          child: const Text('Cambiar foto o avatar'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    state.loggedIn
                        ? 'Hola, ${state.name}'
                        : 'La cultura también es tuya.',
                    style: const TextStyle(
                      fontFamily: 'Georgia',
                      color: cream,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    state.loggedIn
                        ? '${state.saved.length} planes guardados · ${state.interests.length} intereses'
                        : 'Descubre, guarda y haz espacio para lo que te mueve.',
                    style: const TextStyle(
                      color: Color(0xFFCDD8CB),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (!state.loggedIn)
                    FilledButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => LoginView(state: state),
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: cream,
                        foregroundColor: ink,
                      ),
                      child: const Text('Entrar a mi espacio'),
                    )
                  else
                    TextButton(
                      onPressed: state.signOut,
                      style: TextButton.styleFrom(foregroundColor: cream),
                      child: const Text('Cerrar sesión'),
                    ),
                ],
              ),
            ),
            if (state.isAdministrator) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => AdminView(state: state),
                  ),
                ),
                icon: const Icon(Icons.admin_panel_settings),
                label: const Text('Administración'),
              ),
            ],
            const SizedBox(height: 28),
            Text(
              'Lo que te mueve',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Elige tus intereses. Tu feed se adapta a ti.',
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (int i = 0; i < categories.length; i++)
                  FilterChip(
                    label: Text(categories[i]),
                    avatar: Icon(categoryIcons[i], size: 18),
                    selected: state.interests.contains(categories[i]),
                    onSelected: (_) => state.toggleInterest(categories[i]),
                  ),
              ],
            ),
            const SizedBox(height: 28),
            const Divider(color: line),
            const SizedBox(height: 18),
            Text(
              'Recordatorios de Mi agenda',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            const Text(
              'Elige cuándo quieres recibir avisos de los eventos que guardes.',
              style: TextStyle(color: muted),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Un día antes',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Para organizar tu visita con tiempo.',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              value: state.dayRemindersEnabled,
              onChanged: (enabled) async {
                final ok = await state.setReminderPreference(
                  dayBefore: true,
                  enabled: enabled,
                );
                if (!ok && context.mounted) {
                  toast(
                    context,
                    'Activa las notificaciones de TrujilloFest en Android.',
                  );
                }
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Una hora antes',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Para recordar que tu evento está por empezar.',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              value: state.hourRemindersEnabled,
              onChanged: (enabled) async {
                final ok = await state.setReminderPreference(
                  dayBefore: false,
                  enabled: enabled,
                );
                if (!ok && context.mounted) {
                  toast(
                    context,
                    'Activa las notificaciones de TrujilloFest en Android.',
                  );
                }
              },
            ),
            const Divider(color: line),
            const SizedBox(height: 18),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.eco_outlined, color: terra),
              title: const Text('Uso responsable de recursos'),
              subtitle: const Text(
                'La ubicación solo se consulta cuando la solicitas. Las imágenes están incluidas en la app y Mi agenda guarda tus planes sin imprimirlos.',
                style: TextStyle(fontSize: 12, color: muted),
              ),
            ),
            const Divider(color: line),
            if (!state.isAdministrator) ...[
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2F7F7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Eyebrow('Para quienes crean cultura'),
                    const SizedBox(height: 10),
                    const Text(
                      'Tu evento merece\nencontrar a su gente.',
                      style: TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Solicita un espacio para compartir tus actividades culturales y turísticas.',
                      style: TextStyle(fontSize: 13, color: muted),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => state.organizerApplication == null
                              ? OrganizerApplicationView(state: state)
                              : OrganizerDashboardView(state: state),
                        ),
                      ),
                      icon: const Icon(Icons.campaign_outlined),
                      label: Text(
                        state.organizerApplication == null
                            ? 'Quiero ser organizador'
                            : 'Mi espacio de organizador',
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 26),
            const WovenBand(),
            if (AppState.mapsEnabled)
              Center(
                child: TextButton(
                  onPressed: () => showLicensePage(
                    context: context,
                    applicationName: 'TrujilloFest',
                    applicationIcon: const BrandLogo(size: 56),
                  ),
                  child: const Text('Licencias'),
                ),
              ),
            const SizedBox(height: 16),
            const Center(
              child: Text(
                'TRUJILLOFEST  /  TRUJILLO, PERÚ',
                style: TextStyle(color: muted, fontSize: 10, letterSpacing: 2),
              ),
            ),
          ],
        );
}

class LoginView extends StatefulWidget {
  final AppState state;
  final bool initialRegister;
  final VoidCallback? onExplore;
  const LoginView({
    super.key,
    required this.state,
    this.initialRegister = false,
    this.onExplore,
  });
  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController(),
      confirmation = TextEditingController();
  bool register = false, busy = false, obscure = true;
  String? error;
  static const accent = terra;
  static const background = cream;

  @override
  void initState() {
    super.initState();
    register = widget.initialRegister;
  }

  @override
  void dispose() {
    for (final c in [name, email, password, confirmation]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> submit({bool google = false}) async {
    if (!google && !form.currentState!.validate()) return;
    final navigator = Navigator.of(context);
    final entry = widget.onExplore != null;
    final state = widget.state;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (google) {
        if (!await state.authenticateGoogle()) return;
      } else {
        await state.authenticate(
          email.text,
          password.text,
          register: register,
          displayName: name.text,
        );
      }
      if (entry) {
        if (!state.interestsChosen && navigator.mounted) {
          await navigator.push<void>(
            MaterialPageRoute(builder: (_) => InterestsWelcome(state: state)),
          );
        }
      } else if (mounted) {
        navigator.pop(true);
      }
    } on StateError catch (e) {
      if (mounted) setState(() => error = e.message.toString());
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(
          () => error = google
              ? switch (e.code) {
                  'operation-not-allowed' =>
                    'El acceso con Google no está disponible por el momento.',
                  'account-exists-with-different-credential' =>
                    'Este correo ya usa otro método de acceso. Inicia sesión con ese método.',
                  'network-request-failed' => 'Revisa tu conexión a internet.',
                  _ => 'No pudimos entrar con Google. Inténtalo de nuevo.',
                }
              : switch (e.code) {
                  'email-already-in-use' => 'Ese correo ya tiene una cuenta.',
                  'weak-password' => 'Elige una contraseña más segura.',
                  'too-many-requests' =>
                    'Demasiados intentos. Prueba más tarde.',
                  'network-request-failed' => 'Revisa tu conexión a internet.',
                  'invalid-credential' ||
                  'user-not-found' ||
                  'wrong-password' => 'Correo o contraseña incorrectos.',
                  _ => 'No pudimos acceder. Inténtalo de nuevo.',
                },
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'No pudimos acceder. Inténtalo de nuevo.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  InputDecoration decoration(String label, IconData icon, {Widget? suffix}) =>
      InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20, color: muted),
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFFE0D4C8)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFFE0D4C8)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: accent, width: 1.5),
        ),
      );

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(
      colorScheme: Theme.of(context).colorScheme.copyWith(primary: accent),
    ),
    child: Scaffold(
      backgroundColor: background,
      appBar: widget.onExplore == null
          ? AppBar(backgroundColor: background)
          : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: AutofillGroup(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                children: [
                  Row(
                    children: [
                      const BrandLogo(),
                      const Spacer(),
                      const Text(
                        'TRUJILLO, PERÚ',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.2,
                          color: muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Semantics(
                      label: 'Ilustración de la Plaza de Armas de Trujillo',
                      image: true,
                      child: Image.asset(
                        'assets/images/trujillo-login.webp',
                        height: register ? 100 : 150,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    register ? 'Crear una cuenta' : 'Iniciar sesión',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    register
                        ? 'Haz espacio para lo que te mueve'
                        : 'Bienvenido de vuelta',
                    style: const TextStyle(color: muted, fontSize: 14),
                  ),
                  const SizedBox(height: 22),
                  Form(
                    key: form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (register) ...[
                          TextFormField(
                            key: const Key('auth-name'),
                            controller: name,
                            enabled: !busy,
                            textCapitalization: TextCapitalization.words,
                            autofillHints: const [AutofillHints.name],
                            textInputAction: TextInputAction.next,
                            decoration: decoration(
                              'Nombre completo',
                              Icons.person_outline,
                            ),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Escribe tu nombre'
                                : null,
                          ),
                          const SizedBox(height: 14),
                        ],
                        TextFormField(
                          key: const Key('auth-email'),
                          controller: email,
                          enabled: !busy,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          decoration: decoration(
                            'Correo electrónico',
                            Icons.mail_outline,
                          ),
                          validator: (v) =>
                              v != null &&
                                  RegExp(
                                    r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                  ).hasMatch(v.trim())
                              ? null
                              : 'Escribe un correo válido',
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const Key('auth-password'),
                          controller: password,
                          enabled: !busy,
                          obscureText: obscure,
                          enableSuggestions: false,
                          autocorrect: false,
                          autofillHints: [
                            register
                                ? AutofillHints.newPassword
                                : AutofillHints.password,
                          ],
                          textInputAction: register
                              ? TextInputAction.next
                              : TextInputAction.done,
                          onFieldSubmitted: (_) {
                            if (!register && !busy) submit();
                          },
                          decoration: decoration(
                            'Contraseña',
                            Icons.lock_outline,
                            suffix: IconButton(
                              tooltip: obscure
                                  ? 'Mostrar contraseña'
                                  : 'Ocultar contraseña',
                              onPressed: () =>
                                  setState(() => obscure = !obscure),
                              icon: Icon(
                                obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
                                color: muted,
                              ),
                            ),
                          ),
                          validator: (v) => (v?.length ?? 0) < 6
                              ? 'Usa al menos 6 caracteres'
                              : null,
                        ),
                        if (register) ...[
                          const SizedBox(height: 14),
                          TextFormField(
                            key: const Key('auth-confirmation'),
                            controller: confirmation,
                            enabled: !busy,
                            obscureText: obscure,
                            enableSuggestions: false,
                            autocorrect: false,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) {
                              if (!busy) submit();
                            },
                            decoration: decoration(
                              'Confirmar contraseña',
                              Icons.lock_outline,
                            ),
                            validator: (v) => v != password.text
                                ? 'Las contraseñas no coinciden'
                                : null,
                          ),
                        ],
                        if (error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: Text(
                              error!,
                              style: const TextStyle(color: accent),
                            ),
                          ),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: busy ? null : submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          child: Text(
                            busy
                                ? 'Un momento…'
                                : register
                                ? 'Registrarme'
                                : 'Ingresar',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.state.googleSignInAvailable) ...[
                    const SizedBox(height: 14),
                    OutlinedButton(
                      key: const Key('auth-google'),
                      onPressed: busy ? null : () => submit(google: true),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                      ),
                      child: const Text('Continuar con Google'),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        register
                            ? '¿Ya tienes una cuenta?'
                            : '¿No tienes cuenta?',
                        style: const TextStyle(color: muted, fontSize: 13),
                      ),
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => setState(() {
                                register = !register;
                                error = null;
                                password.clear();
                                confirmation.clear();
                                form.currentState?.reset();
                              }),
                        child: Text(
                          register ? 'Inicia sesión aquí' : 'Regístrate aquí',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  if (widget.onExplore != null)
                    TextButton(
                      onPressed: busy ? null : widget.onExplore,
                      child: const Text(
                        'Explorar como invitado →',
                        style: TextStyle(color: muted),
                      ),
                    ),
                  if (!widget.state.firebaseReady)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'Cuenta local · Usa datos de prueba. Tu cuenta se guarda solo en este dispositivo.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: muted, fontSize: 11),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class OrganizerApplicationView extends StatefulWidget {
  final AppState state;
  const OrganizerApplicationView({super.key, required this.state});
  @override
  State<OrganizerApplicationView> createState() =>
      _OrganizerApplicationViewState();
}

class _OrganizerApplicationViewState extends State<OrganizerApplicationView> {
  final form = GlobalKey<FormState>();
  final organization = TextEditingController();
  final contact = TextEditingController();
  final activity = TextEditingController();
  final evidence = TextEditingController();
  bool accepted = false;

  @override
  void dispose() {
    for (final c in [organization, contact, activity, evidence]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Quiero ser organizador')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Eyebrow('Solicitud de organizador'),
              const SizedBox(height: 10),
              Text(
                'Cuéntanos sobre tu actividad',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 10),
              const Text(
                'Completa estos datos para preparar tu perfil. El administrador revisará tu solicitud. En modo demo la revisión se realiza en este dispositivo.',
                style: TextStyle(color: muted),
              ),
              const SizedBox(height: 24),
              _field(
                organization,
                'Nombre del organizador o institución',
                Icons.groups_outlined,
              ),
              _field(
                contact,
                'Correo o teléfono de contacto',
                Icons.contact_mail_outlined,
              ),
              _field(
                activity,
                '¿Qué tipo de eventos organizas?',
                Icons.event_outlined,
                lines: 3,
              ),
              _field(
                evidence,
                'Enlace a una página o red oficial (opcional)',
                Icons.link_outlined,
                required: false,
              ),
              CheckboxListTile(
                value: accepted,
                onChanged: (v) => setState(() => accepted = v ?? false),
                title: const Text(
                  'Confirmo que puedo proporcionar datos reales y actualizados de mis eventos.',
                ),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () async {
                  if (!form.currentState!.validate()) return;
                  if (!accepted) {
                    toast(context, 'Confirma el compromiso de información.');
                    return;
                  }
                  try {
                    await widget.state.applyAsOrganizer({
                      'organization': organization.text.trim(),
                      'contact': contact.text.trim(),
                      'description': activity.text.trim(),
                      'website': evidence.text.trim(),
                    });
                  } catch (_) {
                    if (context.mounted) {
                      toast(
                        context,
                        'No se pudo enviar. Actualiza el estado e inténtalo de nuevo.',
                      );
                    }
                    return;
                  }
                  if (context.mounted) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            OrganizerDashboardView(state: widget.state),
                      ),
                    );
                  }
                },
                child: const Text('Guardar mi solicitud'),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    int lines = 1,
    bool required = true,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: controller,
      maxLines: lines,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      validator: (v) => required && (v == null || v.trim().isEmpty)
          ? 'Completa este campo'
          : null,
    ),
  );
}

class OrganizerDashboardView extends StatelessWidget {
  final AppState state;
  const OrganizerDashboardView({super.key, required this.state});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Mi espacio de organizador'),
      actions: [
        IconButton(
          tooltip: 'Actualizar estado',
          onPressed: () async {
            try {
              await state.refreshEditorial();
            } catch (_) {
              if (context.mounted) toast(context, 'No se pudo actualizar.');
            }
          },
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: ListenableBuilder(
      listenable: state,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Eyebrow('Organizador'),
          const SizedBox(height: 8),
          Text(
            state.organizerApplication?['organization'] as String? ??
                'Mi organización',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 12),
          Chip(
            label: Text(editorialStatus(state.organizerApplication?['status'])),
            avatar: Icon(Icons.hourglass_top_outlined, size: 18),
          ),
          if (state.organizerApplication?['status'] == 'rejected')
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => OrganizerApplicationView(state: state),
                ),
              ),
              child: Text(
                'Corregir solicitud: ${state.organizerApplication?['reviewNote'] ?? ''}',
              ),
            ),
          const SizedBox(height: 8),
          Text(
            state.isOrganizer || state.isAdministrator
                ? 'Ya puedes crear eventos y enviarlos a revisión.'
                : 'Cuando el administrador apruebe tu solicitud podrás crear eventos.',
            style: TextStyle(color: muted),
          ),
          const SizedBox(height: 22),
          if (state.isOrganizer || state.isAdministrator)
            FilledButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => OrganizerView(state: state),
                ),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Crear borrador de evento'),
            ),
          const SizedBox(height: 28),
          Text(
            'Mis publicaciones (${state.drafts.length})',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          const Text(
            'Envía tus borradores a revisión. El administrador decide su publicación.',
            style: TextStyle(color: muted),
          ),
          if (state.drafts.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: Text('Todavía no has preparado un evento.'),
            ),
          for (final d in state.drafts)
            Card(
              child: ListTile(
                leading: const Icon(Icons.edit_note, color: terra),
                title: Text(d['title'] as String? ?? 'Evento sin título'),
                onTap:
                    (state.isOrganizer || state.isAdministrator) &&
                        ['draft', 'rejected'].contains(d['status'])
                    ? () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => OrganizerView(state: state, draft: d),
                        ),
                      )
                    : null,
                trailing:
                    (state.isOrganizer || state.isAdministrator) &&
                        ['draft', 'rejected'].contains(d['status'])
                    ? IconButton(
                        tooltip: 'Enviar a revisión',
                        icon: const Icon(Icons.send_outlined),
                        onPressed: () async {
                          try {
                            await state.submitDraft(d['id'] as String);
                          } catch (e) {
                            if (context.mounted) {
                              toast(
                                context,
                                e is StateError
                                    ? e.message.toString()
                                    : 'No se pudo enviar.',
                              );
                            }
                          }
                        },
                      )
                    : null,
                subtitle: Text(
                  '${d['category'] ?? 'Evento'} · ${editorialStatus(d['status'])}\n${d['reviewNote'] ?? ''}',
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class OrganizerView extends StatefulWidget {
  final AppState state;
  final Map<String, dynamic>? draft;
  const OrganizerView({super.key, required this.state, this.draft});
  @override
  State<OrganizerView> createState() => _OrganizerViewState();
}

class _OrganizerViewState extends State<OrganizerView> {
  final form = GlobalKey<FormState>();
  final title = TextEditingController(),
      organizer = TextEditingController(),
      venue = TextEditingController(),
      url = TextEditingController(),
      description = TextEditingController(),
      price = TextEditingController(text: '0');
  @override
  void initState() {
    super.initState();
    final d = widget.draft;
    if (d == null) return;
    title.text = d['title'] as String? ?? '';
    organizer.text = d['organizer'] as String? ?? '';
    venue.text = d['venue'] as String? ?? '';
    url.text = d['sourceUrl'] as String? ?? '';
    imageBase64 = d['imageBase64'] as String?;
    description.text = d['description'] as String? ?? '';
    final lat = d['latitude'], lng = d['longitude'];
    if (lat is num &&
        lng is num &&
        lat.isFinite &&
        lng.isFinite &&
        lat.abs() <= 90 &&
        lng.abs() <= 180) {
      location = gm.LatLng(lat.toDouble(), lng.toDouble());
    }
    price.text = (d['price'] ?? 0).toString();
    category = d['category'] as String? ?? categories.first;
    date = DateTime.tryParse(d['start'] as String? ?? '')?.toLocal();
    if (date != null) time = TimeOfDay.fromDateTime(date!);
  }

  gm.LatLng? location;
  String category = categories.first;
  DateTime? date;
  TimeOfDay? time;
  bool busy = false;
  String? imageBase64;

  Future<void> pickEventPhoto() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1000,
        maxHeight: 1000,
        imageQuality: 65,
        requestFullMetadata: false,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 200 * 1024) {
        toast(
          context,
          'Elige una foto de hasta 200 KB. Puedes reducir su tamaño e intentarlo de nuevo.',
        );
        return;
      }
      final decoded = await decodeImageFromList(bytes);
      decoded.dispose();
      if (mounted) setState(() => imageBase64 = base64Encode(bytes));
    } catch (_) {
      if (mounted) {
        toast(context, 'No se pudo abrir la foto. Elige otra imagen.');
      }
    }
  }

  @override
  void dispose() {
    for (final c in [title, organizer, venue, url, description, price]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Un nuevo encuentro')),
    body: !(widget.state.isOrganizer || widget.state.isAdministrator)
        ? const Center(
            child: Text('Tu solicitud debe estar aprobada para crear eventos.'),
          )
        : Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: form,
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    const Eyebrow('Espacio de organizadores'),
                    const SizedBox(height: 12),
                    Text(
                      'Dale forma a tu evento',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Completa los datos y añade una foto. Después podrás enviar el evento a revisión.',
                      style: TextStyle(color: muted),
                    ),
                    const SizedBox(height: 24),
                    input(title, 'Nombre del evento'),
                    input(organizer, 'Organizador o institución'),
                    if (imageBase64 != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: EventArt(
                          kind: 0,
                          height: 200,
                          imageBase64: imageBase64,
                          imageLabel: 'Foto del evento',
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    OutlinedButton.icon(
                      key: const Key('event-photo-picker'),
                      onPressed: busy ? null : pickEventPhoto,
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: Text(
                        imageBase64 == null
                            ? 'Añadir foto del evento'
                            : 'Cambiar foto del evento',
                      ),
                    ),
                    const Text(
                      'Foto obligatoria · Hasta 200 KB',
                      style: TextStyle(color: muted),
                    ),
                    const SizedBox(height: 16),
                    input(venue, 'Lugar y dirección'),
                    FormField<gm.LatLng>(
                      initialValue: location,
                      validator: (value) => value == null
                          ? 'Selecciona la ubicación del evento en el mapa.'
                          : null,
                      builder: (field) => Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            OutlinedButton.icon(
                              key: const Key('event-location-picker'),
                              onPressed: busy
                                  ? null
                                  : () async {
                                      FocusScope.of(context).unfocus();
                                      final state = widget.state;
                                      final point =
                                          await Navigator.push<gm.LatLng>(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  EventLocationPicker(
                                                    initialLocation: location,
                                                    nearbyLocation:
                                                        state.latitude !=
                                                                null &&
                                                            state.longitude !=
                                                                null
                                                        ? gm.LatLng(
                                                            state.latitude!,
                                                            state.longitude!,
                                                          )
                                                        : null,
                                                  ),
                                            ),
                                          );
                                      if (point == null || !mounted) return;
                                      setState(() => location = point);
                                      field.didChange(point);
                                    },
                              icon: const Icon(Icons.add_location_alt_outlined),
                              label: Text(
                                location == null
                                    ? 'Elegir ubicación en Google Maps'
                                    : 'Cambiar ubicación en Google Maps',
                              ),
                            ),
                            Text(
                              location == null
                                  ? 'Marca el punto exacto donde será el evento.'
                                  : 'Ubicación seleccionada en el mapa.',
                              style: const TextStyle(color: muted),
                            ),
                            if (field.hasError)
                              Text(
                                field.errorText!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    input(price, 'Precio en soles (0 para ingreso libre)'),
                    DropdownButtonFormField<String>(
                      initialValue: category,
                      decoration: const InputDecoration(labelText: 'Categoría'),
                      items: categories
                          .map(
                            (c) => DropdownMenuItem(value: c, child: Text(c)),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => category = v!),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final d = await showDatePicker(
                          context: context,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 730),
                          ),
                        );
                        if (d != null && mounted) setState(() => date = d);
                      },
                      icon: const Icon(Icons.calendar_today),
                      label: Text(
                        date == null
                            ? 'Elegir fecha'
                            : '${shortDate(date!)} ${date!.year}',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final t = await showTimePicker(
                          context: context,
                          initialTime: const TimeOfDay(hour: 18, minute: 0),
                        );
                        if (t != null && mounted) setState(() => time = t);
                      },
                      icon: const Icon(Icons.schedule),
                      label: Text(
                        time == null ? 'Elegir hora' : time!.format(context),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: url,
                      decoration: const InputDecoration(
                        labelText: 'Enlace original (opcional)',
                        hintText: 'https://…',
                      ),
                      keyboardType: TextInputType.url,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return null;
                        final u = Uri.tryParse(v.trim());
                        return u != null &&
                                u.scheme == 'https' &&
                                u.host.isNotEmpty
                            ? null
                            : 'Usa un enlace https válido';
                      },
                    ),
                    const SizedBox(height: 16),
                    input(description, 'Descripción del evento', lines: 4),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: busy
                          ? null
                          : () async {
                              if (!form.currentState!.validate()) return;
                              if (imageBase64 == null || imageBase64!.isEmpty) {
                                toast(context, 'Añade una foto del evento.');
                                return;
                              }
                              if (date == null || time == null) {
                                toast(
                                  context,
                                  'Elige fecha y hora para el evento.',
                                );
                                return;
                              }
                              final start = DateTime(
                                date!.year,
                                date!.month,
                                date!.day,
                                time!.hour,
                                time!.minute,
                              );
                              if (!start.isAfter(DateTime.now())) {
                                toast(
                                  context,
                                  'La fecha del evento debe ser futura.',
                                );
                                return;
                              }
                              setState(() => busy = true);
                              try {
                                await widget.state.saveDraft({
                                  if (widget.draft != null)
                                    'id': widget.draft!['id'],
                                  'latitude': location!.latitude,
                                  'longitude': location!.longitude,
                                  'price': double.tryParse(price.text.trim()),
                                  'source': 'Publicación del organizador',
                                  'title': title.text.trim(),
                                  'imageBase64': imageBase64,
                                  'organizer': organizer.text.trim(),
                                  'venue': venue.text.trim(),
                                  'sourceUrl': url.text.trim(),
                                  'description': description.text.trim(),
                                  'category': category,
                                  'start': start.toUtc().toIso8601String(),
                                });
                                if (context.mounted) {
                                  Navigator.pop(context);
                                  toast(context, 'Borrador guardado.');
                                }
                              } catch (_) {
                                if (context.mounted) {
                                  toast(
                                    context,
                                    'No se pudo guardar el borrador.',
                                  );
                                }
                              } finally {
                                if (mounted) setState(() => busy = false);
                              }
                            },
                      child: Text(busy ? 'Guardando…' : 'Guardar borrador'),
                    ),
                  ],
                ),
              ),
            ),
          ),
  );
  Widget input(TextEditingController c, String label, {int lines = 1}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextFormField(
          controller: c,
          maxLines: lines,
          decoration: InputDecoration(labelText: label),
          validator: (v) =>
              v == null || v.trim().isEmpty ? 'Completa este campo' : null,
        ),
      );
}
