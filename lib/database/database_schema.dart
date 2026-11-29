class DatabaseColumnContract {
  const DatabaseColumnContract({
    required this.name,
    required this.type,
    this.nullable = true,
    this.defaultValue,
    this.primaryKeyPosition = 0,
  });

  final String name;
  final String type;
  final bool nullable;
  final String? defaultValue;
  final int primaryKeyPosition;
}

class DatabaseForeignKeyContract {
  const DatabaseForeignKeyContract({
    required this.fromColumn,
    required this.targetTable,
    required this.targetColumn,
    required this.onDelete,
  });

  final String fromColumn;
  final String targetTable;
  final String targetColumn;
  final String onDelete;
}

class DatabaseTableContract {
  const DatabaseTableContract({
    required this.columns,
    this.foreignKeys = const [],
    this.checkExpressions = const [],
  });

  final List<DatabaseColumnContract> columns;
  final List<DatabaseForeignKeyContract> foreignKeys;
  final List<String> checkExpressions;
}

class DatabaseSchemaContract {
  const DatabaseSchemaContract({required this.tables, required this.indexes});

  final Map<String, DatabaseTableContract> tables;
  final Map<String, List<String>> indexes;

  static DatabaseSchemaContract forVersion(int version) {
    if (version != 1 && version != 2) {
      throw StateError('Unsupported database schema version: $version');
    }

    final reservationsColumns = <DatabaseColumnContract>[
      const DatabaseColumnContract(
        name: 'id',
        type: 'INTEGER',
        nullable: false,
        primaryKeyPosition: 1,
      ),
      const DatabaseColumnContract(
        name: 'guest_id',
        type: 'INTEGER',
        nullable: false,
      ),
      const DatabaseColumnContract(
        name: 'guest_count',
        type: 'INTEGER',
        nullable: false,
      ),
      const DatabaseColumnContract(
        name: 'check_in_date',
        type: 'TEXT',
        nullable: false,
      ),
      const DatabaseColumnContract(
        name: 'check_out_date',
        type: 'TEXT',
        nullable: false,
      ),
      const DatabaseColumnContract(
        name: 'total_grosze',
        type: 'INTEGER',
        nullable: false,
        defaultValue: '0',
      ),
    ];
    if (version >= 2) {
      reservationsColumns.add(
        const DatabaseColumnContract(name: 'notes', type: 'TEXT'),
      );
    }

    return DatabaseSchemaContract(
      tables: {
        'rooms': const DatabaseTableContract(
          columns: [
            DatabaseColumnContract(
              name: 'id',
              type: 'INTEGER',
              nullable: false,
              primaryKeyPosition: 1,
            ),
            DatabaseColumnContract(
              name: 'room_number',
              type: 'TEXT',
              nullable: false,
            ),
            DatabaseColumnContract(
              name: 'capacity',
              type: 'INTEGER',
              nullable: false,
            ),
            DatabaseColumnContract(
              name: 'extra_bed',
              type: 'INTEGER',
              nullable: false,
              defaultValue: '0',
            ),
          ],
          checkExpressions: ['extra_bed in (0,1)'],
        ),
        'guests': const DatabaseTableContract(
          columns: [
            DatabaseColumnContract(
              name: 'id',
              type: 'INTEGER',
              nullable: false,
              primaryKeyPosition: 1,
            ),
            DatabaseColumnContract(
              name: 'guest_name',
              type: 'TEXT',
              nullable: false,
            ),
            DatabaseColumnContract(
              name: 'guest_surname',
              type: 'TEXT',
              nullable: false,
            ),
            DatabaseColumnContract(name: 'email', type: 'TEXT'),
            DatabaseColumnContract(name: 'phone_number', type: 'TEXT'),
          ],
        ),
        'reservations': DatabaseTableContract(
          columns: reservationsColumns,
          foreignKeys: const [
            DatabaseForeignKeyContract(
              fromColumn: 'guest_id',
              targetTable: 'guests',
              targetColumn: 'id',
              onDelete: 'RESTRICT',
            ),
          ],
          checkExpressions: const [
            'guest_count>0',
            'check_in_date<check_out_date',
            'total_grosze>=0',
          ],
        ),
        'pricing_settings': const DatabaseTableContract(
          columns: [
            DatabaseColumnContract(
              name: 'id',
              type: 'INTEGER',
              nullable: false,
              primaryKeyPosition: 1,
            ),
            DatabaseColumnContract(
              name: 'capacity_two_grosze',
              type: 'INTEGER',
              nullable: false,
            ),
            DatabaseColumnContract(
              name: 'capacity_four_grosze',
              type: 'INTEGER',
              nullable: false,
            ),
            DatabaseColumnContract(
              name: 'extra_bed_grosze',
              type: 'INTEGER',
              nullable: false,
            ),
          ],
          checkExpressions: [
            'capacity_two_grosze>0',
            'capacity_four_grosze>0',
            'extra_bed_grosze>=0',
          ],
        ),
        'reservation_rooms': const DatabaseTableContract(
          columns: [
            DatabaseColumnContract(
              name: 'reservation_id',
              type: 'INTEGER',
              nullable: false,
              primaryKeyPosition: 1,
            ),
            DatabaseColumnContract(
              name: 'room_id',
              type: 'INTEGER',
              nullable: false,
              primaryKeyPosition: 2,
            ),
            DatabaseColumnContract(
              name: 'bed_configuration',
              type: 'TEXT',
              nullable: false,
            ),
            DatabaseColumnContract(
              name: 'extraBed',
              type: 'INTEGER',
              nullable: false,
              defaultValue: '0',
            ),
          ],
          foreignKeys: [
            DatabaseForeignKeyContract(
              fromColumn: 'reservation_id',
              targetTable: 'reservations',
              targetColumn: 'id',
              onDelete: 'CASCADE',
            ),
            DatabaseForeignKeyContract(
              fromColumn: 'room_id',
              targetTable: 'rooms',
              targetColumn: 'id',
              onDelete: 'RESTRICT',
            ),
          ],
          checkExpressions: ['extrabed in (0,1)'],
        ),
        'search_index_metadata': const DatabaseTableContract(
          columns: [
            DatabaseColumnContract(
              name: 'key',
              type: 'TEXT',
              primaryKeyPosition: 1,
            ),
            DatabaseColumnContract(
              name: 'value',
              type: 'TEXT',
              nullable: false,
            ),
          ],
        ),
        'guest_search': const DatabaseTableContract(columns: []),
        'reservation_search': const DatabaseTableContract(columns: []),
      },
      indexes: const {
        'idx_reservations_dates': ['check_in_date', 'check_out_date'],
        'idx_reservation_rooms_room': ['room_id', 'reservation_id'],
        'idx_guests_email': ['email'],
        'idx_guests_phone': ['phone_number'],
      },
    );
  }
}
