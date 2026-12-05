import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'design.dart';
import 'event.dart';
import 'state.dart';
import 'map_view.dart';
import 'profile.dart';
import 'access.dart';
import 'routes.dart';
import 'package:flutter/foundation.dart';

void toast(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
Future<void> openExternal(BuildContext context, Uri uri) async {
  try {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        context.mounted) {
      toast(context, 'No se pudo abrir el enlace.');
    }
  } catch (_) {
    if (context.mounted) toast(context, 'No se pudo abrir el enlace.');
  }
}

class TramaApp extends StatelessWidget {
  final AppState state;
  const TramaApp({super.key, required this.state});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Trama · Cultura que conecta',
    debugShowCheckedModeBanner: false,
    theme: tramaTheme(),
    home: AccessGate(
      state: state,
      builder: () => HomeShell(state: state),
    ),
  );
}

class HomeShell extends StatefulWidget {
  final AppState state;
  const HomeShell({super.key, required this.state});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.state,
    builder: (context, _) {
      final state = widget.state;
      return Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: SafeArea(
              child: Column(
                children: [
                  if (state.startupMessage != null)
                    MaterialBanner(
                      content: Text(state.startupMessage!),
                      actions: [
                        TextButton(
                          onPressed: () =>
                              setState(() => state.startupMessage = null),
                          child: const Text('Entendido'),
                        ),
                      ],
                    ),
                  Expanded(
                    child: IndexedStack(
                      index: tab,
                      children: [
                        DiscoverView(
                          state: state,
                          onProfile: () => setState(() => tab = 3),
                        ),
                        MapView(state: state, active: tab == 1),
                        AgendaView(state: state),
                        ProfileView(state: state),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: line)),
          ),
          child: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.explore_outlined),
                selectedIcon: Icon(Icons.explore),
                label: 'Descubrir',
              ),
              NavigationDestination(
                icon: Icon(Icons.map_outlined),
                selectedIcon: Icon(Icons.map),
                label: 'Cerca de mí',
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month),
                label: 'Mi agenda',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Mi perfil',
              ),
            ],
          ),
        ),
      );
    },
  );
}

class DiscoverView extends StatefulWidget {
  final AppState state;
  final VoidCallback onProfile;
  const DiscoverView({super.key, required this.state, required this.onProfile});
  @override
  State<DiscoverView> createState() => _DiscoverViewState();
}

