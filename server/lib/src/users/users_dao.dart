import 'package:postgres/postgres.dart';
import 'package:server/src/db/database.dart';
import 'package:server/src/users/user_record.dart';
import 'package:shared/resource_id.dart';
import 'package:shared/time.dart';

class UsersDAO(final Database database, {final Now _now = DateTime.now}) {
  Future<UserRecord?> fetch(String id) async {
    final rows = await database.execute(
      Sql.named('''
SELECT *
FROM users
WHERE id = @id:uuid
'''),
      parameters: {'id': id},
    );
    if (rows.isEmpty) return null;
    return UserRecord.fromRow(rows.single);
  }

  Future<UserRecord> createOrUpdate({required String email, required String name}) async {
    final user = UserRecord(id: ResourceId.generate(), email: email, name: name);
    final rows = await database.execute(
      Sql.named('''
INSERT INTO users (id, email, name, sample_garage_prompt_disabled, created_at, updated_at)
VALUES (@id:uuid, @email:text, @name:text, @sample_garage_prompt_disabled:boolean, @now:timestamp, @now:timestamp)
ON CONFLICT (email) DO UPDATE
SET name = EXCLUDED.name, updated_at = EXCLUDED.updated_at
RETURNING *
'''),
      parameters: {...user.toMap(), 'now': _now()},
    );
    return UserRecord.fromRow(rows.single);
  }
}
