// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ClassesTable extends Classes with TableInfo<$ClassesTable, ClassesData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ClassesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 100)');
  static const VerificationMeta _nameKeyMeta =
      const VerificationMeta('nameKey');
  @override
  late final GeneratedColumn<String> nameKey = GeneratedColumn<String>(
      'name_key', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints: 'NOT NULL CHECK (length(trim(name_key)) > 0)');
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints:
          'CHECK (description IS NULL OR length(description) <= 500)');
  static const VerificationMeta _createdAtUtcMeta =
      const VerificationMeta('createdAtUtc');
  @override
  late final GeneratedColumn<String> createdAtUtc = GeneratedColumn<String>(
      'created_at_utc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL CHECK (length(created_at_utc) = 24 AND created_at_utc GLOB \'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z\' AND julianday(created_at_utc) IS NOT NULL)');
  static const VerificationMeta _archivedAtUtcMeta =
      const VerificationMeta('archivedAtUtc');
  @override
  late final GeneratedColumn<String> archivedAtUtc = GeneratedColumn<String>(
      'archived_at_utc', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints:
          'CHECK (archived_at_utc IS NULL OR (length(archived_at_utc) = 24 AND archived_at_utc GLOB \'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z\' AND julianday(archived_at_utc) IS NOT NULL))');
  @override
  List<GeneratedColumn> get $columns =>
      [id, name, nameKey, description, createdAtUtc, archivedAtUtc];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'Classes';
  @override
  VerificationContext validateIntegrity(Insertable<ClassesData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('name_key')) {
      context.handle(_nameKeyMeta,
          nameKey.isAcceptableOrUnknown(data['name_key']!, _nameKeyMeta));
    } else if (isInserting) {
      context.missing(_nameKeyMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    }
    if (data.containsKey('created_at_utc')) {
      context.handle(
          _createdAtUtcMeta,
          createdAtUtc.isAcceptableOrUnknown(
              data['created_at_utc']!, _createdAtUtcMeta));
    } else if (isInserting) {
      context.missing(_createdAtUtcMeta);
    }
    if (data.containsKey('archived_at_utc')) {
      context.handle(
          _archivedAtUtcMeta,
          archivedAtUtc.isAcceptableOrUnknown(
              data['archived_at_utc']!, _archivedAtUtcMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ClassesData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ClassesData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      nameKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name_key'])!,
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description']),
      createdAtUtc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}created_at_utc'])!,
      archivedAtUtc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}archived_at_utc']),
    );
  }

  @override
  $ClassesTable createAlias(String alias) {
    return $ClassesTable(attachedDatabase, alias);
  }
}

class ClassesData extends DataClass implements Insertable<ClassesData> {
  final int id;
  final String name;
  final String nameKey;
  final String? description;
  final String createdAtUtc;
  final String? archivedAtUtc;
  const ClassesData(
      {required this.id,
      required this.name,
      required this.nameKey,
      this.description,
      required this.createdAtUtc,
      this.archivedAtUtc});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['name_key'] = Variable<String>(nameKey);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['created_at_utc'] = Variable<String>(createdAtUtc);
    if (!nullToAbsent || archivedAtUtc != null) {
      map['archived_at_utc'] = Variable<String>(archivedAtUtc);
    }
    return map;
  }

  ClassesCompanion toCompanion(bool nullToAbsent) {
    return ClassesCompanion(
      id: Value(id),
      name: Value(name),
      nameKey: Value(nameKey),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      createdAtUtc: Value(createdAtUtc),
      archivedAtUtc: archivedAtUtc == null && nullToAbsent
          ? const Value.absent()
          : Value(archivedAtUtc),
    );
  }

  factory ClassesData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ClassesData(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      nameKey: serializer.fromJson<String>(json['nameKey']),
      description: serializer.fromJson<String?>(json['description']),
      createdAtUtc: serializer.fromJson<String>(json['createdAtUtc']),
      archivedAtUtc: serializer.fromJson<String?>(json['archivedAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'nameKey': serializer.toJson<String>(nameKey),
      'description': serializer.toJson<String?>(description),
      'createdAtUtc': serializer.toJson<String>(createdAtUtc),
      'archivedAtUtc': serializer.toJson<String?>(archivedAtUtc),
    };
  }

  ClassesData copyWith(
          {int? id,
          String? name,
          String? nameKey,
          Value<String?> description = const Value.absent(),
          String? createdAtUtc,
          Value<String?> archivedAtUtc = const Value.absent()}) =>
      ClassesData(
        id: id ?? this.id,
        name: name ?? this.name,
        nameKey: nameKey ?? this.nameKey,
        description: description.present ? description.value : this.description,
        createdAtUtc: createdAtUtc ?? this.createdAtUtc,
        archivedAtUtc:
            archivedAtUtc.present ? archivedAtUtc.value : this.archivedAtUtc,
      );
  ClassesData copyWithCompanion(ClassesCompanion data) {
    return ClassesData(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      nameKey: data.nameKey.present ? data.nameKey.value : this.nameKey,
      description:
          data.description.present ? data.description.value : this.description,
      createdAtUtc: data.createdAtUtc.present
          ? data.createdAtUtc.value
          : this.createdAtUtc,
      archivedAtUtc: data.archivedAtUtc.present
          ? data.archivedAtUtc.value
          : this.archivedAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ClassesData(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('nameKey: $nameKey, ')
          ..write('description: $description, ')
          ..write('createdAtUtc: $createdAtUtc, ')
          ..write('archivedAtUtc: $archivedAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, nameKey, description, createdAtUtc, archivedAtUtc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ClassesData &&
          other.id == this.id &&
          other.name == this.name &&
          other.nameKey == this.nameKey &&
          other.description == this.description &&
          other.createdAtUtc == this.createdAtUtc &&
          other.archivedAtUtc == this.archivedAtUtc);
}

class ClassesCompanion extends UpdateCompanion<ClassesData> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> nameKey;
  final Value<String?> description;
  final Value<String> createdAtUtc;
  final Value<String?> archivedAtUtc;
  const ClassesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.nameKey = const Value.absent(),
    this.description = const Value.absent(),
    this.createdAtUtc = const Value.absent(),
    this.archivedAtUtc = const Value.absent(),
  });
  ClassesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String nameKey,
    this.description = const Value.absent(),
    required String createdAtUtc,
    this.archivedAtUtc = const Value.absent(),
  })  : name = Value(name),
        nameKey = Value(nameKey),
        createdAtUtc = Value(createdAtUtc);
  static Insertable<ClassesData> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? nameKey,
    Expression<String>? description,
    Expression<String>? createdAtUtc,
    Expression<String>? archivedAtUtc,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (nameKey != null) 'name_key': nameKey,
      if (description != null) 'description': description,
      if (createdAtUtc != null) 'created_at_utc': createdAtUtc,
      if (archivedAtUtc != null) 'archived_at_utc': archivedAtUtc,
    });
  }

  ClassesCompanion copyWith(
      {Value<int>? id,
      Value<String>? name,
      Value<String>? nameKey,
      Value<String?>? description,
      Value<String>? createdAtUtc,
      Value<String?>? archivedAtUtc}) {
    return ClassesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      nameKey: nameKey ?? this.nameKey,
      description: description ?? this.description,
      createdAtUtc: createdAtUtc ?? this.createdAtUtc,
      archivedAtUtc: archivedAtUtc ?? this.archivedAtUtc,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (nameKey.present) {
      map['name_key'] = Variable<String>(nameKey.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (createdAtUtc.present) {
      map['created_at_utc'] = Variable<String>(createdAtUtc.value);
    }
    if (archivedAtUtc.present) {
      map['archived_at_utc'] = Variable<String>(archivedAtUtc.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ClassesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('nameKey: $nameKey, ')
          ..write('description: $description, ')
          ..write('createdAtUtc: $createdAtUtc, ')
          ..write('archivedAtUtc: $archivedAtUtc')
          ..write(')'))
        .toString();
  }
}

class $StudentsTable extends Students with TableInfo<$StudentsTable, Student> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StudentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _classIdMeta =
      const VerificationMeta('classId');
  @override
  late final GeneratedColumn<int> classId = GeneratedColumn<int>(
      'class_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _externalIdMeta =
      const VerificationMeta('externalId');
  @override
  late final GeneratedColumn<String> externalId = GeneratedColumn<String>(
      'external_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints:
          'CHECK (external_id IS NULL OR length(trim(external_id)) > 0)');
  static const VerificationMeta _lastNameMeta =
      const VerificationMeta('lastName');
  @override
  late final GeneratedColumn<String> lastName = GeneratedColumn<String>(
      'last_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL CHECK (length(trim(last_name)) BETWEEN 1 AND 100)');
  static const VerificationMeta _firstNameMeta =
      const VerificationMeta('firstName');
  @override
  late final GeneratedColumn<String> firstName = GeneratedColumn<String>(
      'first_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL CHECK (length(trim(first_name)) BETWEEN 1 AND 100)');
  static const VerificationMeta _createdAtUtcMeta =
      const VerificationMeta('createdAtUtc');
  @override
  late final GeneratedColumn<String> createdAtUtc = GeneratedColumn<String>(
      'created_at_utc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL CHECK (length(created_at_utc) = 24 AND created_at_utc GLOB \'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z\' AND julianday(created_at_utc) IS NOT NULL)');
  static const VerificationMeta _archivedAtUtcMeta =
      const VerificationMeta('archivedAtUtc');
  @override
  late final GeneratedColumn<String> archivedAtUtc = GeneratedColumn<String>(
      'archived_at_utc', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints:
          'CHECK (archived_at_utc IS NULL OR (length(archived_at_utc) = 24 AND archived_at_utc GLOB \'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z\' AND julianday(archived_at_utc) IS NOT NULL))');
  @override
  List<GeneratedColumn> get $columns => [
        id,
        classId,
        externalId,
        lastName,
        firstName,
        createdAtUtc,
        archivedAtUtc
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'Students';
  @override
  VerificationContext validateIntegrity(Insertable<Student> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('class_id')) {
      context.handle(_classIdMeta,
          classId.isAcceptableOrUnknown(data['class_id']!, _classIdMeta));
    } else if (isInserting) {
      context.missing(_classIdMeta);
    }
    if (data.containsKey('external_id')) {
      context.handle(
          _externalIdMeta,
          externalId.isAcceptableOrUnknown(
              data['external_id']!, _externalIdMeta));
    }
    if (data.containsKey('last_name')) {
      context.handle(_lastNameMeta,
          lastName.isAcceptableOrUnknown(data['last_name']!, _lastNameMeta));
    } else if (isInserting) {
      context.missing(_lastNameMeta);
    }
    if (data.containsKey('first_name')) {
      context.handle(_firstNameMeta,
          firstName.isAcceptableOrUnknown(data['first_name']!, _firstNameMeta));
    } else if (isInserting) {
      context.missing(_firstNameMeta);
    }
    if (data.containsKey('created_at_utc')) {
      context.handle(
          _createdAtUtcMeta,
          createdAtUtc.isAcceptableOrUnknown(
              data['created_at_utc']!, _createdAtUtcMeta));
    } else if (isInserting) {
      context.missing(_createdAtUtcMeta);
    }
    if (data.containsKey('archived_at_utc')) {
      context.handle(
          _archivedAtUtcMeta,
          archivedAtUtc.isAcceptableOrUnknown(
              data['archived_at_utc']!, _archivedAtUtcMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Student map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Student(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      classId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}class_id'])!,
      externalId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}external_id']),
      lastName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_name'])!,
      firstName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}first_name'])!,
      createdAtUtc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}created_at_utc'])!,
      archivedAtUtc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}archived_at_utc']),
    );
  }

  @override
  $StudentsTable createAlias(String alias) {
    return $StudentsTable(attachedDatabase, alias);
  }
}