class _DiscoverViewState extends State<DiscoverView> {
  String query = '';
  String? category;
  double? maxPrice;
  bool free = false, upcoming = false;
  DateTime? date;
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final events = filterEvents(
      s.events,
      upcomingOnly: upcoming,
      discoveryOrder: true,
      query: query,
      category: category,
      freeOnly: free,
      maxPrice: maxPrice,
      day: date,
      interests: s.loggedIn ? s.interests : <String>{},
      liked: s.loggedIn ? s.liked : <String>{},
    );
    return RefreshIndicator(
      onRefresh: () async {
        try {
          await s.refreshEvents();
        } catch (_) {
          if (context.mounted) {
            toast(
              context,
              'No pudimos actualizar la agenda. Inténtalo de nuevo.',
            );
          }
        }
      },
      child: CustomScrollView(
        key: const PageStorageKey('feed'),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 22, 8, 0),
            sliver: SliverList.list(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: terra,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.hub_outlined,
                          color: cream,
                          size: 23,
                        ),
                      ),
                      const SizedBox(width: 9),
                      const Text(
                        'trama',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Arial',
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -1,
                          color: ink,
                        ),
                      ),
                      const Spacer(),
                      Tooltip(
                        message: 'Distrito: ${s.district}. Toca para cambiar',
                        child: InkWell(
                          onTap: showDistrictPicker,
                          borderRadius: BorderRadius.circular(24),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              border: Border.all(color: line),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  color: terra,
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 78,
                                  ),
                                  child: Text(
                                    s.district,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        key: const Key('discover-profile-button'),
                        onPressed: widget.onProfile,
                        tooltip: 'Tu perfil e intereses',
                        icon: s.loggedIn
                            ? profileImage(s, radius: 18)
                            : const Icon(Icons.person_outline_rounded),
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0xFFE2F7F7),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 23),
                      const Eyebrow('Descubre cerca de ti'),
                      const SizedBox(height: 8),
                      Text(
                        '¿Qué hacemos\nhoy?',
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                      const SizedBox(height: 17),
                      TextField(
                        controller: search,
                        onChanged: (v) => setState(() => query = v),
                        decoration: InputDecoration(
                          hintText: 'Buscar actividades en Trujillo',
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: muted,
                          ),
                          suffixIcon: IconButton(
                            tooltip: 'Filtros',
                            onPressed: showFilters,
                            icon: Badge(
                              isLabelVisible:
                                  free ||
                                  date != null ||
                                  category != null ||
                                  maxPrice != null,
                              child: const Icon(
                                Icons.tune_rounded,
                                color: terra,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (free ||
                      date != null ||
                      category != null ||
                      maxPrice != null ||
                      upcoming)
                    Wrap(
                      spacing: 8,
                      children: [
                        if (upcoming)
                          InputChip(
                            label: const Text('Hoy y próximos'),
                            onDeleted: () => setState(() => upcoming = false),
                          ),
                        if (free)
                          InputChip(
                            label: const Text('Ingreso libre'),
                            onDeleted: () => setState(() => free = false),
                          ),
                        if (date != null)
                          InputChip(
                            label: Text(shortDate(date!)),
                            onDeleted: () => setState(() => date = null),
                          ),
                        if (category != null)
                          InputChip(
                            label: Text(category!),
                            onDeleted: () => setState(() => category = null),
                          ),
                        if (maxPrice != null)
                          InputChip(
                            label: Text(
                              'Hasta S/ ${maxPrice!.toStringAsFixed(0)}',
                            ),
                            onDeleted: () => setState(() => maxPrice = null),
                          ),
                      ],
                    ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 15,
                    ),
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: terra,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Tu próxima salida\nempieza aquí',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                            ),
                          ),
                        ),
                        Icon(Icons.wb_sunny_rounded, color: gold, size: 42),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          category == null
                              ? 'Todos los eventos'
                              : 'Descubre $category',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      Text(
                        '${events.length} planes',
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    category == null
                        ? 'Primero los de hoy; después los próximos y los finalizados.'
                        : 'Conecta con nuevas experiencias.',
                    style: const TextStyle(color: muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          if (events.isEmpty)
            const SliverToBoxAdapter(
              child: EmptyState(
                title: 'Hay más por descubrir',
                body: 'Prueba otra categoría, fecha o búsqueda.',
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            sliver: SliverList.builder(
              itemCount: events.length,
              itemBuilder: (context, i) =>
                  EventCard(event: events[i], state: s, featured: i == 0),
            ),
          ),
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(24, 8, 24, 32),
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  WovenBand(),
                  SizedBox(height: 16),
                  Text(
                    'Hecho para encontrarnos. Hecho en Trujillo.',
                    style: TextStyle(fontSize: 11, color: muted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void showDistrictPicker() {
    var manual = widget.state.district;
    var busy = false;
    String? message;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, update) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              0,
              24,
              MediaQuery.viewInsetsOf(sheetContext).bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Tu distrito',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Usamos tu ubicación solo cuando la solicitas. El mismo permiso sirve para el mapa.',
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: busy
                        ? null
                        : () async {
                            update(() {
                              busy = true;
                              message = null;
                            });
                            try {
                              final detected = await widget.state.locate();
                              if (!sheetContext.mounted) return;
                              if (detected != null) {
                                Navigator.pop(sheetContext);
                              } else {
                                update(
                                  () => message =
                                      'Ubicación obtenida, pero no pudimos identificar el distrito. Puedes escribirlo abajo.',
                                );
                              }
                            } catch (error) {
                              if (sheetContext.mounted) {
                                update(
                                  () => message = error is StateError
                                      ? error.message.toString()
                                      : 'No pudimos obtener tu ubicación.',
                                );
                              }
                            } finally {
                              if (sheetContext.mounted) {
                                update(() => busy = false);
                              }
                            }
                          },
                    icon: busy
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location),
                    label: Text(
                      busy ? 'Buscando distrito…' : 'Usar mi ubicación',
                    ),
                  ),
                  if (message != null) ...[
                    const SizedBox(height: 10),
                    Text(message!, style: const TextStyle(color: muted)),
                  ],
                  const SizedBox(height: 20),
                  TextFormField(
                    initialValue: manual,
                    maxLength: 40,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'O escribe tu distrito',
                      hintText: 'Ej. Huanchaco',
                    ),
                    onChanged: (value) => update(() => manual = value),
                    onFieldSubmitted: (value) async {
                      if (value.trim().isEmpty) return;
                      await widget.state.setDistrict(value);
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                    },
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: manual.trim().isEmpty
                        ? null
                        : () async {
                            await widget.state.setDistrict(manual);
                            if (sheetContext.mounted) {
                              Navigator.pop(sheetContext);
                            }
                          },
                    child: const Text('Guardar distrito'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void showFilters() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.82,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Tu plan, a tu manera',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Solo ingreso libre'),
                    value: free,
                    onChanged: (v) {
                      setState(() => free = v);
                      update(() {});
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Solo eventos vigentes y próximos'),
                    value: upcoming,
                    onChanged: (v) {
                      setState(() => upcoming = v);
                      update(() {});
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_today_outlined),
                    title: Text(
                      date == null ? 'Cualquier fecha' : shortDate(date!),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      final selected = await showDatePicker(
                        context: context,
                        initialDate: date ?? DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2040),
                      );
                      if (selected != null) {
                        setState(() => date = selected);
                        update(() {});
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text('Presupuesto máximo'),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final price in <double?>[null, 30, 60])
                        ChoiceChip(
                          label: Text(
                            price == null
                                ? 'Todos'
                                : 'Hasta S/ ${price.toInt()}',
                          ),
                          selected: maxPrice == price,
                          onSelected: (_) {
                            setState(() => maxPrice = price);
                            update(() {});
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text('Categoría'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final value in <String?>[null, ...categories])
                        ChoiceChip(
                          label: Text(value ?? 'Todas'),
                          selected: category == value,
                          onSelected: (_) {
                            setState(() => category = value);
                            update(() {});
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Ver eventos'),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        date = null;
                        free = false;
                        maxPrice = null;
                        category = null;
                        upcoming = false;
                        query = '';
                        search.clear();
                      });
                      Navigator.pop(ctx);
                    },
                    child: const Text('Restablecer filtros'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class EventCard extends StatelessWidget {
  final CulturalEvent event;
  final AppState state;
  final bool featured;
  const EventCard({
    super.key,
    required this.event,
    required this.state,
    this.featured = false,
  });
  @override
  Widget build(BuildContext context) {
    final e = event;
    final finished = e.hasFinishedAt(DateTime.now());
    return Container(
      margin: const EdgeInsets.only(bottom: 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            onTap: () => showEvent(context, e, state),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(21),
              ),
              child: Stack(
                children: [
                  EventArt(
                    kind: e.art,
                    height: 240,
                    imageAsset: e.imageAsset,
                    imageBase64: e.imageBase64,
                    imageLabel: e.title.replaceAll('\n', ' '),
                  ),
                  if (finished)
                    const Positioned.fill(
                      child: ColoredBox(color: Color(0x990D1F38)),
                    ),
                  Positioned(
                    top: 16,
                    left: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: cream,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        e.category.toUpperCase(),
                        style: const TextStyle(
                          color: ink,
                          fontSize: 10,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 14,
                    right: 14,
                    child: Container(
                      width: 51,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: cream,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '${e.start.day}',
                            style: const TextStyle(
                              fontSize: 23,
                              height: 1,
                              fontWeight: FontWeight.w800,
                              color: ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            months[e.start.month - 1].toUpperCase(),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: terra,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    bottom: 14,
                    child: Text(
                      featured
                          ? 'UN ENCUENTRO PARA TI'
                          : 'VIVE LA CULTURA LOCAL',
                      style: const TextStyle(
                        color: cream,
                        letterSpacing: 2,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (finished)
                    Positioned.fill(
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: ink,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'EVENTO FINALIZADO',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.groups_outlined, size: 14, color: terra),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        e.organizer,
                        style: const TextStyle(fontSize: 11, color: muted),
                      ),
                    ),
                    Text(
                      e.priceLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        color: ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () => showEvent(context, e, state),
                  child: Text(
                    e.title.replaceAll('\n', ' '),
                    style: const TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: ink,
                      height: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      color: muted,
                      size: 15,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        e.venue,
                        style: const TextStyle(fontSize: 12, color: muted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${shortDate(e.start)} · ${hour(e.start)} h',
                  style: const TextStyle(
                    color: terra,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                const Divider(height: 1, color: line),
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Me gusta',
                      onPressed: () async {
                        if (await requireAccess(
                          context,
                          state,
                          'dar Me gusta',
                        )) {
                          await state.toggleLiked(e.id);
                        }
                      },
                      icon: Icon(
                        (state.loggedIn && state.liked.contains(e.id))
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: (state.loggedIn && state.liked.contains(e.id))
                            ? terra
                            : muted,
                        size: 22,
                      ),
                    ),
                    Builder(
                      builder: (shareContext) => IconButton(
                        tooltip: 'Compartir evento',
                        onPressed: () => shareEvent(shareContext, e),
                        icon: const Icon(
                          Icons.ios_share_outlined,
                          size: 20,
                          color: muted,
                        ),
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: finished
                          ? null
                          : () async {
                              if (await requireAccess(
                                context,
                                state,
                                'guardar este evento en tu agenda',
                              )) {
                                await state.toggleSaved(e.id);
                              }
                            },
                      icon: Icon(
                        (state.loggedIn && state.saved.contains(e.id))
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        size: 19,
                      ),
                      label: Text(
                        finished
                            ? 'Finalizado'
                            : (state.loggedIn && state.saved.contains(e.id))
                            ? 'En tu agenda'
                            : 'Guardar',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void showEvent(BuildContext context, CulturalEvent event, AppState state) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => EventDetail(event: event, state: state),
    ),
  );
}

Uri directionsFor(CulturalEvent event, String mode) =>
    Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': event.approximateLocation
          ? '${event.venue}, Trujillo, Perú'
          : '${event.latitude},${event.longitude}',
      'travelmode': mode,
    });

Future<void> shareEvent(BuildContext context, CulturalEvent event) async {
  final box = context.findRenderObject();
  final origin = box is RenderBox && box.hasSize && !box.size.isEmpty
      ? box.localToGlobal(Offset.zero) & box.size
      : null;
  try {
    await SharePlus.instance.share(
      ShareParams(
        text: digitalEventCard(event),
        title: 'Compartir evento',
        subject: event.title.replaceAll('\n', ' '),
        sharePositionOrigin: origin,
      ),
    );
  } catch (_) {
    if (context.mounted) {
      toast(
        context,
        'No se pudo abrir el menú para compartir. Inténtalo nuevamente.',
      );
    }
  }
}

String digitalEventCard(CulturalEvent e) =>
    '${e.title.replaceAll('\n', ' ')}\n'
    '${shortDate(e.start)} ${hour(e.start)} h · ${e.venue}\n'
    '${e.priceLabel}\n'
    '${e.illustrative
        ? 'Evento ilustrativo de Trama'
        : e.sourceUrl.isEmpty
        ? e.source
        : e.sourceUrl}';

class EventDetail extends StatelessWidget {
  final CulturalEvent event;
  final AppState state;
  const EventDetail({super.key, required this.event, required this.state});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: state,
    builder: (context, _) {
      final e = event;
      final finished = e.hasFinishedAt(DateTime.now());
      final related = state.events
          .where((v) => v.id != e.id && v.category == e.category)
          .toList();
      return Scaffold(
        appBar: AppBar(
          title: Text(finished ? 'Evento finalizado' : 'El próximo encuentro'),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: ListView(
              children: [
                Stack(
                  children: [
                    EventArt(
                      kind: e.art,
                      height: 280,
                      imageAsset: e.imageAsset,
                      imageBase64: e.imageBase64,
                      imageLabel: e.title.replaceAll('\n', ' '),
                    ),
                    if (finished)
                      const Positioned.fill(
                        child: ColoredBox(color: Color(0x990D1F38)),
                      ),
                    if (finished)
                      const Positioned.fill(
                        child: Center(
                          child: Text(
                            'EVENTO FINALIZADO',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const WovenBand(),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (finished) ...[
                        const Text(
                          'Esta actividad ya terminó. Puedes consultar su información y publicación original.',
                          style: TextStyle(
                            color: ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      Eyebrow(e.category),
                      const SizedBox(height: 10),
                      Text(
                        e.title.replaceAll('\n', ' '),
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Por ${e.organizer}',
                        style: const TextStyle(color: muted),
                      ),
                      const SizedBox(height: 20),
                      detailRow(
                        Icons.calendar_month_outlined,
                        '${shortDate(e.start)} de ${e.start.year} · ${hour(e.start)} h',
                      ),
                      detailRow(Icons.location_on_outlined, e.venue),
                      if (e.approximateLocation)
                        const Text(
                          'Marcador aproximado: confirma la ubicación antes de salir.',
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                      detailRow(
                        Icons.confirmation_number_outlined,
                        e.priceLabel,
                      ),
                      const SizedBox(height: 12),
                      Builder(
                        builder: (shareContext) => OutlinedButton.icon(
                          onPressed: () => shareEvent(shareContext, e),
                          icon: const Icon(Icons.ios_share_outlined),
                          label: const Text('Compartir evento'),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(e.description),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: finished
                            ? null
                            : () async {
                                if (await requireAccess(
                                  context,
                                  state,
                                  'guardar este evento en tu agenda',
                                )) {
                                  await state.toggleSaved(e.id);
                                }
                              },
                        icon: Icon(
                          (state.loggedIn && state.saved.contains(e.id))
                              ? Icons.bookmark_added
                              : Icons.bookmark_add_outlined,
                        ),
                        label: Text(
                          finished
                              ? (state.loggedIn && state.saved.contains(e.id))
                                    ? 'Guardado en tu agenda'
                                    : 'Evento finalizado'
                              : (state.loggedIn && state.saved.contains(e.id))
                              ? 'Quitar de mi agenda'
                              : 'Agregar a mi agenda',
                        ),
                      ),
                      if (!finished) ...[
                        const SizedBox(height: 10),
                        const Text(
                          'Los recordatorios de tus eventos guardados se configuran en Mi perfil.',
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: () => openExternal(
                            context,
                            directionsFor(e, 'walking'),
                          ),
                          icon: const Icon(Icons.directions_outlined),
                          label: const Text('Ruta a pie en Google Maps'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: () => openExternal(
                            context,
                            directionsFor(e, 'transit'),
                          ),
                          icon: const Icon(Icons.directions_bus_outlined),
                          label: const Text('Ruta en transporte público'),
                        ),
                        const SizedBox(height: 5),
                      ],
                      if (!finished &&
                          RoutesService.enabled &&
                          AppState.mapsEnabled &&
                          !kIsWeb &&
                          defaultTargetPlatform == TargetPlatform.android)
                        FilledButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  EventRouteView(state: state, event: e),
                            ),
                          ),
                          icon: const Icon(Icons.route),
                          label: const Text('Calcular ruta en Trama'),
                        ),
                      if (!finished)
                        const Text(
                          'Las rutas dependen de la disponibilidad de Google Maps. Comprueba el recorrido antes de salir.',
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEDEDE2),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Eyebrow('Información de origen', color: ink),
                            const SizedBox(height: 7),
                            Text(e.source),
                            const SizedBox(height: 5),
                            Text(
                              e.illustrative
                                  ? 'Datos ilustrativos; sin verificación de un organizador.'
                                  : e.sourceUrl.isEmpty
                                  ? 'No hay enlace a una publicación original. Confirma los datos y posibles cambios con el organizador.'
                                  : e.updatedAt == null
                                  ? 'Fecha de actualización no informada. Comprueba los datos con el organizador antes de asistir.'
                                  : 'Actualizado el ${shortDate(e.updatedAt!)}. Comprueba los cambios con el organizador.',
                              style: const TextStyle(
                                fontSize: 12,
                                color: muted,
                              ),
                            ),
                            if (e.sourceUrl.isNotEmpty)
                              TextButton(
                                onPressed: () => openExternal(
                                  context,
                                  Uri.parse(e.sourceUrl),
                                ),
                                child: const Text('Ver publicación original ↗'),
                              )
                            else if (e.illustrative)
                              const Text(
                                'Evento ficticio de muestra. No es una convocatoria real.',
                                style: TextStyle(fontSize: 12, color: muted),
                              ),
                          ],
                        ),
                      ),
                      if (related.isNotEmpty) ...[
                        const SizedBox(height: 26),
                        Text(
                          'También va contigo',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 14),
                        for (final r in related)
                          EventCard(event: r, state: state),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  Widget detailRow(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Icon(icon, color: terra, size: 22),
        const SizedBox(width: 12),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

class AgendaView extends StatefulWidget {
  final AppState state;
  const AgendaView({super.key, required this.state});
  @override
  State<AgendaView> createState() => _AgendaViewState();
}

class _AgendaViewState extends State<AgendaView> {
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? selected;
  @override
  Widget build(BuildContext context) {
    if (!widget.state.loggedIn) {
      return AccessPrompt(
        state: widget.state,
        action: 'organizar tu calendario y guardar tus planes',
      );
    }
    final saved =
        widget.state.events
            .where((e) => widget.state.saved.contains(e.id))
            .toList()
          ..sort((a, b) => a.start.compareTo(b.start));
    final visible = saved
        .where((e) => selected == null || sameDay(e.start, selected!))
        .toList();
    final count = DateTime(month.year, month.month + 1, 0).day;
    final offset = month.weekday - 1;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Eyebrow('Hazle espacio a la cultura'),
        const SizedBox(height: 10),
        Text(
          'Tu agenda cultural',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 10),
        const Text(
          'Los planes que no te quieres perder.',
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: line),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Mes anterior',
                    onPressed: () => setState(
                      () => month = DateTime(month.year, month.month - 1),
                    ),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      '${months[month.month - 1].toUpperCase()} ${month.year}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Mes siguiente',
                    onPressed: () => setState(
                      () => month = DateTime(month.year, month.month + 1),
                    ),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              Row(
                children: [
                  for (final d in ['L', 'M', 'M', 'J', 'V', 'S', 'D'])
                    Expanded(
                      child: Center(
                        child: Text(
                          d,
                          style: const TextStyle(color: muted, fontSize: 11),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                ),
                itemCount: ((count + offset) / 7).ceil() * 7,
                itemBuilder: (context, i) {
                  final day = i - offset + 1;
                  if (day < 1 || day > count) return const SizedBox.shrink();
                  final d = DateTime(month.year, month.month, day);
                  final active = selected != null && sameDay(selected!, d);
                  final hasEvent = saved.any((e) => sameDay(e.start, d));
                  return Semantics(
                    button: true,
                    label:
                        '$day ${months[month.month - 1]}${hasEvent ? ', evento guardado' : ''}',
                    child: InkWell(
                      onTap: () => setState(() => selected = active ? null : d),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: active
                              ? terra
                              : sameDay(d, DateTime.now())
                              ? const Color(0xFFF5EDE5)
                              : null,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$day',
                              style: TextStyle(
                                fontWeight: hasEvent
                                    ? FontWeight.w800
                                    : FontWeight.normal,
                                color: active ? cream : ink,
                              ),
                            ),
                            if (hasEvent)
                              Container(
                                width: 4,
                                height: 4,
                                margin: const EdgeInsets.only(top: 2),
                                decoration: BoxDecoration(
                                  color: active ? cream : terra,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: Text(
                selected == null
                    ? 'Tus encuentros guardados'
                    : 'Planes del ${shortDate(selected!)}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            if (selected != null)
              TextButton(
                onPressed: () => setState(() => selected = null),
                child: const Text('Ver todos'),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (visible.isEmpty)
          const EmptyState(
            title: 'Tu próximo plan empieza aquí',
            body: 'Guarda un evento desde Descubrir para verlo en tu agenda.',
            icon: Icons.bookmark_border,
          ),
        for (final e in visible) EventCard(event: e, state: widget.state),
      ],
    );
  }
}
