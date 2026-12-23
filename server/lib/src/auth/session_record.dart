import 'package:postgres/postgres.dart';

class const SessionRecord({
  required final String id,
  required final String tokenHash,
  final String? nonce,
  final String? userId,
}) {
  factory fromRow(ResultRow row) => SessionRecord.fromMap(row.toColumnMap());

  factory fromMap(Map<String, dynamic> map) => SessionRecord(
    id: map['id'] as String,
    tokenHash: map['token_hash'] as String,
    nonce: map['nonce'] as String?,
    userId: map['user_id'] as String?,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'token_hash': tokenHash,
    'nonce': nonce,
    'user_id': userId,
  };
}
