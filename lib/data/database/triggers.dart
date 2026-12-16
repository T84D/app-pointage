const attendanceUpdateTrigger = '''
  CREATE TRIGGER attendances_require_open_session_for_update
  BEFORE UPDATE ON Attendances
  WHEN NOT EXISTS (
    SELECT 1
    FROM AttendanceSessions
    WHERE id = OLD.session_id AND status = 'open'
  ) OR NOT EXISTS (
    SELECT 1
    FROM AttendanceSessions
    WHERE id = NEW.session_id AND status = 'open'
  )
  BEGIN
    SELECT RAISE(ABORT, 'closed_session_is_immutable');
  END
  ''';

const attendanceAssignmentTriggers = <String>[
  '''
  CREATE TRIGGER attendances_prevent_reassignment
  BEFORE UPDATE OF session_id, student_id ON Attendances
  WHEN NEW.session_id <> OLD.session_id OR NEW.student_id <> OLD.student_id
  BEGIN
    SELECT RAISE(ABORT, 'attendance_assignment_is_immutable');
  END
  ''',
  '''
  CREATE TRIGGER attendance_sessions_prevent_class_change
  BEFORE UPDATE OF class_id ON AttendanceSessions
  WHEN NEW.class_id <> OLD.class_id
  BEGIN
    SELECT RAISE(ABORT, 'session_class_is_immutable');
  END
  ''',
];

const databaseTriggers = <String>[
  '''
  CREATE TRIGGER classes_prevent_archive_with_open_session
  BEFORE UPDATE OF archived_at_utc ON Classes
  WHEN NEW.archived_at_utc IS NOT NULL
    AND OLD.archived_at_utc IS NULL
    AND EXISTS (
      SELECT 1
      FROM AttendanceSessions
      WHERE class_id = OLD.id AND status = 'open'
    )
  BEGIN
    SELECT RAISE(ABORT, 'class_has_open_session');
  END
  ''',
  '''
  CREATE TRIGGER students_prevent_archive_with_open_session
  BEFORE UPDATE OF archived_at_utc ON Students
  WHEN NEW.archived_at_utc IS NOT NULL
    AND OLD.archived_at_utc IS NULL
    AND EXISTS (
      SELECT 1
      FROM Attendances
      JOIN AttendanceSessions ON AttendanceSessions.id = Attendances.session_id
      WHERE Attendances.student_id = OLD.id
        AND AttendanceSessions.status = 'open'
    )
  BEGIN
    SELECT RAISE(ABORT, 'student_has_open_session');
  END
  ''',
  '''
  CREATE TRIGGER students_prevent_transfer_with_open_session
  BEFORE UPDATE OF class_id ON Students
  WHEN NEW.class_id <> OLD.class_id
    AND EXISTS (
      SELECT 1
      FROM Attendances
      JOIN AttendanceSessions ON AttendanceSessions.id = Attendances.session_id
      WHERE Attendances.student_id = OLD.id
        AND AttendanceSessions.status = 'open'
    )
  BEGIN
    SELECT RAISE(ABORT, 'student_has_open_session');
  END
  ''',
  '''
  CREATE TRIGGER attendance_sessions_require_active_class
  BEFORE INSERT ON AttendanceSessions
  WHEN NEW.status <> 'open'
    OR NOT EXISTS (
      SELECT 1
      FROM Classes
      WHERE id = NEW.class_id
        AND archived_at_utc IS NULL
        AND name = NEW.class_name_snapshot
    )
  BEGIN
    SELECT RAISE(ABORT, 'session_requires_active_class');
  END
  ''',
  '''
  CREATE TRIGGER attendances_require_open_matching_roster
  BEFORE INSERT ON Attendances
  WHEN NOT EXISTS (
    SELECT 1
    FROM AttendanceSessions
    JOIN Classes ON Classes.id = AttendanceSessions.class_id
    JOIN Students ON Students.id = NEW.student_id
    WHERE AttendanceSessions.id = NEW.session_id
      AND AttendanceSessions.status = 'open'
      AND Classes.archived_at_utc IS NULL
      AND Students.archived_at_utc IS NULL
      AND Students.class_id = AttendanceSessions.class_id
      AND Students.last_name = NEW.last_name_snapshot
      AND Students.first_name = NEW.first_name_snapshot
      AND Students.external_id IS NEW.student_external_id_snapshot
  )
  BEGIN
    SELECT RAISE(ABORT, 'attendance_requires_open_class_roster');
  END
  ''',
  '''
  CREATE TRIGGER attendance_sessions_require_complete_roster_before_close
  BEFORE UPDATE OF status ON AttendanceSessions
  WHEN OLD.status = 'open'
    AND NEW.status = 'closed'
    AND (
      NOT EXISTS (
        SELECT 1
        FROM Attendances
        WHERE session_id = OLD.id
      )
      OR EXISTS (
        SELECT 1
        FROM Attendances
        WHERE session_id = OLD.id AND status = 'unmarked'
      )
    )
  BEGIN
    SELECT RAISE(ABORT, 'session_has_unmarked_students');
  END
  ''',
  '''
  CREATE TRIGGER attendance_sessions_are_immutable_after_close
  BEFORE UPDATE ON AttendanceSessions
  WHEN OLD.status = 'closed'
  BEGIN
    SELECT RAISE(ABORT, 'closed_session_is_immutable');
  END
  ''',
  '''
  CREATE TRIGGER attendance_sessions_cannot_delete_after_close
  BEFORE DELETE ON AttendanceSessions
  WHEN OLD.status = 'closed'
  BEGIN
    SELECT RAISE(ABORT, 'closed_session_cannot_be_deleted');
  END
  ''',
  attendanceUpdateTrigger,
  ...attendanceAssignmentTriggers,
  '''
  CREATE TRIGGER attendances_prevent_delete_from_closed_session
  BEFORE DELETE ON Attendances
  WHEN EXISTS (
    SELECT 1
    FROM AttendanceSessions
    WHERE id = OLD.session_id AND status = 'closed'
  )
  BEGIN
    SELECT RAISE(ABORT, 'closed_session_is_immutable');
  END
  ''',
];
