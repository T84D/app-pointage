import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock.dart';
import '../../../core/name_normalization.dart';
import '../../../domain/entities/attendance_record.dart';
import '../../../domain/entities/attendance_session.dart';
import '../../../domain/entities/attendance_status.dart';
import '../../../domain/repositories/attendance_repository_exception.dart';
import '../../classes/application/class_providers.dart';
import '../../students/application/student_providers.dart';
import '../application/attendance_providers.dart';

class AttendancePage extends ConsumerStatefulWidget {
  const AttendancePage({super.key});

  @override
  ConsumerState<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends ConsumerState<AttendancePage> {
  int? _classId;
  AttendanceSession? _closedSession;
  AttendanceStatus? _filter;
  String _search = '';
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final classes = ref.watch(classesProvider(false));
    return Padding(
      padding: const EdgeInsets.all(16),
      child: classes.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(classesProvider(false)),
            child: const Text('Impossible de charger les classes. Réessayer'),
          ),
        ),
        data: (items) {
          final selected = items
              .where((item) => item.id == _classId)
              .firstOrNull;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pointage des présences',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              DropdownButtonFormField<int>(
                key: ValueKey(selected?.id),
                initialValue: selected?.id,
                decoration: const InputDecoration(labelText: 'Classe active'),
                items: [
                  for (final item in items)
                    DropdownMenuItem(value: item.id, child: Text(item.name)),
                ],
                onChanged: _busy
                    ? null
                    : (value) => setState(() {
                        _classId = value;
                        _closedSession = null;
                      }),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: selected == null
                    ? const Center(
                        child: Text('Sélectionnez une classe active.'),
                      )
                    : _classContent(selected.id!),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _classContent(int classId) {
    final closed = _closedSession;
    if (closed != null && closed.classId == classId) {
      return _sessionContent(closed);
    }
    return ref
        .watch(openAttendanceSessionProvider(classId))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(
            child: TextButton(
              onPressed: () =>
                  ref.invalidate(openAttendanceSessionProvider(classId)),
              child: const Text('Impossible de charger la session. Réessayer'),
            ),
          ),
          data: (session) {
            if (session != null) return _sessionContent(session);
            final students = ref.watch(
              studentsProvider((classId: classId, archived: false, search: '')),
            );
            return students.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => const Center(
                child: Text('Impossible de charger les élèves.'),
              ),
              data: (items) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${items.length} élève(s) actif(s)'),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _busy || items.isEmpty
                        ? null
                        : () => _start(classId),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Démarrer l’appel'),
                  ),
                ],
              ),
            );
          },
        );
  }

  Widget _sessionContent(AttendanceSession session) {
    final sessionId = session.id!;
    return ref
        .watch(attendanceRecordsProvider(sessionId))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(
            child: TextButton(
              onPressed: () =>
                  ref.invalidate(attendanceRecordsProvider(sessionId)),
              child: const Text(
                'Impossible de charger les présences. Réessayer',
              ),
            ),
          ),
          data: (records) {
            final query = normalizedNameKey(_search);
            final visible =
                records
                    .where(
                      (record) =>
                          (_filter == null || record.status == _filter) &&
                          normalizedNameKey(
                            '${record.lastName} ${record.firstName}',
                          ).contains(query),
                    )
                    .toList()
                  ..sort((a, b) {
                    final last = normalizedNameKey(a.lastName)
                        .compareTo(normalizedNameKey(b.lastName));
                    return last != 0
                        ? last
                        : normalizedNameKey(a.firstName)
                              .compareTo(normalizedNameKey(b.firstName));
                  });
            return ListView(
              key: const Key('attendance-session-list'),
              children: [
                Text(
                  '${session.className} — ${session.isOpen ? "appel en cours" : "appel terminé"}',
                ),
                Wrap(
                  spacing: 12,
                  children: [
                    Text('Total : ${records.length}'),
                    for (final status in AttendanceStatus.values)
                      Text(
                        '${_label(status)} : ${records.where((r) => r.status == status).length}',
                      ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if (session.isOpen) ...[
                      FilledButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _allPresent(session, records),
                        icon: const Icon(Icons.done_all),
                        label: const Text('Tous présents'),
                      ),
                      OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () => _close(session, records),
                        child: const Text('Terminer l’appel'),
                      ),
                      TextButton(
                        onPressed: _busy ? null : () => _cancel(session),
                        child: const Text('Annuler cette session'),
                      ),
                    ],
                    OutlinedButton.icon(
                      onPressed: _busy ? null : () => _export(session),
                      icon: const Icon(Icons.download),
                      label: const Text('Exporter CSV'),
                    ),
                    if (!session.isOpen)
                      TextButton(
                        onPressed: () => setState(() => _closedSession = null),
                        child: const Text('Nouvel appel'),
                      ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    SizedBox(
                      width: 240,
                      child: TextField(
                        decoration: const InputDecoration(
                          labelText: 'Rechercher un élève',
                        ),
                        onChanged: (value) => setState(() => _search = value),
                      ),
                    ),
                    DropdownButton<AttendanceStatus?>(
                      value: _filter,
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('Tous les statuts'),
                        ),
                        for (final status in AttendanceStatus.values)
                          DropdownMenuItem(
                            value: status,
                            child: Text(_label(status)),
                          ),
                      ],
                      onChanged: (value) => setState(() => _filter = value),
                    ),
                  ],
                ),
                for (final record in visible)
                  Builder(
                    builder: (context) {
                      final local = record.checkedAtUtc?.toLocal();
                      return Card(
                        child: ListTile(
                          leading: Icon(
                            _icon(record.status),
                            color: _color(record.status),
                          ),
                          title: Text('${record.lastName} ${record.firstName}'),
                          subtitle: Text(
                            '${_label(record.status)}${local == null ? "" : " — ${TimeOfDay.fromDateTime(local).format(context)}"}',
                          ),
                          trailing: DropdownButton<AttendanceStatus>(
                            value: record.status,
                            onChanged: _busy || !session.isOpen
                                ? null
                                : (status) {
                                    if (status != null) {
                                      _mark(session, record.studentId, status);
                                    }
                                  },
                            items: [
                              for (final status in AttendanceStatus.values)
                                DropdownMenuItem(
                                  value: status,
                                  child: Text(_label(status)),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ],
            );
          },
        );
  }

  Future<bool> _confirm(String title, String message, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(child: Text(message)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Retour'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _run(
    Future<void> Function() action, {
    int? sessionId,
    int? classId,
  }) async {
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() => _busy = true);
    try {
      await action();
    } catch (error, stack) {
      final message = switch (error) {
        AttendanceRepositoryException(:final failure) => switch (failure) {
          AttendanceFailure.classNotActive => 'Cette classe n’est plus active.',
          AttendanceFailure.noStudents =>
            'Cette classe ne contient aucun élève actif.',
          AttendanceFailure.sessionAlreadyOpen =>
            'Une session est déjà ouverte pour cette classe.',
          AttendanceFailure.sessionNotOpen =>
            'Cette session n’est plus ouverte.',
          AttendanceFailure.attendanceNotFound => 'Ce pointage n’existe plus.',
          AttendanceFailure.confirmationRequired =>
            'Les présences ont changé. Confirmez à nouveau le remplacement.',
        },
        _ =>
          'Une erreur est survenue. La modification n’a pas été enregistrée.',
      };
      if (error is! AttendanceRepositoryException || !mounted) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'pointage',
          ),
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (classId != null) {
        container.invalidate(openAttendanceSessionProvider(classId));
      }
      if (sessionId != null) {
        container.invalidate(attendanceRecordsProvider(sessionId));
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _start(int classId) async {
    final repository = ref.read(attendanceRepositoryProvider);
    final now = const SystemClock().nowUtc();
    await _run(() async {
      await repository.startSession(
        classId: classId,
        date: now.toLocal(),
        startedAtUtc: now,
      );
    }, classId: classId);
  }

  Future<void> _mark(
    AttendanceSession session,
    int studentId,
    AttendanceStatus status,
  ) async {
    final repository = ref.read(attendanceRepositoryProvider);
    await _run(
      () => repository.setStatus(
        sessionId: session.id!,
        studentId: studentId,
        status: status,
        checkedAtUtc: const SystemClock().nowUtc(),
      ),
      sessionId: session.id,
      classId: session.classId,
    );
  }

  Future<void> _allPresent(
    AttendanceSession session,
    List<AttendanceRecord> records,
  ) async {
    final hasOther = records.any(
      (r) =>
          r.status != AttendanceStatus.unmarked &&
          r.status != AttendanceStatus.present,
    );
    if (hasOther &&
        !await _confirm(
          'Remplacer les statuts ?',
          'Des élèves ont déjà un autre statut. Les marquer tous présents ?',
          'Remplacer',
        )) {
      return;
    }
    if (!mounted) return;
    final repository = ref.read(attendanceRepositoryProvider);
    await _run(
      () => repository.markSessionPresent(
        sessionId: session.id!,
        checkedAtUtc: const SystemClock().nowUtc(),
        replaceExisting: hasOther,
      ),
      sessionId: session.id,
      classId: session.classId,
    );
  }

  Future<void> _close(
    AttendanceSession session,
    List<AttendanceRecord> records,
  ) async {
    final summary = AttendanceStatus.values
        .map(
          (s) => '${_label(s)} : ${records.where((r) => r.status == s).length}',
        )
        .join('\n');
    if (!await _confirm(
      'Terminer l’appel ?',
      '$summary\n\nLes élèves non pointés seront marqués absents. Cette action est définitive.',
      'Terminer',
    )) {
      return;
    }
    if (!mounted) return;
    final repository = ref.read(attendanceRepositoryProvider);
    final now = const SystemClock().nowUtc();
    await _run(
      () async {
        await repository.closeSession(sessionId: session.id!, closedAtUtc: now);
        if (mounted) {
          setState(
            () => _closedSession = AttendanceSession(
              id: session.id,
              classId: session.classId,
              date: session.date,
              startedAtUtc: session.startedAtUtc,
              className: session.className,
              closedAtUtc: now,
            ),
          );
        }
      },
      classId: session.classId,
      sessionId: session.id,
    );
  }

  Future<void> _cancel(AttendanceSession session) async {
    if (!await _confirm(
      'Annuler cette session ?',
      'Tous les pointages de cette session seront supprimés.',
      'Supprimer',
    )) {
      return;
    }
    if (!mounted) return;
    final repository = ref.read(attendanceRepositoryProvider);
    await _run(
      () => repository.cancelSession(session.id!),
      classId: session.classId,
      sessionId: session.id,
    );
  }

  Future<void> _export(AttendanceSession session) async {
    final repository = ref.read(attendanceRepositoryProvider);
    final save = ref.read(saveAttendanceCsvProvider);
    await _run(() async {
      final records = await repository.getSessionAttendances(session.id!);
      final saved = await save(attendanceCsv(session, records));
      if (saved && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Export CSV enregistré.')));
      }
    });
  }
}

String _label(AttendanceStatus status) => switch (status) {
  AttendanceStatus.unmarked => 'Non pointé',
  AttendanceStatus.present => 'Présent',
  AttendanceStatus.absent => 'Absent',
  AttendanceStatus.late => 'Retard',
  AttendanceStatus.excused => 'Excusé',
};

IconData _icon(AttendanceStatus status) => switch (status) {
  AttendanceStatus.unmarked => Icons.help_outline,
  AttendanceStatus.present => Icons.check_circle_outline,
  AttendanceStatus.absent => Icons.cancel_outlined,
  AttendanceStatus.late => Icons.schedule,
  AttendanceStatus.excused => Icons.info_outline,
};

Color _color(AttendanceStatus status) => switch (status) {
  AttendanceStatus.unmarked => Colors.grey,
  AttendanceStatus.present => Colors.green,
  AttendanceStatus.absent => Colors.red,
  AttendanceStatus.late => Colors.orange,
  AttendanceStatus.excused => Colors.blue,
};
