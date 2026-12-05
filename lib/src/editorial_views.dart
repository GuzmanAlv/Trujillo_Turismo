import 'package:flutter/material.dart';
import 'app.dart';
import 'state.dart';
import 'design.dart';

String editorialStatus(dynamic status) => switch (status) {
  'pending' => 'Pendiente de revisión',
  'approved' => 'Organizador aprobado',
  'rejected' => 'Rechazado',
  'published' => 'Publicado',
  _ => 'Borrador',
};

class AdminView extends StatefulWidget {
  const AdminView({super.key, required this.state});
  final AppState state;
  @override
  State<AdminView> createState() => _AdminViewState();
}

class _AdminViewState extends State<AdminView> {
  bool busy = false;
  Future<void> run(Future<void> Function() action) async {
    setState(() => busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        toast(
          context,
          'No se pudo completar la operación. Actualiza e inténtalo de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> review(
    Map<String, dynamic> item,
    bool application,
    bool approve,
  ) async {
    final note = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          approve
              ? (application ? 'Aprobar organizador' : 'Publicar evento')
              : 'Rechazar',
        ),
        content: TextField(
          controller: note,
          decoration: InputDecoration(
            labelText: approve
                ? 'Observaciones (opcional)'
                : 'Motivo del rechazo',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (approve || note.text.trim().isNotEmpty) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    final text = note.text;
    note.dispose();
    if (confirmed == true) {
      await run(
        () => widget.state.reviewEditorial(
          item['id'] as String,
          application: application,
          approve: approve,
          note: text,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.state,
    builder: (context, _) {
      final s = widget.state;
      return Scaffold(
        appBar: AppBar(
          title: const Text('Administración'),
          actions: [
            IconButton(
              tooltip: 'Actualizar solicitudes',
              onPressed: busy ? null : () => run(s.refreshEditorial),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: !s.isAdministrator
            ? const Center(
                child: Text('Acceso exclusivo para administradores.'),
              )
            : ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  if (busy) const LinearProgressIndicator(),
                  for (final application in [true, false]) ...[
                    Text(
                      application
                          ? 'Solicitudes de organizador'
                          : 'Eventos para publicar',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    if ((application
                            ? s.editorial.applications
                            : s.editorial.submissions)
                        .where((r) => r['status'] == 'pending')
                        .isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No hay pendientes.'),
                      ),
                    for (final item
                        in (application
                                ? s.editorial.applications
                                : s.editorial.submissions)
                            .where((r) => r['status'] == 'pending'))
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                application
                                    ? 'Organizador: ${item['organization'] ?? 'Sin nombre'}'
                                    : '${item['title'] ?? ''}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              if (!application &&
                                  item['imageBase64'] is String) ...[
                                const SizedBox(height: 12),
                                EventArt(
                                  kind: 0,
                                  height: 180,
                                  imageBase64: item['imageBase64'] as String,
                                  imageLabel: 'Foto del evento a revisar',
                                ),
                              ],
                              for (final key
                                  in application
                                      ? [
                                          'contact',
                                          'email',
                                          'phone',
                                          'website',
                                          'description',
                                        ]
                                      : [
                                          'organizer',
                                          'description',
                                          'category',
                                          'venue',
                                          'start',
                                          'latitude',
                                          'longitude',
                                          'price',
                                          'sourceUrl',
                                        ])
                                if (item[key] != null)
                                  SelectableText(
                                    '${const {'contact': 'Contacto', 'email': 'Correo', 'phone': 'Teléfono', 'website': 'Referencia', 'description': 'Descripción', 'organizer': 'Organizador', 'category': 'Categoría', 'venue': 'Lugar', 'start': 'Fecha', 'latitude': 'Latitud', 'longitude': 'Longitud', 'price': 'Precio (S/)', 'sourceUrl': 'Fuente'}[key] ?? key}: ${item[key]}',
                                  ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 12,
                                children: [
                                  FilledButton(
                                    onPressed: busy
                                        ? null
                                        : () => review(item, application, true),
                                    child: Text(
                                      application ? 'Aprobar' : 'Publicar',
                                    ),
                                  ),
                                  OutlinedButton(
                                    onPressed: busy
                                        ? null
                                        : () =>
                                              review(item, application, false),
                                    child: const Text('Rechazar'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),
                  ],
                ],
              ),
      );
    },
  );
}
