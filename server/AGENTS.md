# AGENTS.md

## Architecture

Follow [https://jsonapi.org/format/](JSON:API) spec.

## Scope

This file applies to the `server` package.

## Project

- Dart package: `server`
- Source: `lib/src`
- Entrypoint: `bin/server.dart`
- Tests: `test`

## Commands

- Format: `dart format .`
- Analyze: `dart analyze`
- Test: `dart test`

## Style

- Follow `analysis_options.yaml`.
- Prefer primary constructors and declaring parameters.
- Use `snake_case` for JSON:API resource attributes and `lowerCamelCase` for the corresponding Dart properties. For example, map `interval_distance` to `intervalDistance`.
- Use ALL_CAPS for SQL keywords.
- Use `SELECT *` and `RETURNING *` when reading a complete record from one table. Keep explicit columns for joins, partial reads, validation, existence checks, and `RETURNING id`.
- Always write SQL as multiline text blocks.
- Split SQL across lines by clause: verb, tables, `WHERE`, and `RETURNING`.
- The tests must interact with the server only via TwApiClient, never directly call JSON:API endpoints