class Student extends DataClass implements Insertable<Student> {
  final int id;
  final int classId;
  final String? externalId;
  final String lastName;
  final String firstName;
  final String createdAtUtc;
  final String? archivedAtUtc;
  const Student(
      {required this.id,
      required this.classId,
      this.externalId,
      required this.lastName,
      required this.firstName,
      required this.createdAtUtc,
      this.archivedAtUtc});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['class_id'] = Variable<int>(classId);
    if (!nullToAbsent || externalId != null) {
      map['external_id'] = Variable<String>(externalId);
    }
    map['last_name'] = Variable<String>(lastName);
    map['first_name'] = Variable<String>(firstName);
    map['created_at_utc'] = Variable<String>(createdAtUtc);
    if (!nullToAbsent || archivedAtUtc != null) {
      map['archived_at_utc'] = Variable<String>(archivedAtUtc);
    }
    return map;
  }

  StudentsCompanion toCompanion(bool nullToAbsent) {
    return StudentsCompanion(
      id: Value(id),
      classId: Value(classId),
      externalId: externalId == null && nullToAbsent
          ? const Value.absent()
          : Value(externalId),
      lastName: Value(lastName),
      firstName: Value(firstName),
      createdAtUtc: Value(createdAtUtc),
      archivedAtUtc: archivedAtUtc == null && nullToAbsent
          ? const Value.absent()
          : Value(archivedAtUtc),
    );
  }

  factory Student.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Student(
      id: serializer.fromJson<int>(json['id']),
      classId: serializer.fromJson<int>(json['classId']),
      externalId: serializer.fromJson<String?>(json['externalId']),
      lastName: serializer.fromJson<String>(json['lastName']),
      firstName: serializer.fromJson<String>(json['firstName']),
      createdAtUtc: serializer.fromJson<String>(json['createdAtUtc']),
      archivedAtUtc: serializer.fromJson<String?>(json['archivedAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'classId': serializer.toJson<int>(classId),
      'externalId': serializer.toJson<String?>(externalId),
      'lastName': serializer.toJson<String>(lastName),
      'firstName': serializer.toJson<String>(firstName),
      'createdAtUtc': serializer.toJson<String>(createdAtUtc),
      'archivedAtUtc': serializer.toJson<String?>(archivedAtUtc),
    };
  }

  Student copyWith(
          {int? id,
          int? classId,
          Value<String?> externalId = const Value.absent(),
          String? lastName,
          String? firstName,
          String? createdAtUtc,
          Value<String?> archivedAtUtc = const Value.absent()}) =>
      Student(
        id: id ?? this.id,
        classId: classId ?? this.classId,
        externalId: externalId.present ? externalId.value : this.externalId,
        lastName: lastName ?? this.lastName,
        firstName: firstName ?? this.firstName,
        createdAtUtc: createdAtUtc ?? this.createdAtUtc,
        archivedAtUtc:
            archivedAtUtc.present ? archivedAtUtc.value : this.archivedAtUtc,
      );
  Student copyWithCompanion(StudentsCompanion data) {
    return Student(
      id: data.id.present ? data.id.value : this.id,
      classId: data.classId.present ? data.classId.value : this.classId,
      externalId:
          data.externalId.present ? data.externalId.value : this.externalId,
      lastName: data.lastName.present ? data.lastName.value : this.lastName,
      firstName: data.firstName.present ? data.firstName.value : this.firstName,
      createdAtUtc: data.createdAtUtc.present
          ? data.createdAtUtc.value
          : this.createdAtUtc,
      archivedAtUtc: data.archivedAtUtc.present
          ? data.archivedAtUtc.value
          : this.archivedAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Student(')
          ..write('id: $id, ')
          ..write('classId: $classId, ')
          ..write('externalId: $externalId, ')
          ..write('lastName: $lastName, ')
          ..write('firstName: $firstName, ')
          ..write('createdAtUtc: $createdAtUtc, ')
          ..write('archivedAtUtc: $archivedAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, classId, externalId, lastName, firstName,
      createdAtUtc, archivedAtUtc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Student &&
          other.id == this.id &&
          other.classId == this.classId &&
          other.externalId == this.externalId &&
          other.lastName == this.lastName &&
          other.firstName == this.firstName &&
          other.createdAtUtc == this.createdAtUtc &&
          other.archivedAtUtc == this.archivedAtUtc);
}

class StudentsCompanion extends UpdateCompanion<Student> {
  final Value<int> id;
  final Value<int> classId;
  final Value<String?> externalId;
  final Value<String> lastName;
  final Value<String> firstName;
  final Value<String> createdAtUtc;
  final Value<String?> archivedAtUtc;
  const StudentsCompanion({
    this.id = const Value.absent(),
    this.classId = const Value.absent(),
    this.externalId = const Value.absent(),
    this.lastName = const Value.absent(),
    this.firstName = const Value.absent(),
    this.createdAtUtc = const Value.absent(),
    this.archivedAtUtc = const Value.absent(),
  });
  StudentsCompanion.insert({
    this.id = const Value.absent(),
    required int classId,
    this.externalId = const Value.absent(),
    required String lastName,
    required String firstName,
    required String createdAtUtc,
    this.archivedAtUtc = const Value.absent(),
  })  : classId = Value(classId),
        lastName = Value(lastName),
        firstName = Value(firstName),
        createdAtUtc = Value(createdAtUtc);
  static Insertable<Student> custom({
    Expression<int>? id,
    Expression<int>? classId,
    Expression<String>? externalId,
    Expression<String>? lastName,
    Expression<String>? firstName,
    Expression<String>? createdAtUtc,
    Expression<String>? archivedAtUtc,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (classId != null) 'class_id': classId,
      if (externalId != null) 'external_id': externalId,
      if (lastName != null) 'last_name': lastName,
      if (firstName != null) 'first_name': firstName,
      if (createdAtUtc != null) 'created_at_utc': createdAtUtc,
      if (archivedAtUtc != null) 'archived_at_utc': archivedAtUtc,
    });
  }

  StudentsCompanion copyWith(
      {Value<int>? id,
      Value<int>? classId,
      Value<String?>? externalId,
      Value<String>? lastName,
      Value<String>? firstName,
      Value<String>? createdAtUtc,
      Value<String?>? archivedAtUtc}) {
    return StudentsCompanion(
      id: id ?? this.id,
      classId: classId ?? this.classId,
      externalId: externalId ?? this.externalId,
      lastName: lastName ?? this.lastName,
      firstName: firstName ?? this.firstName,
      createdAtUtc: createdAtUtc ?? this.createdAtUtc,
      archivedAtUtc: archivedAtUtc ?? this.archivedAtUtc,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (classId.present) {
      map['class_id'] = Variable<int>(classId.value);
    }
    if (externalId.present) {
      map['external_id'] = Variable<String>(externalId.value);
    }
    if (lastName.present) {
      map['last_name'] = Variable<String>(lastName.value);
    }
    if (firstName.present) {
      map['first_name'] = Variable<String>(firstName.value);
    }
    if (createdAtUtc.present) {
      map['created_at_utc'] = Variable<String>(createdAtUtc.value);
    }
    if (archivedAtUtc.present) {
      map['archived_at_utc'] = Variable<String>(archivedAtUtc.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StudentsCompanion(')
          ..write('id: $id, ')
          ..write('classId: $classId, ')
          ..write('externalId: $externalId, ')
          ..write('lastName: $lastName, ')
          ..write('firstName: $firstName, ')
          ..write('createdAtUtc: $createdAtUtc, ')
          ..write('archivedAtUtc: $archivedAtUtc')
          ..write(')'))
        .toString();
  }
}

class $AttendanceSessionsTable extends AttendanceSessions
    with TableInfo<$AttendanceSessionsTable, AttendanceSession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AttendanceSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _classIdMeta =
      const VerificationMeta('classId');
  @override
  late final GeneratedColumn<int> classId = GeneratedColumn<int>(
      'class_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _classNameSnapshotMeta =
      const VerificationMeta('classNameSnapshot');
  @override
  late final GeneratedColumn<String> classNameSnapshot = GeneratedColumn<
          String>('class_name_snapshot', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL CHECK (length(trim(class_name_snapshot)) BETWEEN 1 AND 100)');
  static const VerificationMeta _sessionDateMeta =
      const VerificationMeta('sessionDate');
  @override
  late final GeneratedColumn<String> sessionDate = GeneratedColumn<String>(
      'session_date', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL CHECK (length(session_date) = 10 AND session_date GLOB \'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]\' AND date(session_date) IS NOT NULL)');
  static const VerificationMeta _startedAtUtcMeta =
      const VerificationMeta('startedAtUtc');
  @override
  late final GeneratedColumn<String> startedAtUtc = GeneratedColumn<String>(
      'started_at_utc', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL CHECK (length(started_at_utc) = 24 AND started_at_utc GLOB \'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z\' AND julianday(started_at_utc) IS NOT NULL)');
  static const VerificationMeta _closedAtUtcMeta =
      const VerificationMeta('closedAtUtc');
  @override
  late final GeneratedColumn<String> closedAtUtc = GeneratedColumn<String>(
      'closed_at_utc', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints:
          'CHECK (closed_at_utc IS NULL OR (length(closed_at_utc) = 24 AND closed_at_utc GLOB \'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z\' AND julianday(closed_at_utc) IS NOT NULL AND closed_at_utc >= started_at_utc))');
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL CHECK (status IN (\'open\', \'closed\') AND ((status = \'open\' AND closed_at_utc IS NULL) OR (status = \'closed\' AND closed_at_utc IS NOT NULL)))');
  @override
  List<GeneratedColumn> get $columns => [
        id,
        classId,
        classNameSnapshot,
        sessionDate,
        startedAtUtc,
        closedAtUtc,
        status
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'AttendanceSessions';
  @override
  VerificationContext validateIntegrity(Insertable<AttendanceSession> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('class_id')) {
      context.handle(_classIdMeta,
          classId.isAcceptableOrUnknown(data['class_id']!, _classIdMeta));
    } else if (isInserting) {
      context.missing(_classIdMeta);
    }
    if (data.containsKey('class_name_snapshot')) {
      context.handle(
          _classNameSnapshotMeta,
          classNameSnapshot.isAcceptableOrUnknown(
              data['class_name_snapshot']!, _classNameSnapshotMeta));
    } else if (isInserting) {
      context.missing(_classNameSnapshotMeta);
    }
    if (data.containsKey('session_date')) {
      context.handle(
          _sessionDateMeta,
          sessionDate.isAcceptableOrUnknown(
              data['session_date']!, _sessionDateMeta));
    } else if (isInserting) {
      context.missing(_sessionDateMeta);
    }
    if (data.containsKey('started_at_utc')) {
      context.handle(
          _startedAtUtcMeta,
          startedAtUtc.isAcceptableOrUnknown(
              data['started_at_utc']!, _startedAtUtcMeta));
    } else if (isInserting) {
      context.missing(_startedAtUtcMeta);
    }
    if (data.containsKey('closed_at_utc')) {
      context.handle(
          _closedAtUtcMeta,
          closedAtUtc.isAcceptableOrUnknown(
              data['closed_at_utc']!, _closedAtUtcMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AttendanceSession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AttendanceSession(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      classId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}class_id'])!,
      classNameSnapshot: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}class_name_snapshot'])!,
      sessionDate: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}session_date'])!,
      startedAtUtc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}started_at_utc'])!,
      closedAtUtc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}closed_at_utc']),
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
    );
  }

  @override
  $AttendanceSessionsTable createAlias(String alias) {
    return $AttendanceSessionsTable(attachedDatabase, alias);
  }
}

class AttendanceSession extends DataClass
    implements Insertable<AttendanceSession> {
  final int id;
  final int classId;
  final String classNameSnapshot;
  final String sessionDate;
  final String startedAtUtc;
  final String? closedAtUtc;
  final String status;
  const AttendanceSession(
      {required this.id,
      required this.classId,
      required this.classNameSnapshot,
      required this.sessionDate,
      required this.startedAtUtc,
      this.closedAtUtc,
      required this.status});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['class_id'] = Variable<int>(classId);
    map['class_name_snapshot'] = Variable<String>(classNameSnapshot);
    map['session_date'] = Variable<String>(sessionDate);
    map['started_at_utc'] = Variable<String>(startedAtUtc);
    if (!nullToAbsent || closedAtUtc != null) {
      map['closed_at_utc'] = Variable<String>(closedAtUtc);
    }
    map['status'] = Variable<String>(status);
    return map;
  }

  AttendanceSessionsCompanion toCompanion(bool nullToAbsent) {
    return AttendanceSessionsCompanion(
      id: Value(id),
      classId: Value(classId),
      classNameSnapshot: Value(classNameSnapshot),
      sessionDate: Value(sessionDate),
      startedAtUtc: Value(startedAtUtc),
      closedAtUtc: closedAtUtc == null && nullToAbsent
          ? const Value.absent()
          : Value(closedAtUtc),
      status: Value(status),
    );
  }

  factory AttendanceSession.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AttendanceSession(
      id: serializer.fromJson<int>(json['id']),
      classId: serializer.fromJson<int>(json['classId']),
      classNameSnapshot: serializer.fromJson<String>(json['classNameSnapshot']),
      sessionDate: serializer.fromJson<String>(json['sessionDate']),
      startedAtUtc: serializer.fromJson<String>(json['startedAtUtc']),
      closedAtUtc: serializer.fromJson<String?>(json['closedAtUtc']),
      status: serializer.fromJson<String>(json['status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'classId': serializer.toJson<int>(classId),
      'classNameSnapshot': serializer.toJson<String>(classNameSnapshot),
      'sessionDate': serializer.toJson<String>(sessionDate),
      'startedAtUtc': serializer.toJson<String>(startedAtUtc),
      'closedAtUtc': serializer.toJson<String?>(closedAtUtc),
      'status': serializer.toJson<String>(status),
    };
  }

  AttendanceSession copyWith(
          {int? id,
          int? classId,
          String? classNameSnapshot,
          String? sessionDate,
          String? startedAtUtc,
          Value<String?> closedAtUtc = const Value.absent(),
          String? status}) =>
      AttendanceSession(
        id: id ?? this.id,
        classId: classId ?? this.classId,
        classNameSnapshot: classNameSnapshot ?? this.classNameSnapshot,
        sessionDate: sessionDate ?? this.sessionDate,
        startedAtUtc: startedAtUtc ?? this.startedAtUtc,
        closedAtUtc: closedAtUtc.present ? closedAtUtc.value : this.closedAtUtc,
        status: status ?? this.status,
      );
  AttendanceSession copyWithCompanion(AttendanceSessionsCompanion data) {
    return AttendanceSession(
      id: data.id.present ? data.id.value : this.id,
      classId: data.classId.present ? data.classId.value : this.classId,
      classNameSnapshot: data.classNameSnapshot.present
          ? data.classNameSnapshot.value
          : this.classNameSnapshot,
      sessionDate:
          data.sessionDate.present ? data.sessionDate.value : this.sessionDate,
      startedAtUtc: data.startedAtUtc.present
          ? data.startedAtUtc.value
          : this.startedAtUtc,
      closedAtUtc:
          data.closedAtUtc.present ? data.closedAtUtc.value : this.closedAtUtc,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AttendanceSession(')
          ..write('id: $id, ')
          ..write('classId: $classId, ')
          ..write('classNameSnapshot: $classNameSnapshot, ')
          ..write('sessionDate: $sessionDate, ')
          ..write('startedAtUtc: $startedAtUtc, ')
          ..write('closedAtUtc: $closedAtUtc, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, classId, classNameSnapshot, sessionDate,
      startedAtUtc, closedAtUtc, status);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AttendanceSession &&
          other.id == this.id &&
          other.classId == this.classId &&
          other.classNameSnapshot == this.classNameSnapshot &&
          other.sessionDate == this.sessionDate &&
          other.startedAtUtc == this.startedAtUtc &&
          other.closedAtUtc == this.closedAtUtc &&
          other.status == this.status);
}

class AttendanceSessionsCompanion extends UpdateCompanion<AttendanceSession> {
  final Value<int> id;
  final Value<int> classId;
  final Value<String> classNameSnapshot;
  final Value<String> sessionDate;
  final Value<String> startedAtUtc;
  final Value<String?> closedAtUtc;
  final Value<String> status;
  const AttendanceSessionsCompanion({
    this.id = const Value.absent(),
    this.classId = const Value.absent(),
    this.classNameSnapshot = const Value.absent(),
    this.sessionDate = const Value.absent(),
    this.startedAtUtc = const Value.absent(),
    this.closedAtUtc = const Value.absent(),
    this.status = const Value.absent(),
  });
  AttendanceSessionsCompanion.insert({
    this.id = const Value.absent(),
    required int classId,
    required String classNameSnapshot,
    required String sessionDate,
    required String startedAtUtc,
    this.closedAtUtc = const Value.absent(),
    required String status,
  })  : classId = Value(classId),
        classNameSnapshot = Value(classNameSnapshot),
        sessionDate = Value(sessionDate),
        startedAtUtc = Value(startedAtUtc),
        status = Value(status);
  static Insertable<AttendanceSession> custom({
    Expression<int>? id,
    Expression<int>? classId,
    Expression<String>? classNameSnapshot,
    Expression<String>? sessionDate,
    Expression<String>? startedAtUtc,
    Expression<String>? closedAtUtc,
    Expression<String>? status,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (classId != null) 'class_id': classId,
      if (classNameSnapshot != null) 'class_name_snapshot': classNameSnapshot,
      if (sessionDate != null) 'session_date': sessionDate,
      if (startedAtUtc != null) 'started_at_utc': startedAtUtc,
      if (closedAtUtc != null) 'closed_at_utc': closedAtUtc,
      if (status != null) 'status': status,
    });
  }

  AttendanceSessionsCompanion copyWith(
      {Value<int>? id,
      Value<int>? classId,
      Value<String>? classNameSnapshot,
      Value<String>? sessionDate,
      Value<String>? startedAtUtc,
      Value<String?>? closedAtUtc,
      Value<String>? status}) {
    return AttendanceSessionsCompanion(
      id: id ?? this.id,
      classId: classId ?? this.classId,
      classNameSnapshot: classNameSnapshot ?? this.classNameSnapshot,
      sessionDate: sessionDate ?? this.sessionDate,
      startedAtUtc: startedAtUtc ?? this.startedAtUtc,
      closedAtUtc: closedAtUtc ?? this.closedAtUtc,
      status: status ?? this.status,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (classId.present) {
      map['class_id'] = Variable<int>(classId.value);
    }
    if (classNameSnapshot.present) {
      map['class_name_snapshot'] = Variable<String>(classNameSnapshot.value);
    }
    if (sessionDate.present) {
      map['session_date'] = Variable<String>(sessionDate.value);
    }
    if (startedAtUtc.present) {
      map['started_at_utc'] = Variable<String>(startedAtUtc.value);
    }
    if (closedAtUtc.present) {
      map['closed_at_utc'] = Variable<String>(closedAtUtc.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AttendanceSessionsCompanion(')
          ..write('id: $id, ')
          ..write('classId: $classId, ')
          ..write('classNameSnapshot: $classNameSnapshot, ')
          ..write('sessionDate: $sessionDate, ')
          ..write('startedAtUtc: $startedAtUtc, ')
          ..write('closedAtUtc: $closedAtUtc, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }
}

class $AttendancesTable extends Attendances
    with TableInfo<$AttendancesTable, Attendance> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AttendancesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _sessionIdMeta =
      const VerificationMeta('sessionId');
  @override
  late final GeneratedColumn<int> sessionId = GeneratedColumn<int>(
      'session_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _studentIdMeta =
      const VerificationMeta('studentId');
  @override
  late final GeneratedColumn<int> studentId = GeneratedColumn<int>(
      'student_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _studentExternalIdSnapshotMeta =
      const VerificationMeta('studentExternalIdSnapshot');
  @override
  late final GeneratedColumn<
      String> studentExternalIdSnapshot = GeneratedColumn<
          String>('student_external_id_snapshot', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints:
          'CHECK (student_external_id_snapshot IS NULL OR length(trim(student_external_id_snapshot)) > 0)');
  static const VerificationMeta _lastNameSnapshotMeta =
      const VerificationMeta('lastNameSnapshot');
  @override
  late final GeneratedColumn<String> lastNameSnapshot = GeneratedColumn<String>(
      'last_name_snapshot', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL CHECK (length(trim(last_name_snapshot)) BETWEEN 1 AND 100)');
  static const VerificationMeta _firstNameSnapshotMeta =
      const VerificationMeta('firstNameSnapshot');
  @override
  late final GeneratedColumn<String> firstNameSnapshot = GeneratedColumn<
          String>('first_name_snapshot', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL CHECK (length(trim(first_name_snapshot)) BETWEEN 1 AND 100)');
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      $customConstraints:
          'NOT NULL CHECK (status IN (\'unmarked\', \'present\', \'absent\', \'late\', \'excused\'))');
  static const VerificationMeta _markedAtUtcMeta =
      const VerificationMeta('markedAtUtc');
  @override
  late final GeneratedColumn<String> markedAtUtc = GeneratedColumn<String>(
      'marked_at_utc', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      $customConstraints:
          'CHECK (marked_at_utc IS NULL OR (length(marked_at_utc) = 24 AND marked_at_utc GLOB \'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z\' AND julianday(marked_at_utc) IS NOT NULL))');
  @override
  List<GeneratedColumn> get $columns => [
        id,
        sessionId,
        studentId,
        studentExternalIdSnapshot,
        lastNameSnapshot,
        firstNameSnapshot,
        status,
        markedAtUtc
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'Attendances';
  @override
  VerificationContext validateIntegrity(Insertable<Attendance> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('session_id')) {
      context.handle(_sessionIdMeta,
          sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta));
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('student_id')) {
      context.handle(_studentIdMeta,
          studentId.isAcceptableOrUnknown(data['student_id']!, _studentIdMeta));
    } else if (isInserting) {
      context.missing(_studentIdMeta);
    }
    if (data.containsKey('student_external_id_snapshot')) {
      context.handle(
          _studentExternalIdSnapshotMeta,
          studentExternalIdSnapshot.isAcceptableOrUnknown(
              data['student_external_id_snapshot']!,
              _studentExternalIdSnapshotMeta));
    }
    if (data.containsKey('last_name_snapshot')) {
      context.handle(
          _lastNameSnapshotMeta,
          lastNameSnapshot.isAcceptableOrUnknown(
              data['last_name_snapshot']!, _lastNameSnapshotMeta));
    } else if (isInserting) {
      context.missing(_lastNameSnapshotMeta);
    }
    if (data.containsKey('first_name_snapshot')) {
      context.handle(
          _firstNameSnapshotMeta,
          firstNameSnapshot.isAcceptableOrUnknown(
              data['first_name_snapshot']!, _firstNameSnapshotMeta));
    } else if (isInserting) {
      context.missing(_firstNameSnapshotMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('marked_at_utc')) {
      context.handle(
          _markedAtUtcMeta,
          markedAtUtc.isAcceptableOrUnknown(
              data['marked_at_utc']!, _markedAtUtcMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
        {sessionId, studentId},
      ];
  @override
  Attendance map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Attendance(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      sessionId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}session_id'])!,
      studentId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}student_id'])!,
      studentExternalIdSnapshot: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}student_external_id_snapshot']),
      lastNameSnapshot: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}last_name_snapshot'])!,
      firstNameSnapshot: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}first_name_snapshot'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      markedAtUtc: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}marked_at_utc']),
    );
  }

  @override
  $AttendancesTable createAlias(String alias) {
    return $AttendancesTable(attachedDatabase, alias);
  }
}

class Attendance extends DataClass implements Insertable<Attendance> {
  final int id;
  final int sessionId;
  final int studentId;
  final String? studentExternalIdSnapshot;
  final String lastNameSnapshot;
  final String firstNameSnapshot;
  final String status;
  final String? markedAtUtc;
  const Attendance(
      {required this.id,
      required this.sessionId,
      required this.studentId,
      this.studentExternalIdSnapshot,
      required this.lastNameSnapshot,
      required this.firstNameSnapshot,
      required this.status,
      this.markedAtUtc});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['session_id'] = Variable<int>(sessionId);
    map['student_id'] = Variable<int>(studentId);
    if (!nullToAbsent || studentExternalIdSnapshot != null) {
      map['student_external_id_snapshot'] =
          Variable<String>(studentExternalIdSnapshot);
    }
    map['last_name_snapshot'] = Variable<String>(lastNameSnapshot);
    map['first_name_snapshot'] = Variable<String>(firstNameSnapshot);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || markedAtUtc != null) {
      map['marked_at_utc'] = Variable<String>(markedAtUtc);
    }
    return map;
  }

  AttendancesCompanion toCompanion(bool nullToAbsent) {
    return AttendancesCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      studentId: Value(studentId),
      studentExternalIdSnapshot:
          studentExternalIdSnapshot == null && nullToAbsent
              ? const Value.absent()
              : Value(studentExternalIdSnapshot),
      lastNameSnapshot: Value(lastNameSnapshot),
      firstNameSnapshot: Value(firstNameSnapshot),
      status: Value(status),
      markedAtUtc: markedAtUtc == null && nullToAbsent
          ? const Value.absent()
          : Value(markedAtUtc),
    );
  }

  factory Attendance.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Attendance(
      id: serializer.fromJson<int>(json['id']),
      sessionId: serializer.fromJson<int>(json['sessionId']),
      studentId: serializer.fromJson<int>(json['studentId']),
      studentExternalIdSnapshot:
          serializer.fromJson<String?>(json['studentExternalIdSnapshot']),
      lastNameSnapshot: serializer.fromJson<String>(json['lastNameSnapshot']),
      firstNameSnapshot: serializer.fromJson<String>(json['firstNameSnapshot']),
      status: serializer.fromJson<String>(json['status']),
      markedAtUtc: serializer.fromJson<String?>(json['markedAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sessionId': serializer.toJson<int>(sessionId),
      'studentId': serializer.toJson<int>(studentId),
      'studentExternalIdSnapshot':
          serializer.toJson<String?>(studentExternalIdSnapshot),
      'lastNameSnapshot': serializer.toJson<String>(lastNameSnapshot),
      'firstNameSnapshot': serializer.toJson<String>(firstNameSnapshot),
      'status': serializer.toJson<String>(status),
      'markedAtUtc': serializer.toJson<String?>(markedAtUtc),
    };
  }

  Attendance copyWith(
          {int? id,
          int? sessionId,
          int? studentId,
          Value<String?> studentExternalIdSnapshot = const Value.absent(),
          String? lastNameSnapshot,
          String? firstNameSnapshot,
          String? status,
          Value<String?> markedAtUtc = const Value.absent()}) =>
      Attendance(
        id: id ?? this.id,
        sessionId: sessionId ?? this.sessionId,
        studentId: studentId ?? this.studentId,
        studentExternalIdSnapshot: studentExternalIdSnapshot.present
            ? studentExternalIdSnapshot.value
            : this.studentExternalIdSnapshot,
        lastNameSnapshot: lastNameSnapshot ?? this.lastNameSnapshot,
        firstNameSnapshot: firstNameSnapshot ?? this.firstNameSnapshot,
        status: status ?? this.status,
        markedAtUtc: markedAtUtc.present ? markedAtUtc.value : this.markedAtUtc,
      );
  Attendance copyWithCompanion(AttendancesCompanion data) {
    return Attendance(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      studentId: data.studentId.present ? data.studentId.value : this.studentId,
      studentExternalIdSnapshot: data.studentExternalIdSnapshot.present
          ? data.studentExternalIdSnapshot.value
          : this.studentExternalIdSnapshot,
      lastNameSnapshot: data.lastNameSnapshot.present
          ? data.lastNameSnapshot.value
          : this.lastNameSnapshot,
      firstNameSnapshot: data.firstNameSnapshot.present
          ? data.firstNameSnapshot.value
          : this.firstNameSnapshot,
      status: data.status.present ? data.status.value : this.status,
      markedAtUtc:
          data.markedAtUtc.present ? data.markedAtUtc.value : this.markedAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Attendance(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('studentId: $studentId, ')
          ..write('studentExternalIdSnapshot: $studentExternalIdSnapshot, ')
          ..write('lastNameSnapshot: $lastNameSnapshot, ')
          ..write('firstNameSnapshot: $firstNameSnapshot, ')
          ..write('status: $status, ')
          ..write('markedAtUtc: $markedAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      sessionId,
      studentId,
      studentExternalIdSnapshot,
      lastNameSnapshot,
      firstNameSnapshot,
      status,
      markedAtUtc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Attendance &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.studentId == this.studentId &&
          other.studentExternalIdSnapshot == this.studentExternalIdSnapshot &&
          other.lastNameSnapshot == this.lastNameSnapshot &&
          other.firstNameSnapshot == this.firstNameSnapshot &&
          other.status == this.status &&
          other.markedAtUtc == this.markedAtUtc);
}

class AttendancesCompanion extends UpdateCompanion<Attendance> {
  final Value<int> id;
  final Value<int> sessionId;
  final Value<int> studentId;
  final Value<String?> studentExternalIdSnapshot;
  final Value<String> lastNameSnapshot;
  final Value<String> firstNameSnapshot;
  final Value<String> status;
  final Value<String?> markedAtUtc;
  const AttendancesCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.studentId = const Value.absent(),
    this.studentExternalIdSnapshot = const Value.absent(),
    this.lastNameSnapshot = const Value.absent(),
    this.firstNameSnapshot = const Value.absent(),
    this.status = const Value.absent(),
    this.markedAtUtc = const Value.absent(),
  });
  AttendancesCompanion.insert({
    this.id = const Value.absent(),
    required int sessionId,
    required int studentId,
    this.studentExternalIdSnapshot = const Value.absent(),
    required String lastNameSnapshot,
    required String firstNameSnapshot,
    required String status,
    this.markedAtUtc = const Value.absent(),
  })  : sessionId = Value(sessionId),
        studentId = Value(studentId),
        lastNameSnapshot = Value(lastNameSnapshot),
        firstNameSnapshot = Value(firstNameSnapshot),
        status = Value(status);
  static Insertable<Attendance> custom({
    Expression<int>? id,
    Expression<int>? sessionId,
    Expression<int>? studentId,
    Expression<String>? studentExternalIdSnapshot,
    Expression<String>? lastNameSnapshot,
    Expression<String>? firstNameSnapshot,
    Expression<String>? status,
    Expression<String>? markedAtUtc,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (studentId != null) 'student_id': studentId,
      if (studentExternalIdSnapshot != null)
        'student_external_id_snapshot': studentExternalIdSnapshot,
      if (lastNameSnapshot != null) 'last_name_snapshot': lastNameSnapshot,
      if (firstNameSnapshot != null) 'first_name_snapshot': firstNameSnapshot,
      if (status != null) 'status': status,
      if (markedAtUtc != null) 'marked_at_utc': markedAtUtc,
    });
  }

  AttendancesCompanion copyWith(
      {Value<int>? id,
      Value<int>? sessionId,
      Value<int>? studentId,
      Value<String?>? studentExternalIdSnapshot,
      Value<String>? lastNameSnapshot,
      Value<String>? firstNameSnapshot,
      Value<String>? status,
      Value<String?>? markedAtUtc}) {
    return AttendancesCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      studentId: studentId ?? this.studentId,
      studentExternalIdSnapshot:
          studentExternalIdSnapshot ?? this.studentExternalIdSnapshot,
      lastNameSnapshot: lastNameSnapshot ?? this.lastNameSnapshot,
      firstNameSnapshot: firstNameSnapshot ?? this.firstNameSnapshot,
      status: status ?? this.status,
      markedAtUtc: markedAtUtc ?? this.markedAtUtc,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<int>(sessionId.value);
    }
    if (studentId.present) {
      map['student_id'] = Variable<int>(studentId.value);
    }
    if (studentExternalIdSnapshot.present) {
      map['student_external_id_snapshot'] =
          Variable<String>(studentExternalIdSnapshot.value);
    }
    if (lastNameSnapshot.present) {
      map['last_name_snapshot'] = Variable<String>(lastNameSnapshot.value);
    }
    if (firstNameSnapshot.present) {
      map['first_name_snapshot'] = Variable<String>(firstNameSnapshot.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (markedAtUtc.present) {
      map['marked_at_utc'] = Variable<String>(markedAtUtc.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AttendancesCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('studentId: $studentId, ')
          ..write('studentExternalIdSnapshot: $studentExternalIdSnapshot, ')
          ..write('lastNameSnapshot: $lastNameSnapshot, ')
          ..write('firstNameSnapshot: $firstNameSnapshot, ')
          ..write('status: $status, ')
          ..write('markedAtUtc: $markedAtUtc')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ClassesTable classes = $ClassesTable(this);
  late final $StudentsTable students = $StudentsTable(this);
  late final $AttendanceSessionsTable attendanceSessions =
      $AttendanceSessionsTable(this);
  late final $AttendancesTable attendances = $AttendancesTable(this);
  late final Index uqClassesActiveNameKey = Index('uq_classes_active_name_key',
      'CREATE UNIQUE INDEX uq_classes_active_name_key ON Classes (name_key) WHERE archived_at_utc IS NULL');
  late final Index uqStudentsClassExternalId = Index(
      'uq_students_class_external_id',
      'CREATE UNIQUE INDEX uq_students_class_external_id ON Students (class_id, external_id) WHERE external_id IS NOT NULL');
  late final Index idxStudentsClassName = Index('idx_students_class_name',
      'CREATE INDEX idx_students_class_name ON Students (class_id, last_name, first_name)');
  late final Index uqAttendanceSessionsOneOpenPerClass = Index(
      'uq_attendance_sessions_one_open_per_class',
      'CREATE UNIQUE INDEX uq_attendance_sessions_one_open_per_class ON AttendanceSessions (class_id) WHERE status = \'open\'');
  late final Index idxAttendanceSessionsClassDate = Index(
      'idx_attendance_sessions_class_date',
      'CREATE INDEX idx_attendance_sessions_class_date ON AttendanceSessions (class_id, session_date)');
  late final Index idxAttendancesSession = Index('idx_attendances_session',
      'CREATE INDEX idx_attendances_session ON Attendances (session_id)');
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        classes,
        students,
        attendanceSessions,
        attendances,
        uqClassesActiveNameKey,
        uqStudentsClassExternalId,
        idxStudentsClassName,
        uqAttendanceSessionsOneOpenPerClass,
        idxAttendanceSessionsClassDate,
        idxAttendancesSession
      ];
}

typedef $$ClassesTableCreateCompanionBuilder = ClassesCompanion Function({
  Value<int> id,
  required String name,
  required String nameKey,
  Value<String?> description,
  required String createdAtUtc,
  Value<String?> archivedAtUtc,
});
typedef $$ClassesTableUpdateCompanionBuilder = ClassesCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> nameKey,
  Value<String?> description,
  Value<String> createdAtUtc,
  Value<String?> archivedAtUtc,
});

class $$ClassesTableFilterComposer
    extends Composer<_$AppDatabase, $ClassesTable> {
  $$ClassesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get nameKey => $composableBuilder(
      column: $table.nameKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdAtUtc => $composableBuilder(
      column: $table.createdAtUtc, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get archivedAtUtc => $composableBuilder(
      column: $table.archivedAtUtc, builder: (column) => ColumnFilters(column));
}

class $$ClassesTableOrderingComposer
    extends Composer<_$AppDatabase, $ClassesTable> {
  $$ClassesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get nameKey => $composableBuilder(
      column: $table.nameKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdAtUtc => $composableBuilder(
      column: $table.createdAtUtc,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get archivedAtUtc => $composableBuilder(
      column: $table.archivedAtUtc,
      builder: (column) => ColumnOrderings(column));
}

class $$ClassesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ClassesTable> {
  $$ClassesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get nameKey =>
      $composableBuilder(column: $table.nameKey, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get createdAtUtc => $composableBuilder(
      column: $table.createdAtUtc, builder: (column) => column);

  GeneratedColumn<String> get archivedAtUtc => $composableBuilder(
      column: $table.archivedAtUtc, builder: (column) => column);
}

class $$ClassesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ClassesTable,
    ClassesData,
    $$ClassesTableFilterComposer,
    $$ClassesTableOrderingComposer,
    $$ClassesTableAnnotationComposer,
    $$ClassesTableCreateCompanionBuilder,
    $$ClassesTableUpdateCompanionBuilder,
    (ClassesData, BaseReferences<_$AppDatabase, $ClassesTable, ClassesData>),
    ClassesData,
    PrefetchHooks Function()> {
  $$ClassesTableTableManager(_$AppDatabase db, $ClassesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ClassesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ClassesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ClassesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> nameKey = const Value.absent(),
            Value<String?> description = const Value.absent(),
            Value<String> createdAtUtc = const Value.absent(),
            Value<String?> archivedAtUtc = const Value.absent(),
          }) =>
              ClassesCompanion(
            id: id,
            name: name,
            nameKey: nameKey,
            description: description,
            createdAtUtc: createdAtUtc,
            archivedAtUtc: archivedAtUtc,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String name,
            required String nameKey,
            Value<String?> description = const Value.absent(),
            required String createdAtUtc,
            Value<String?> archivedAtUtc = const Value.absent(),
          }) =>
              ClassesCompanion.insert(
            id: id,
            name: name,
            nameKey: nameKey,
            description: description,
            createdAtUtc: createdAtUtc,
            archivedAtUtc: archivedAtUtc,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ClassesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ClassesTable,
    ClassesData,
    $$ClassesTableFilterComposer,
    $$ClassesTableOrderingComposer,
    $$ClassesTableAnnotationComposer,
    $$ClassesTableCreateCompanionBuilder,
    $$ClassesTableUpdateCompanionBuilder,
    (ClassesData, BaseReferences<_$AppDatabase, $ClassesTable, ClassesData>),
    ClassesData,
    PrefetchHooks Function()>;
typedef $$StudentsTableCreateCompanionBuilder = StudentsCompanion Function({
  Value<int> id,
  required int classId,
  Value<String?> externalId,
  required String lastName,
  required String firstName,
  required String createdAtUtc,
  Value<String?> archivedAtUtc,
});
typedef $$StudentsTableUpdateCompanionBuilder = StudentsCompanion Function({
  Value<int> id,
  Value<int> classId,
  Value<String?> externalId,
  Value<String> lastName,
  Value<String> firstName,
  Value<String> createdAtUtc,
  Value<String?> archivedAtUtc,
});

class $$StudentsTableFilterComposer
    extends Composer<_$AppDatabase, $StudentsTable> {
  $$StudentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get classId => $composableBuilder(
      column: $table.classId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get externalId => $composableBuilder(
      column: $table.externalId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lastName => $composableBuilder(
      column: $table.lastName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get firstName => $composableBuilder(
      column: $table.firstName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdAtUtc => $composableBuilder(
      column: $table.createdAtUtc, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get archivedAtUtc => $composableBuilder(
      column: $table.archivedAtUtc, builder: (column) => ColumnFilters(column));
}

class $$StudentsTableOrderingComposer
    extends Composer<_$AppDatabase, $StudentsTable> {
  $$StudentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get classId => $composableBuilder(
      column: $table.classId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get externalId => $composableBuilder(
      column: $table.externalId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lastName => $composableBuilder(
      column: $table.lastName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get firstName => $composableBuilder(
      column: $table.firstName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdAtUtc => $composableBuilder(
      column: $table.createdAtUtc,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get archivedAtUtc => $composableBuilder(
      column: $table.archivedAtUtc,
      builder: (column) => ColumnOrderings(column));
}

class $$StudentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $StudentsTable> {
  $$StudentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get classId =>
      $composableBuilder(column: $table.classId, builder: (column) => column);

  GeneratedColumn<String> get externalId => $composableBuilder(
      column: $table.externalId, builder: (column) => column);

  GeneratedColumn<String> get lastName =>
      $composableBuilder(column: $table.lastName, builder: (column) => column);

  GeneratedColumn<String> get firstName =>
      $composableBuilder(column: $table.firstName, builder: (column) => column);

  GeneratedColumn<String> get createdAtUtc => $composableBuilder(
      column: $table.createdAtUtc, builder: (column) => column);

  GeneratedColumn<String> get archivedAtUtc => $composableBuilder(
      column: $table.archivedAtUtc, builder: (column) => column);
}

class $$StudentsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $StudentsTable,
    Student,
    $$StudentsTableFilterComposer,
    $$StudentsTableOrderingComposer,
    $$StudentsTableAnnotationComposer,
    $$StudentsTableCreateCompanionBuilder,
    $$StudentsTableUpdateCompanionBuilder,
    (Student, BaseReferences<_$AppDatabase, $StudentsTable, Student>),
    Student,
    PrefetchHooks Function()> {
  $$StudentsTableTableManager(_$AppDatabase db, $StudentsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StudentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StudentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StudentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> classId = const Value.absent(),
            Value<String?> externalId = const Value.absent(),
            Value<String> lastName = const Value.absent(),
            Value<String> firstName = const Value.absent(),
            Value<String> createdAtUtc = const Value.absent(),
            Value<String?> archivedAtUtc = const Value.absent(),
          }) =>
              StudentsCompanion(
            id: id,
            classId: classId,
            externalId: externalId,
            lastName: lastName,
            firstName: firstName,
            createdAtUtc: createdAtUtc,
            archivedAtUtc: archivedAtUtc,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int classId,
            Value<String?> externalId = const Value.absent(),
            required String lastName,
            required String firstName,
            required String createdAtUtc,
            Value<String?> archivedAtUtc = const Value.absent(),
          }) =>
              StudentsCompanion.insert(
            id: id,
            classId: classId,
            externalId: externalId,
            lastName: lastName,
            firstName: firstName,
            createdAtUtc: createdAtUtc,
            archivedAtUtc: archivedAtUtc,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$StudentsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $StudentsTable,
    Student,
    $$StudentsTableFilterComposer,
    $$StudentsTableOrderingComposer,
    $$StudentsTableAnnotationComposer,
    $$StudentsTableCreateCompanionBuilder,
    $$StudentsTableUpdateCompanionBuilder,
    (Student, BaseReferences<_$AppDatabase, $StudentsTable, Student>),
    Student,
    PrefetchHooks Function()>;
typedef $$AttendanceSessionsTableCreateCompanionBuilder
    = AttendanceSessionsCompanion Function({
  Value<int> id,
  required int classId,
  required String classNameSnapshot,
  required String sessionDate,
  required String startedAtUtc,
  Value<String?> closedAtUtc,
  required String status,
});
typedef $$AttendanceSessionsTableUpdateCompanionBuilder
    = AttendanceSessionsCompanion Function({
  Value<int> id,
  Value<int> classId,
  Value<String> classNameSnapshot,
  Value<String> sessionDate,
  Value<String> startedAtUtc,
  Value<String?> closedAtUtc,
  Value<String> status,
});

class $$AttendanceSessionsTableFilterComposer
    extends Composer<_$AppDatabase, $AttendanceSessionsTable> {
  $$AttendanceSessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get classId => $composableBuilder(
      column: $table.classId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get classNameSnapshot => $composableBuilder(
      column: $table.classNameSnapshot,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sessionDate => $composableBuilder(
      column: $table.sessionDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get startedAtUtc => $composableBuilder(
      column: $table.startedAtUtc, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get closedAtUtc => $composableBuilder(
      column: $table.closedAtUtc, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));
}

class $$AttendanceSessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $AttendanceSessionsTable> {
  $$AttendanceSessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get classId => $composableBuilder(
      column: $table.classId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get classNameSnapshot => $composableBuilder(
      column: $table.classNameSnapshot,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sessionDate => $composableBuilder(
      column: $table.sessionDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get startedAtUtc => $composableBuilder(
      column: $table.startedAtUtc,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get closedAtUtc => $composableBuilder(
      column: $table.closedAtUtc, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));
}

class $$AttendanceSessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AttendanceSessionsTable> {
  $$AttendanceSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get classId =>
      $composableBuilder(column: $table.classId, builder: (column) => column);

  GeneratedColumn<String> get classNameSnapshot => $composableBuilder(
      column: $table.classNameSnapshot, builder: (column) => column);

  GeneratedColumn<String> get sessionDate => $composableBuilder(
      column: $table.sessionDate, builder: (column) => column);

  GeneratedColumn<String> get startedAtUtc => $composableBuilder(
      column: $table.startedAtUtc, builder: (column) => column);

  GeneratedColumn<String> get closedAtUtc => $composableBuilder(
      column: $table.closedAtUtc, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);
}

class $$AttendanceSessionsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $AttendanceSessionsTable,
    AttendanceSession,
    $$AttendanceSessionsTableFilterComposer,
    $$AttendanceSessionsTableOrderingComposer,
    $$AttendanceSessionsTableAnnotationComposer,
    $$AttendanceSessionsTableCreateCompanionBuilder,
    $$AttendanceSessionsTableUpdateCompanionBuilder,
    (
      AttendanceSession,
      BaseReferences<_$AppDatabase, $AttendanceSessionsTable, AttendanceSession>
    ),
    AttendanceSession,
    PrefetchHooks Function()> {
  $$AttendanceSessionsTableTableManager(
      _$AppDatabase db, $AttendanceSessionsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AttendanceSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AttendanceSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AttendanceSessionsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> classId = const Value.absent(),
            Value<String> classNameSnapshot = const Value.absent(),
            Value<String> sessionDate = const Value.absent(),
            Value<String> startedAtUtc = const Value.absent(),
            Value<String?> closedAtUtc = const Value.absent(),
            Value<String> status = const Value.absent(),
          }) =>
              AttendanceSessionsCompanion(
            id: id,
            classId: classId,
            classNameSnapshot: classNameSnapshot,
            sessionDate: sessionDate,
            startedAtUtc: startedAtUtc,
            closedAtUtc: closedAtUtc,
            status: status,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int classId,
            required String classNameSnapshot,
            required String sessionDate,
            required String startedAtUtc,
            Value<String?> closedAtUtc = const Value.absent(),
            required String status,
          }) =>
              AttendanceSessionsCompanion.insert(
            id: id,
            classId: classId,
            classNameSnapshot: classNameSnapshot,
            sessionDate: sessionDate,
            startedAtUtc: startedAtUtc,
            closedAtUtc: closedAtUtc,
            status: status,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$AttendanceSessionsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $AttendanceSessionsTable,
    AttendanceSession,
    $$AttendanceSessionsTableFilterComposer,
    $$AttendanceSessionsTableOrderingComposer,
    $$AttendanceSessionsTableAnnotationComposer,
    $$AttendanceSessionsTableCreateCompanionBuilder,
    $$AttendanceSessionsTableUpdateCompanionBuilder,
    (
      AttendanceSession,
      BaseReferences<_$AppDatabase, $AttendanceSessionsTable, AttendanceSession>
    ),
    AttendanceSession,
    PrefetchHooks Function()>;
typedef $$AttendancesTableCreateCompanionBuilder = AttendancesCompanion
    Function({
  Value<int> id,
  required int sessionId,
  required int studentId,
  Value<String?> studentExternalIdSnapshot,
  required String lastNameSnapshot,
  required String firstNameSnapshot,
  required String status,
  Value<String?> markedAtUtc,
});
typedef $$AttendancesTableUpdateCompanionBuilder = AttendancesCompanion
    Function({
  Value<int> id,
  Value<int> sessionId,
  Value<int> studentId,
  Value<String?> studentExternalIdSnapshot,
  Value<String> lastNameSnapshot,
  Value<String> firstNameSnapshot,
  Value<String> status,
  Value<String?> markedAtUtc,
});

class $$AttendancesTableFilterComposer
    extends Composer<_$AppDatabase, $AttendancesTable> {
  $$AttendancesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sessionId => $composableBuilder(
      column: $table.sessionId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get studentId => $composableBuilder(
      column: $table.studentId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get studentExternalIdSnapshot => $composableBuilder(
      column: $table.studentExternalIdSnapshot,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lastNameSnapshot => $composableBuilder(
      column: $table.lastNameSnapshot,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get firstNameSnapshot => $composableBuilder(
      column: $table.firstNameSnapshot,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get markedAtUtc => $composableBuilder(
      column: $table.markedAtUtc, builder: (column) => ColumnFilters(column));
}

class $$AttendancesTableOrderingComposer
    extends Composer<_$AppDatabase, $AttendancesTable> {
  $$AttendancesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sessionId => $composableBuilder(
      column: $table.sessionId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get studentId => $composableBuilder(
      column: $table.studentId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get studentExternalIdSnapshot => $composableBuilder(
      column: $table.studentExternalIdSnapshot,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lastNameSnapshot => $composableBuilder(
      column: $table.lastNameSnapshot,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get firstNameSnapshot => $composableBuilder(
      column: $table.firstNameSnapshot,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get markedAtUtc => $composableBuilder(
      column: $table.markedAtUtc, builder: (column) => ColumnOrderings(column));
}

class $$AttendancesTableAnnotationComposer
    extends Composer<_$AppDatabase, $AttendancesTable> {
  $$AttendancesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<int> get studentId =>
      $composableBuilder(column: $table.studentId, builder: (column) => column);

  GeneratedColumn<String> get studentExternalIdSnapshot => $composableBuilder(
      column: $table.studentExternalIdSnapshot, builder: (column) => column);

  GeneratedColumn<String> get lastNameSnapshot => $composableBuilder(
      column: $table.lastNameSnapshot, builder: (column) => column);

  GeneratedColumn<String> get firstNameSnapshot => $composableBuilder(
      column: $table.firstNameSnapshot, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get markedAtUtc => $composableBuilder(
      column: $table.markedAtUtc, builder: (column) => column);
}

class $$AttendancesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $AttendancesTable,
    Attendance,
    $$AttendancesTableFilterComposer,
    $$AttendancesTableOrderingComposer,
    $$AttendancesTableAnnotationComposer,
    $$AttendancesTableCreateCompanionBuilder,
    $$AttendancesTableUpdateCompanionBuilder,
    (Attendance, BaseReferences<_$AppDatabase, $AttendancesTable, Attendance>),
    Attendance,
    PrefetchHooks Function()> {
  $$AttendancesTableTableManager(_$AppDatabase db, $AttendancesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AttendancesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AttendancesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AttendancesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> sessionId = const Value.absent(),
            Value<int> studentId = const Value.absent(),
            Value<String?> studentExternalIdSnapshot = const Value.absent(),
            Value<String> lastNameSnapshot = const Value.absent(),
            Value<String> firstNameSnapshot = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String?> markedAtUtc = const Value.absent(),
          }) =>
              AttendancesCompanion(
            id: id,
            sessionId: sessionId,
            studentId: studentId,
            studentExternalIdSnapshot: studentExternalIdSnapshot,
            lastNameSnapshot: lastNameSnapshot,
            firstNameSnapshot: firstNameSnapshot,
            status: status,
            markedAtUtc: markedAtUtc,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int sessionId,
            required int studentId,
            Value<String?> studentExternalIdSnapshot = const Value.absent(),
            required String lastNameSnapshot,
            required String firstNameSnapshot,
            required String status,
            Value<String?> markedAtUtc = const Value.absent(),
          }) =>
              AttendancesCompanion.insert(
            id: id,
            sessionId: sessionId,
            studentId: studentId,
            studentExternalIdSnapshot: studentExternalIdSnapshot,
            lastNameSnapshot: lastNameSnapshot,
            firstNameSnapshot: firstNameSnapshot,
            status: status,
            markedAtUtc: markedAtUtc,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$AttendancesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $AttendancesTable,
    Attendance,
    $$AttendancesTableFilterComposer,
    $$AttendancesTableOrderingComposer,
    $$AttendancesTableAnnotationComposer,
    $$AttendancesTableCreateCompanionBuilder,
    $$AttendancesTableUpdateCompanionBuilder,
    (Attendance, BaseReferences<_$AppDatabase, $AttendancesTable, Attendance>),
    Attendance,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ClassesTableTableManager get classes =>
      $$ClassesTableTableManager(_db, _db.classes);
  $$StudentsTableTableManager get students =>
      $$StudentsTableTableManager(_db, _db.students);
  $$AttendanceSessionsTableTableManager get attendanceSessions =>
      $$AttendanceSessionsTableTableManager(_db, _db.attendanceSessions);
  $$AttendancesTableTableManager get attendances =>
      $$AttendancesTableTableManager(_db, _db.attendances);
}
