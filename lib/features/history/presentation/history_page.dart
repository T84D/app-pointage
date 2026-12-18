import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/attendance_record.dart';
import '../../../domain/entities/attendance_session.dart';
import '../../../domain/entities/attendance_status.dart';
import '../../attendance/application/attendance_providers.dart';

class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(attendanceHistoryProvider);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Historique des sessions',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              IconButton(
                tooltip: 'Actualiser',
                onPressed: () => ref.invalidate(attendanceHistoryProvider),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: history.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(
                child: TextButton(
                  onPressed: () => ref.invalidate(attendanceHistoryProvider),
                  child: const Text(
                    'Impossible de charger l’historique. Réessayer',
                  ),
                ),
              ),
              data: (sessions) {
                final closed =
                    sessions.where((session) => !session.isOpen).toList()
                      ..sort((a, b) {
                        final date = b.date.compareTo(a.date);
                        return date != 0 ? date : b.id!.compareTo(a.id!);
                      });
                if (closed.isEmpty) {
                  return const Center(
                    child: Text('Aucune session terminée pour le moment.'),
                  );
                }
                return ListView.builder(
                  key: const Key('history-session-list'),
                  itemCount: closed.length,
                  itemBuilder: (context, index) {
                    final session = closed[index];
                    return Card(
                      clipBehavior: Clip.antiAlias,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ExpansionTile(
                        leading: const Icon(Icons.event_available),
                        title: Text(
                          '${session.className} — ${_date(session.date)}',
                        ),
                        subtitle: Text(
                          'Début ${_time(session.startedAtUtc)}'
                          '${session.closedAtUtc == null ? '' : ' · Fin ${_time(session.closedAtUtc!)}'}',
                        ),
                        children: [
                          ref
                              .watch(
                                attendanceRecordsProvider(session.id!),
                              )
                              .when(
                                loading: () => const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                ),
                                error: (error, stack) => const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Text(
                                    'Impossible de charger cette session.',
                                  ),
                                ),
                                data: (records) => _sessionDetails(
                                  context,
                                  ref,
                                  session,
                                  records,
                                ),
                              ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _sessionDetails(
    BuildContext context,
    WidgetRef ref,
    AttendanceSession session,
    List<AttendanceRecord> records,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OutlinedButton.icon(
            onPressed: () => _export(context, ref, session, records),
            icon: const Icon(Icons.download),
            label: const Text('Exporter cette session'),
          ),
          const SizedBox(height: 8),
          for (final record in records)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${record.lastName} ${record.firstName}'),
              subtitle: record.externalId == null || record.externalId!.isEmpty
                  ? null
                  : Text(record.externalId!),
              trailing: Text(_status(record.status)),
            ),
        ],
      ),
    );
  }

  Future<void> _export(
    BuildContext context,
    WidgetRef ref,
    AttendanceSession session,
    List<AttendanceRecord> records,
  ) async {
    try {
      final saved = await ref.read(saveAttendanceCsvProvider)(
        attendanceCsv(session, records),
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved ? 'Export de la session enregistré.' : 'Export annulé.',
          ),
        ),
      );
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'export de l’historique',
        ),
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d’exporter la session.')),
      );
    }
  }

  static String _date(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  static String _time(DateTime value) {
    final local = value.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  static String _status(AttendanceStatus status) => switch (status) {
    AttendanceStatus.present => 'Présent',
    AttendanceStatus.absent => 'Absent',
    AttendanceStatus.late => 'Retard',
    AttendanceStatus.excused => 'Excusé',
    AttendanceStatus.unmarked => 'Non pointé',
  };
}
