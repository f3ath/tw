import 'package:postgres/postgres.dart';

class const UserRow({
  required final String id,
  required final String email,
  required final String name,
  final bool sampleGaragePromptDisabled = false,
}) {
  factory fromRow(ResultRow row) => UserRow.fromMap(row.toColumnMap());

  factory fromMap(Map<String, dynamic> map) => UserRow(
    id: map['id'] as String,
    email: map['email'] as String,
    name: map['name'] as String,
    sampleGaragePromptDisabled: map['sample_garage_prompt_disabled'] as bool,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'email': email,
    'name': name,
    'sample_garage_prompt_disabled': sampleGaragePromptDisabled,
  };
}
