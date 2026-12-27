import 'package:postgres/postgres.dart';
import 'package:server/src/auth/session_row.dart';
import 'package:server/src/db/database.dart';
import 'package:shared/resource_id.dart';
import 'package:shared/time.dart';

class SessionsDAO(final Database database, {final Now _now = DateTime.now}) {
  Future<SessionRow> create({required String tokenHash}) async {
    final session = SessionRow(
      id: ResourceId.generate(),
      nonce: ResourceId.generate(),
      tokenHash: tokenHash,
    );
    await database.execute(
      Sql.named('''
INSERT INTO sessions (id, token_hash, nonce, user_id, created_at, updated_at)
VALUES (@id:uuid, @token_hash:text, @nonce:text, @user_id:uuid, @now:timestamp, @now:timestamp)
'''),
      parameters: {...session.toMap(), 'now': _now()},
    );
    return session;
  }

  Future<SessionRow?> fetch(String id) async {
    final rows = await database.execute(
      Sql.named('''
SELECT *
FROM sessions
WHERE id = @id:uuid
'''),
      parameters: {'id': id},
    );
    if (rows.isEmpty) return null;
    return SessionRow.fromRow(rows.single);
  }

  Future<SessionRow?> fetchByTokenHash(String tokenHash) async {
    final rows = await database.execute(
      Sql.named('''
SELECT *
FROM sessions
WHERE token_hash = @token_hash:text
'''),
      parameters: {'token_hash': tokenHash},
    );
    if (rows.isEmpty) return null;
    return SessionRow.fromRow(rows.single);
  }

  Future<SessionRow?> fetchByNonce(String nonce) async {
    final rows = await database.execute(
      Sql.named('''
SELECT *
FROM sessions
WHERE nonce = @nonce:text
'''),
      parameters: {'nonce': nonce},
    );
    if (rows.isEmpty) return null;
    return SessionRow.fromRow(rows.single);
  }

  Future<List<SessionRow>> fetchByUserId(String userId) async {
    final rows = await database.execute(
      Sql.named('''
SELECT *
FROM sessions
WHERE user_id = @user_id:uuid
ORDER BY created_at
'''),
      parameters: {'user_id': userId},
    );
    return rows.map(SessionRow.fromRow).toList();
  }

  Future<SessionRow?> linkUserByNonce({required String nonce, required String userId}) async {
    final rows = await database.execute(
      Sql.named('''
UPDATE sessions
SET user_id = @user_id:uuid, nonce = NULL, updated_at = @now:timestamp
WHERE nonce = @nonce:text
RETURNING *
'''),
      parameters: {'nonce': nonce, 'user_id': userId, 'now': _now()},
    );
    if (rows.isEmpty) return null;
    return SessionRow.fromRow(rows.single);
  }

  Future<void> deletePendingOlderThan(Duration maxAge) async {
    await database.execute(
      Sql.named('''
DELETE FROM sessions
WHERE user_id IS NULL
  AND created_at < @cutoff:timestamp
'''),
      parameters: {'cutoff': _now().subtract(maxAge)},
    );
  }

  Future<bool> delete({required String id, required String userId}) async {
    final rows = await database.execute(
      Sql.named('''
DELETE FROM sessions
WHERE id = @id:uuid AND user_id = @user_id:uuid
RETURNING id
'''),
      parameters: {'id': id, 'user_id': userId},
    );
    return rows.isNotEmpty;
  }
}
