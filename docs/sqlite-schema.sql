PRAGMA foreign_keys = ON;

CREATE TABLE Classes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  nom TEXT NOT NULL,
  description TEXT
);

CREATE TABLE Students (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  nom TEXT NOT NULL,
  prenom TEXT NOT NULL,
  classe_id INTEGER NOT NULL REFERENCES Classes(id) ON DELETE RESTRICT
);

CREATE TABLE AttendanceSessions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  classe_id INTEGER NOT NULL REFERENCES Classes(id) ON DELETE RESTRICT,
  date TEXT NOT NULL,        -- YYYY-MM-DD, date locale de la session
  heure_debut TEXT NOT NULL  -- instant ISO-8601 UTC
);

CREATE TABLE Attendances (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  student_id INTEGER NOT NULL REFERENCES Students(id) ON DELETE RESTRICT,
  session_id INTEGER NOT NULL REFERENCES AttendanceSessions(id) ON DELETE CASCADE,
  statut TEXT NOT NULL CHECK (statut IN ('present', 'absent', 'retard', 'excuse')),
  heure_pointage TEXT,       -- instant ISO-8601 UTC; NULL avant le pointage
  UNIQUE (student_id, session_id)
);

CREATE INDEX idx_students_classe_nom
  ON Students(classe_id, nom, prenom);
CREATE INDEX idx_sessions_classe_date
  ON AttendanceSessions(classe_id, date);
CREATE INDEX idx_attendances_session
  ON Attendances(session_id);
