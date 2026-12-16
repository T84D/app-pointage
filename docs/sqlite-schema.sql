PRAGMA foreign_keys = ON;

CREATE TABLE Classes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT
    NOT NULL
    CHECK (length(trim(name)) BETWEEN 1 AND 100),
  name_key TEXT
    NOT NULL
    CHECK (length(trim(name_key)) > 0),
  description TEXT
    CHECK (description IS NULL OR length(description) <= 500),
  created_at_utc TEXT
    NOT NULL
    CHECK (
      length(created_at_utc) = 24
      AND created_at_utc GLOB
        '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'
      AND julianday(created_at_utc) IS NOT NULL
    ),
  archived_at_utc TEXT
    CHECK (
      archived_at_utc IS NULL
      OR (
        length(archived_at_utc) = 24
        AND archived_at_utc GLOB
          '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'
        AND julianday(archived_at_utc) IS NOT NULL
      )
    )
);

CREATE UNIQUE INDEX uq_classes_active_name_key
  ON Classes (name_key)
  WHERE archived_at_utc IS NULL;

CREATE TABLE Students (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  class_id INTEGER NOT NULL
    REFERENCES Classes(id) ON DELETE RESTRICT,
  external_id TEXT
    CHECK (external_id IS NULL OR length(trim(external_id)) > 0),
  last_name TEXT
    NOT NULL
    CHECK (length(trim(last_name)) BETWEEN 1 AND 100),
  first_name TEXT
    NOT NULL
    CHECK (length(trim(first_name)) BETWEEN 1 AND 100),
  created_at_utc TEXT
    NOT NULL
    CHECK (
      length(created_at_utc) = 24
      AND created_at_utc GLOB
        '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'
      AND julianday(created_at_utc) IS NOT NULL
    ),
  archived_at_utc TEXT
    CHECK (
      archived_at_utc IS NULL
      OR (
        length(archived_at_utc) = 24
        AND archived_at_utc GLOB
          '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'
        AND julianday(archived_at_utc) IS NOT NULL
      )
    )
);

CREATE UNIQUE INDEX uq_students_class_external_id
  ON Students (class_id, external_id)
  WHERE external_id IS NOT NULL;

CREATE INDEX idx_students_class_name
  ON Students (class_id, last_name, first_name);

CREATE TABLE StudentDetails (
  student_id INTEGER PRIMARY KEY
    REFERENCES Students(id) ON DELETE CASCADE,
  date_of_birth TEXT CHECK (
    date_of_birth IS NULL OR (
      length(date_of_birth) = 10
      AND date_of_birth GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
      AND date(date_of_birth) IS NOT NULL
    )
  ),
  address TEXT CHECK (address IS NULL OR length(address) <= 500),
  postal_code TEXT CHECK (postal_code IS NULL OR length(postal_code) <= 20),
  city TEXT CHECK (city IS NULL OR length(city) <= 100),
  phone TEXT CHECK (phone IS NULL OR length(phone) <= 50),
  email TEXT CHECK (email IS NULL OR length(email) <= 254),
  status TEXT CHECK (status IS NULL OR length(status) <= 100)
);

CREATE TABLE AttendanceSessions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  class_id INTEGER NOT NULL
    REFERENCES Classes(id) ON DELETE RESTRICT,
  class_name_snapshot TEXT
    NOT NULL
    CHECK (length(trim(class_name_snapshot)) BETWEEN 1 AND 100),
  session_date TEXT
    NOT NULL
    CHECK (
      length(session_date) = 10
      AND session_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
      AND date(session_date) IS NOT NULL
    ),
  started_at_utc TEXT
    NOT NULL
    CHECK (
      length(started_at_utc) = 24
      AND started_at_utc GLOB
        '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'
      AND julianday(started_at_utc) IS NOT NULL
    ),
  closed_at_utc TEXT
    CHECK (
      closed_at_utc IS NULL
      OR (
        length(closed_at_utc) = 24
        AND closed_at_utc GLOB
          '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'
        AND julianday(closed_at_utc) IS NOT NULL
        AND closed_at_utc >= started_at_utc
      )
    ),
  status TEXT
    NOT NULL
    CHECK (
      status IN ('open', 'closed')
      AND (
        (status = 'open' AND closed_at_utc IS NULL)
        OR (status = 'closed' AND closed_at_utc IS NOT NULL)
      )
    )
);

CREATE UNIQUE INDEX uq_attendance_sessions_one_open_per_class
  ON AttendanceSessions (class_id)
  WHERE status = 'open';

CREATE INDEX idx_attendance_sessions_class_date
  ON AttendanceSessions (class_id, session_date);

CREATE TABLE Attendances (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  session_id INTEGER NOT NULL
    REFERENCES AttendanceSessions(id) ON DELETE CASCADE,
  student_id INTEGER NOT NULL
    REFERENCES Students(id) ON DELETE RESTRICT,
  student_external_id_snapshot TEXT
    CHECK (
      student_external_id_snapshot IS NULL
      OR length(trim(student_external_id_snapshot)) > 0
    ),
  last_name_snapshot TEXT
    NOT NULL
    CHECK (length(trim(last_name_snapshot)) BETWEEN 1 AND 100),
  first_name_snapshot TEXT
    NOT NULL
    CHECK (length(trim(first_name_snapshot)) BETWEEN 1 AND 100),
  status TEXT
    NOT NULL
    CHECK (status IN ('unmarked', 'present', 'absent', 'late', 'excused')),
  marked_at_utc TEXT
    CHECK (
      marked_at_utc IS NULL
      OR (
        length(marked_at_utc) = 24
        AND marked_at_utc GLOB
          '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'
        AND julianday(marked_at_utc) IS NOT NULL
      )
    ),
  UNIQUE (session_id, student_id),
  CHECK (
    (status = 'unmarked' AND marked_at_utc IS NULL)
    OR (
      status IN ('present', 'absent', 'late', 'excused')
      AND marked_at_utc IS NOT NULL
    )
  )
);

CREATE INDEX idx_attendances_session
  ON Attendances (session_id);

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
END;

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
END;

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
END;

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
END;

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
END;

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
END;

CREATE TRIGGER attendance_sessions_are_immutable_after_close
BEFORE UPDATE ON AttendanceSessions
WHEN OLD.status = 'closed'
BEGIN
  SELECT RAISE(ABORT, 'closed_session_is_immutable');
END;

CREATE TRIGGER attendance_sessions_cannot_delete_after_close
BEFORE DELETE ON AttendanceSessions
WHEN OLD.status = 'closed'
BEGIN
  SELECT RAISE(ABORT, 'closed_session_cannot_be_deleted');
END;

CREATE TRIGGER attendances_require_open_session_for_update
BEFORE UPDATE ON Attendances
WHEN NOT EXISTS (
  SELECT 1
  FROM AttendanceSessions
  WHERE id = OLD.session_id AND status = 'open'
)
BEGIN
  SELECT RAISE(ABORT, 'closed_session_is_immutable');
END;

CREATE TRIGGER attendances_prevent_delete_from_closed_session
BEFORE DELETE ON Attendances
WHEN EXISTS (
  SELECT 1
  FROM AttendanceSessions
  WHERE id = OLD.session_id AND status = 'closed'
)
BEGIN
  SELECT RAISE(ABORT, 'closed_session_is_immutable');
END;
