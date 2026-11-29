import 'package:sqlite3/sqlite3.dart';

import 'database_schema.dart';

class DatabaseValidationException implements Exception {
  DatabaseValidationException(this.version, this.errors);

  final int version;
  final List<String> errors;

  @override
  String toString() {
    return 'Database schema validation failed for V$version:\n'
        '${errors.map((error) => '- $error').join('\n')}';
  }
}

class DatabaseValidator {
  static void validate(Database database, {required int version}) {
    final contract = DatabaseSchemaContract.forVersion(version);
    final errors = <String>[];

    for (final entry in contract.tables.entries) {
      _validateTable(database, entry.key, entry.value, version, errors);
    }

    for (final entry in contract.indexes.entries) {
      _validateIndex(database, entry.key, entry.value, errors);
    }

    if (errors.isNotEmpty) {
      throw DatabaseValidationException(version, errors);
    }
  }

  static void _validateTable(
    Database database,
    String tableName,
    DatabaseTableContract contract,
    int version,
    List<String> errors,
  ) {
    final tableRows = database.select(
      "SELECT type, sql FROM sqlite_master WHERE name = ?",
      [tableName],
    );
    if (tableRows.isEmpty) {
      errors.add("Required table '$tableName' is missing.");
      return;
    }

    final tableType = tableRows.first['type'] as String?;
    if (tableType != 'table') {
      errors.add(
        "Required table '$tableName' has unexpected sqlite type '$tableType'.",
      );
      return;
    }

    if (tableName == 'guest_search' || tableName == 'reservation_search') {
      final sql = (tableRows.first['sql'] as String? ?? '').toLowerCase();
      if (!sql.contains('fts5')) {
        errors.add("Virtual table '$tableName' is not an FTS5 table.");
      }
      return;
    }

    final pragmaColumns = database.select('PRAGMA table_info("$tableName")');
    final columnsByName = <String, Row>{
      for (final column in pragmaColumns)
        (column['name'] as String).toLowerCase(): column,
    };

    for (final column in contract.columns) {
      final actual = columnsByName[column.name.toLowerCase()];
      if (actual == null) {
        errors.add("Required column '$tableName.${column.name}' is missing.");
        continue;
      }

      final actualType = (actual['type'] as String).trim().toUpperCase();
      if (actualType != column.type.toUpperCase()) {
        errors.add(
          "Column '$tableName.${column.name}' has type '$actualType'; "
          "expected '${column.type}'.",
        );
      }

      if (!column.nullable &&
          column.primaryKeyPosition == 0 &&
          (actual['notnull'] as int) != 1) {
        errors.add("Column '$tableName.${column.name}' must be NOT NULL.");
      }

      if (column.primaryKeyPosition != 0 &&
          (actual['pk'] as int) != column.primaryKeyPosition) {
        errors.add(
          "Column '$tableName.${column.name}' has primary-key position "
          "${actual['pk']}; expected ${column.primaryKeyPosition}.",
        );
      }

      if (column.defaultValue != null) {
        final actualDefault = _normalizeDefault(actual['dflt_value']);
        if (actualDefault != column.defaultValue) {
          errors.add(
            "Column '$tableName.${column.name}' has default "
            "'${actualDefault ?? 'none'}'; expected '${column.defaultValue}'.",
          );
        }
      }
    }

    final createSqlRow = tableRows.first['sql'];
    final createSql = createSqlRow is String ? _normalizeSql(createSqlRow) : '';
    for (final checkExpression in contract.checkExpressions) {
      final normalizedCheck = _normalizeSql(checkExpression);
      if (!createSql.contains(normalizedCheck)) {
        errors.add(
          "Table '$tableName' is missing constraint '$checkExpression'.",
        );
      }
    }

    final foreignKeys = database.select(
      'PRAGMA foreign_key_list("$tableName")',
    );
    for (final expected in contract.foreignKeys) {
      final actual = foreignKeys.where((row) {
        return (row['from'] as String).toLowerCase() ==
                expected.fromColumn.toLowerCase() &&
            (row['table'] as String).toLowerCase() ==
                expected.targetTable.toLowerCase() &&
            (row['to'] as String).toLowerCase() ==
                expected.targetColumn.toLowerCase();
      }).toList();
      if (actual.isEmpty) {
        errors.add(
          "Foreign key '$tableName.${expected.fromColumn}' -> "
          "'${expected.targetTable}.${expected.targetColumn}' is missing.",
        );
        continue;
      }
      final onDelete = (actual.first['on_delete'] as String).toUpperCase();
      if (onDelete != expected.onDelete.toUpperCase()) {
        errors.add(
          "Foreign key '$tableName.${expected.fromColumn}' has ON DELETE "
          "'$onDelete'; expected '${expected.onDelete}'.",
        );
      }
    }
  }

  static void _validateIndex(
    Database database,
    String indexName,
    List<String> expectedColumns,
    List<String> errors,
  ) {
    final indexRows = database.select(
      "SELECT type FROM sqlite_master WHERE type = 'index' AND name = ?",
      [indexName],
    );
    if (indexRows.isEmpty) {
      errors.add("Required index '$indexName' is missing.");
      return;
    }
    final actualColumns = database
        .select('PRAGMA index_info("$indexName")')
        .map((row) => (row['name'] as String).toLowerCase())
        .toList();
    final normalizedExpected = expectedColumns
        .map((column) => column.toLowerCase())
        .toList();
    if (!_listEquals(actualColumns, normalizedExpected)) {
      errors.add(
        "Index '$indexName' has columns $actualColumns; "
        "expected $normalizedExpected.",
      );
    }
  }

  static String? _normalizeDefault(Object? value) {
    if (value == null) {
      return null;
    }
    var result = value.toString().trim().toLowerCase();
    if ((result.startsWith("'") && result.endsWith("'")) ||
        (result.startsWith('"') && result.endsWith('"'))) {
      result = result.substring(1, result.length - 1);
    }
    return result;
  }

  static String _normalizeSql(String sql) {
    return sql
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll('`', '')
        .replaceAll('"', '')
        .replaceAll('[', '')
        .replaceAll(']', '');
  }

  static bool _listEquals(List<String> left, List<String> right) {
    if (left.length != right.length) {
      return false;
    }
    for (var index = 0; index < left.length; index++) {
      if (left[index] != right[index]) {
        return false;
      }
    }
    return true;
  }
}
