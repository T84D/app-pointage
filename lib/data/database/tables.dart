import 'package:drift/drift.dart';

@TableIndex.sql('''
  CREATE UNIQUE INDEX uq_classes_active_name_key
  ON Classes (name_key)
  WHERE archived_at_utc IS NULL
''')
class Classes extends Table {
  @override
  String get tableName => 'Classes';

  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text().customConstraint(
        'NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 100)',
      )();

  TextColumn get nameKey =>
      text().customConstraint('NOT NULL CHECK (length(trim(name_key)) > 0)')();

  TextColumn get description => text().nullable().customConstraint(
        'CHECK (description IS NULL OR length(description) <= 500)',
      )();

  TextColumn get createdAtUtc => text().customConstraint(
        "NOT NULL CHECK (length(created_at_utc) = 24 AND created_at_utc GLOB "
        "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T"
        "[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z' "
        'AND julianday(created_at_utc) IS NOT NULL)',
      )();

  TextColumn get archivedAtUtc => text().nullable().customConstraint(
        "CHECK (archived_at_utc IS NULL OR (length(archived_at_utc) = 24 "
        "AND archived_at_utc GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-"
        "[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z' "
        'AND julianday(archived_at_utc) IS NOT NULL))',
      )();
}

@TableIndex.sql('''
  CREATE UNIQUE INDEX uq_students_class_external_id
  ON Students (class_id, external_id)
  WHERE external_id IS NOT NULL
''')
@TableIndex(
  name: 'idx_students_class_name',
  columns: {#classId, #lastName, #firstName},
)
class Students extends Table {
  @override
  String get tableName => 'Students';

  IntColumn get id => integer().autoIncrement()();

  IntColumn get classId => integer()();

  TextColumn get externalId => text().nullable().customConstraint(
        'CHECK (external_id IS NULL OR length(trim(external_id)) > 0)',
      )();

  TextColumn get lastName => text().customConstraint(
        'NOT NULL CHECK (length(trim(last_name)) BETWEEN 1 AND 100)',
      )();

  TextColumn get firstName => text().customConstraint(
        'NOT NULL CHECK (length(trim(first_name)) BETWEEN 1 AND 100)',
      )();

  TextColumn get createdAtUtc => text().customConstraint(
        "NOT NULL CHECK (length(created_at_utc) = 24 AND created_at_utc GLOB "
        "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T"
        "[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z' "
        'AND julianday(created_at_utc) IS NOT NULL)',
      )();

  TextColumn get archivedAtUtc => text().nullable().customConstraint(
        "CHECK (archived_at_utc IS NULL OR (length(archived_at_utc) = 24 "
        "AND archived_at_utc GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-"
        "[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z' "
        'AND julianday(archived_at_utc) IS NOT NULL))',
      )();

  @override
  List<String> get customConstraints => [
        'FOREIGN KEY (class_id) REFERENCES Classes (id) ON DELETE RESTRICT',
      ];
}

@TableIndex.sql('''
  CREATE UNIQUE INDEX uq_attendance_sessions_one_open_per_class
  ON AttendanceSessions (class_id)
  WHERE status = 'open'
''')
@TableIndex(
  name: 'idx_attendance_sessions_class_date',
  columns: {#classId, #sessionDate},
)
class AttendanceSessions extends Table {
  @override
  String get tableName => 'AttendanceSessions';

  IntColumn get id => integer().autoIncrement()();

  IntColumn get classId => integer()();

  TextColumn get classNameSnapshot => text().customConstraint(
        'NOT NULL CHECK (length(trim(class_name_snapshot)) BETWEEN 1 AND 100)',
      )();

  TextColumn get sessionDate => text().customConstraint(
        "NOT NULL CHECK (length(session_date) = 10 AND session_date GLOB "
        "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]' "
        'AND date(session_date) IS NOT NULL)',
      )();

  TextColumn get startedAtUtc => text().customConstraint(
        "NOT NULL CHECK (length(started_at_utc) = 24 AND started_at_utc GLOB "
        "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T"
        "[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z' "
        'AND julianday(started_at_utc) IS NOT NULL)',
      )();

  TextColumn get closedAtUtc => text().nullable().customConstraint(
        "CHECK (closed_at_utc IS NULL OR (length(closed_at_utc) = 24 "
        "AND closed_at_utc GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-"
        "[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z' "
        'AND julianday(closed_at_utc) IS NOT NULL '
        'AND closed_at_utc >= started_at_utc))',
      )();

  TextColumn get status => text().customConstraint(
        "NOT NULL CHECK (status IN ('open', 'closed') AND "
        "((status = 'open' AND closed_at_utc IS NULL) OR "
        "(status = 'closed' AND closed_at_utc IS NOT NULL)))",
      )();

  @override
  List<String> get customConstraints => [
        'FOREIGN KEY (class_id) REFERENCES Classes (id) ON DELETE RESTRICT',
      ];
}

@TableIndex(name: 'idx_attendances_session', columns: {#sessionId})
class Attendances extends Table {
  @override
  String get tableName => 'Attendances';

  IntColumn get id => integer().autoIncrement()();

  IntColumn get sessionId => integer()();

  IntColumn get studentId => integer()();

  TextColumn get studentExternalIdSnapshot =>
      text().nullable().customConstraint(
            'CHECK (student_external_id_snapshot IS NULL OR '
            'length(trim(student_external_id_snapshot)) > 0)',
          )();

  TextColumn get lastNameSnapshot => text().customConstraint(
        'NOT NULL CHECK (length(trim(last_name_snapshot)) BETWEEN 1 AND 100)',
      )();

  TextColumn get firstNameSnapshot => text().customConstraint(
        'NOT NULL CHECK (length(trim(first_name_snapshot)) BETWEEN 1 AND 100)',
      )();

  TextColumn get status => text().customConstraint(
        "NOT NULL CHECK (status IN ('unmarked', 'present', 'absent', 'late', 'excused'))",
      )();

  TextColumn get markedAtUtc => text().nullable().customConstraint(
        "CHECK (marked_at_utc IS NULL OR (length(marked_at_utc) = 24 "
        "AND marked_at_utc GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-"
        "[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z' "
        'AND julianday(marked_at_utc) IS NOT NULL))',
      )();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
        {sessionId, studentId},
      ];

  @override
  List<String> get customConstraints => [
        'FOREIGN KEY (session_id) REFERENCES AttendanceSessions (id) '
            'ON DELETE CASCADE',
        'FOREIGN KEY (student_id) REFERENCES Students (id) '
            'ON DELETE RESTRICT',
        "CHECK ((status = 'unmarked' AND marked_at_utc IS NULL) OR "
            "(status IN ('present', 'absent', 'late', 'excused') "
            'AND marked_at_utc IS NOT NULL))',
      ];
}
