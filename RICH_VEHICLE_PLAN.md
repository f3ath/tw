# Vehicle and schedule domain model implementation plan

**Status** — Proposed. No implementation work has started.

## Goal

After sign-in or session restoration, load every vehicle with its schedules and complete service
history, including operations. Build an immutable `Vehicle` in `shared` for each vehicle.
Use the same Dart rules to answer three questions in the app and, eventually, in a server job.

- What was the last recorded odometer reading?
- When was each schedule last performed, and when is it next due?
- Which schedules need attention on a given date?

After a write, invalidate the affected repository data. On the next read, rebuild the vehicle
from all its inputs. Only cache misses should cause network requests. Keep the existing
refresh-on-return behavior, including returning from a cancelled form.

## Models, records and rows

| Current shared type | Server database row | Shared record | Shared domain model |
| --- | --- | --- | --- |
| `Vehicle` | `VehicleRow` | `VehicleRecord` | `Vehicle` |
| `Schedule` | `ScheduleRow` | `ScheduleRecord` | `Schedule` |
| `Service` | `ServiceRow` | `ServiceRecord` | — |
| `Operation` | `OperationRow` | `OperationRecord` | — |
| `User` | `UserRow` | `UserRecord` | — |
| `Session` | `SessionRow` | `SessionRecord` | — |

- **Rows** live in `server/lib/src/` beside their DAOs. They own PostgreSQL mapping and
  server-only data such as tenant IDs and session token hashes.
- **Records** live in `shared/lib/src/records/` and are exported by `package:shared/records.dart`.
  They carry immutable facts between repositories and consumers. Both the API client and
  the domain depend on records. Records have no dependency on either layer or on PostgreSQL.
- **Models** live in `shared/lib/src/model/` and are exported by `package:shared/model.dart`.
  A `Vehicle` holds its `VehicleRecord`, a list of `Schedule` objects and complete
  `ServiceRecord` history with nested `OperationRecord` entries. Each `Schedule` holds its
  `ScheduleRecord` and computes due values from the last linked service. Only these two
  domain models are needed for this migration.

## Delivery sequence

| Phase | Deliverable | Release dependency |
| --- | --- | --- |
| 1 | Complete, predictably ordered history | Deploy the compatible server change first |
| 2 | Separate rows, records and models, then verify shared maintenance rules | Keep existing API fields available |
| 3 | Garage reads `Vehicle` snapshots | Requires phases 1 and 2 |
| 4 | Cache raw inputs and share history across screens | Ship with phase 3 after testing both together |
| 5 | Verify behavior and measure startup | Release the app against the compatible server |
| 6 | Retire derived API fields and SQL joins | Wait until supported clients no longer depend on them |

Phases are checkpoints for review. Keep each change buildable. The first app release includes
phases 3–5 so users never get an intermediate build that downloads all history on every return.

### Working agreement

Follow [repository](AGENTS.md), [app](app/AGENTS.md) and [server](server/AGENTS.md) instructions.
For each new behavior, run the smallest failing test first, implement it, then run the test
again. Review each step and make two or three refactoring passes with the tests green.
Reuse existing coverage for behavior that already passes. Ask before changing a test harness
or exposing implementation details for a new test, and before exceeding the 300-line limit.
Resolve ambiguous behavior with the user before implementing it.

## Phase 1 — Establish a reliable history contract

The current [service list](server/lib/src/services/services_dao.dart) sorts by date alone.
The [vehicle](server/lib/src/vehicles/vehicles_dao.dart) and
[schedule](server/lib/src/schedules/schedules_dao.dart) queries select the latest service by
date, odometer, creation time and ID, all descending. Same-day services can have different
readings. The public service model lacks creation time.

- [ ] Preserve the existing selection without adding a timestamp to the API. Return history in
  descending date, odometer, creation time and ID order. Document the tie order as part of
  the service list contract. Preserve it through decoding, caching and grouping.
- [ ] Keep using [BackendServiceRepo.list](app/lib/data/backend_service_repo.dart) with
  `includeOperations: true`. It already loads operations for a vehicle in the same request.
  Keep ordinary service reads without includes available to other callers.
- [ ] Tighten [operation decoding](shared/lib/src/api/client/extensions/services_api.dart)
  for requested includes. An explicit empty relationship is valid. Missing linkage, an
  unresolved identifier or an operation belonging to a different service must fail the
  read. Today unresolved identifiers can disappear silently.
- [ ] Document that the repository supplies **all** services and their operations. A service
  returned by a write is sufficient for navigation but cannot stand in for a history read.
  If pagination is introduced later, assemble all pages before computing maintenance.

**Verification** — Extend [service use cases](server/test/usecases/services_test.dart) through
`TwApiClient`. Check same-day readings and compare the first linked service in an exact
date/reading tie with the existing `lastPerformed` ID. Avoid sleeps or assumptions about
timestamp precision. Use client fixtures for malformed includes and valid empty relationships.

**Exit** — The current app still works. A reader can reproduce both latest-service selections
from one complete history request per vehicle, without requesting each service's operations.

## Phase 2 — Put maintenance rules in shared

### 2.1 Rename server database types first

- [ ] Rename the six existing server `*Record` classes in the table to `*Row` and their files
  from `*_record.dart` to `*_row.dart`. Update DAOs, controllers, resource serializers,
  session handling, imports and tests. Leave unrelated names such as `InvalidRecord` alone.
- [ ] Run server analysis and tests before introducing shared records with the vacated names.
  Keep database tables, SQL, migrations and JSON:API responses unchanged in this step.

### 2.2 Move shared data types into records

- [ ] Move all six current shared types in the table from `src/model/` to `src/records/`.
  Rename each class and file together, e.g. `ServiceRecord` in `service_record.dart`.
  Update nested types, including `ServiceRecord.operations` and the temporary
  `ScheduleRecord.lastPerformed`. Preserve legacy derived fields until phase 6.
- [ ] Create `shared/lib/records.dart` and export the six records and `MileageUnit`.
  Keep `MileageUnit` as a value type. While records still reference `Odometer` and
  `ScheduleNextDue`, keep both value types available through the records library.
- [ ] Update [api.dart](shared/lib/api.dart) to export records in place of models.
  Rename [resource_to_model.dart](shared/lib/src/api/resource_to_model.dart) to
  `resource_to_record.dart`, update its extension, conversion methods and tests, and
  return the new record types throughout `TwApiClient`. Preserve wire names and payloads.
- [ ] Migrate consumers in the same buildable change. Cover repository and authentication
  ports, adapters, forms, validated pairs, navigation results, sample data, fakes and tests.
  Use `package:shared/records.dart` for record consumers. Update the import guidance in
  [app/AGENTS.md](app/AGENTS.md) and [app/README.md](app/README.md) to reflect the split.
- [ ] Verify all three packages compile and existing tests pass before reusing the old names.
  Check sign-in, session restoration and logout as well as maintenance reads and writes.

### 2.3 Build immutable snapshots

- [ ] Add `Vehicle` and `Schedule` in `shared/lib/src/model/vehicle.dart` and
  `shared/lib/src/model/schedule.dart` respectively. Export both and their domain value types
  from [model.dart](shared/lib/model.dart). Keep them independent of Flutter, SQL, HTTP,
  caching and the system clock.
- [ ] Construct a `Vehicle` from one `VehicleRecord`, its `ScheduleRecord` entries and its
  complete `ServiceRecord` history. Expose `Vehicle.odometer`, `Vehicle.alerts(asOf)`, `Schedule.lastPerformed`
  and `Schedule.nextDue`. Both the odometer and the last performed service can be absent.
  Keep the raw records available for forms. Protect collections, including nested operations,
  from subsequent mutation. Reject mismatched parents and unresolved schedule references.
- [ ] Scan services and operations once. Track the latest overall service and the latest
  service per non-null schedule ID. Use one comparison for date and then odometer, keeping
  the first entry on an exact tie per phase 1. Walk the schedules in their original order
  to build the results. Avoid rescanning history for each schedule.
- [ ] Ignore any legacy derived fields in the inputs. Calculate new values solely from
  raw records. Keep stored due values independent of today's date.

### 2.4 Preserve the current rules

| Case | Expected result |
| --- | --- |
| No services | Vehicle odometer is unknown. A recorded zero is a valid reading. |
| Service with no linked operations | Contributes to the vehicle reading only. |
| One service linked to several schedules | Advances each linked schedule independently. |
| Newer unrelated service | Changes the vehicle reading without advancing the schedule. |
| Never performed | Count months from manufacture and distance from zero. |
| Previously performed | Count from the linked service's date and odometer. |
| Months or distance omitted | Leave that due value absent. One month remains 30 days. |
| Accepted future-dated service | Preserve current selection behavior. The alert date does not filter history. |
| Archived schedule | Preserve its history and exclude it from alerts. |
| Mileage unit change | Preserve the recorded numbers and use the selected unit. |

- [ ] Move [alert logic](app/lib/app/schedule_alerts.dart) and its
  [boundary tests](app/test/app/schedule_alerts_test.dart) into `shared`. Expose
  `alerts(asOf)` on the snapshot. Until phase 3, let the existing UI delegate to the same
  shared rule to avoid keeping two implementations.
- [ ] Preserve one alert per schedule. Check overdue distance, overdue date, approaching
  distance, then approaching date. Zero remaining is due now. The approaching thresholds
  are strictly below 500 distance units and 30 days. Ignore distance without a reading.
  Preserve ordering by overdue status, metric, remaining amount and name.
- [ ] Keep localized text, colors, tooltips and date acquisition in the app. Evaluate the
  same snapshot on two dates to prove that alerts can change without a repository write.
- [ ] Use [sample garage](shared/lib/sample_garage.dart) records as a regression case.
  Replace its hand-calculated results with the shared calculation. Keep generating fresh
  IDs and preserve the sample creation workflow.

**Verification** — Add focused tests in `shared/test/` for the table, historical edits,
deletion of the latest linked service, operation reassignment and conflicting legacy fields.
While both paths exist, use `TwApiClient` in server use cases to compare the shared results
with the existing odometer, last-performed ID and next-due values on the same records.

**Exit** — The sample has a reading of 100,000 km. Oil is overdue by 500 km, tires are due
in 250 km and the air filter has no alert. The shared calculation also runs in server tests
without any app dependency.

## Phase 3 — Load Vehicle snapshots in Garage

- [ ] Extend [loadGarage](app/lib/app/load_garage.dart) to take the service repository.
  Extract a single-vehicle loader so callers can rebuild one vehicle independently.
  Reuse the existing ports and [AppDependencies](app/lib/app/app_dependencies.dart).
- [ ] Start when the authenticated Garage opens. Fetch the vehicle list once, then request
  schedules and complete history concurrently for each vehicle. Preserve vehicle order
  regardless of completion order. An empty garage needs no dependent reads.
- [ ] Replace `VehicleWithSchedules` with `Vehicle` in the Garage list. Let cards use the
  snapshot for alerts and its `VehicleRecord` for existing navigation and edit forms. Remove
  the temporary alert adapter. Keep the injected clock and evaluate alerts when rendering.
- [ ] Preserve the current whole-Garage loading, error and Retry behavior. Never interpret
  a failed read as empty history or trigger the sample prompt on error. Translate invalid
  remote data into an exception handled by [ListViewModel](app/lib/ui/list_view_model.dart).
- [ ] Preserve the one-time empty Garage prompt. Reload after it closes, including after
  partial sample creation. Keep the Log Service shortcut into the new service's Operations.

**Verification** — Extend [loader tests](app/test/app/load_garage_test.dart) with out-of-order
service reads and more than one vehicle. Update [Garage tests](app/test/ui/garage/garage_screen_test.dart)
to supply history and linked operations instead of precomputed readings and due values.
Check failed history, Retry, a late result after navigation, and rebuilds without extra reads.

**Exit** — Garage shows the same alerts when legacy response values are present, absent or
deliberately inconsistent. No screen depends on a partially assembled `Vehicle`.

## Phase 4 — Cache inputs and reuse them across screens

### 4.1 Give writes enough context

Several update and delete methods currently receive only a child ID.
[BackendOperationRepo](app/lib/data/backend_operation_repo.dart) also creates operations
from a service ID. Neither identifies the vehicle whose history must be invalidated.

- [ ] Pass the owning vehicle ID through the affected schedule, service and operation write
  ports. Use existing vehicle context in screens, forms, `VehicleService`, `VehicleSchedule`
  and [SampleGarageService](app/lib/app/sample_garage_service.dart). Keep HTTP write targets
  and payloads unchanged. Avoid a reverse lookup request or a second ID index.
- [ ] Apply the same invalidation to custom and schedule-linked operation creation, editing,
  unlinking, reassignment and deletion. Preserve draft IDs and conflict handling.

### 4.2 Cache one copy of each input

Reuse the [MemoryCache](shared/lib/src/cache/memory_cache.dart) wired in
[main.dart](app/lib/main.dart). Keep keys and tags in the data layer. Use stable tags on
every read of a key. The existing cache shares concurrent loads and detaches invalidated ones.

| Cached collection | Scope | Suggested key | Tags |
| --- | --- | --- | --- |
| `List<VehicleRecord>` | Signed-in garage | `garage` | `maintenance` |
| `List<ScheduleRecord>` | Vehicle V | `schedules:V` | `maintenance`, `vehicle:V` |
| `List<ServiceRecord>` with operations | Vehicle V | `services:V` | `maintenance`, `vehicle:V` |

| Write or event | Invalidation |
| --- | --- |
| Create or edit a vehicle | Vehicle list |
| Delete vehicle V | Vehicle list and all keys tagged `vehicle:V` |
| Create, edit, archive or delete a schedule | V's schedules |
| Create, edit or delete a service | V's services |
| Any operation write | V's services |
| Retry a failed Garage assembly | Invalidate `maintenance` before retrying so inconsistent cached inputs can recover |
| Logout | Clear the entire cache and prevent old-session results from reaching the next user |

- [ ] Apply this matrix after phase 3. It is safe to reuse cached vehicle and schedule
  records after service edits only because Garage now ignores their legacy derived values.
- [ ] Give Garage Retry a way to request a fresh read through the application layer.
  Keep cache keys and tags out of widgets. Ordinary navigation should retain warm inputs.
- [ ] Await each write inside the invalidation boundary, including
  [vehicle deletion](app/lib/data/backend_vehicle_repo.dart), which currently returns a
  future from a synchronous `try/finally`. Evict on success and on failure, since a lost
  response can hide a committed write. Keep the original result or error.
- [ ] Rebuild from repository reads after navigation. Do not patch old snapshots, cache
  derived models separately or force a network reload after every sample creation step.
  A changed service can affect the odometer and several schedules at once.
- [ ] Keep latest-load and disposal guards. A [detached cache read](shared/lib/src/cache/cache.dart)
  can still complete for its original caller. Verify that a later refresh wins and a
  previous session cannot start dependent reads under a new session.

### 4.3 Use the same data on every screen

- [ ] Keep Services and Schedules reading their respective cached collections. Keep
  operation suggestions on the schedule collection, including their independent Retry and
  the ability to enter custom work after a suggestion failure.
- [ ] Have Operations resolve the selected service by ID from the current vehicle history
  and use its operations. A missing service is a failed read, distinct from an existing
  service with no operations. Avoid a separate operation-list cache or per-service GET.
- [ ] Retain the existing list reloads, pending-write navigation guards and draft behavior.
  On return from an operation edit, Operations fetches fresh history once. Services reuses
  it for summaries and Garage rebuilds from it for alerts.

**Verification** — Use the existing backend adapter tests with a shared cache and mock HTTP
client to observe requests and returned data. Cover two vehicles, a write during a slow read,
a lost response, a failed load followed by Retry, and logout followed by another login.
Use existing in-memory repositories and request gates for screen behavior. Distinguish
repository calls on return from actual HTTP requests.

**Exit** — A change to vehicle A cannot leave its old maintenance results visible after
refresh or force a history download for vehicle B. The warm request counts below hold.

## Phase 5 — Verify and release the app

### Network and startup checks

Count maintenance GETs only. Exclude sign-in, user preferences, writes and explicit recovery.
Measure the same data before and after migration on a cold web reload and warm navigation.

| Scenario | Expected GETs after migration |
| --- | --- |
| Cold start with N vehicles | 1 + 2N, previously 1 + N |
| Open Services, Schedules, Operations or suggestions after preload | 0 |
| Cancel an unchanged form and return | 0 |
| Edit a service or operation and return through Garage | 1 history request in total |
| Edit a schedule and return through Garage | 1 schedule request in total |
| Edit vehicle metadata or delete a vehicle | 1 vehicle-list request, assuming remaining inputs are warm |

- [ ] Compare the sample garage, a multi-vehicle garage and a long history with realistic
  Markdown details. Record vehicle, service and operation counts, response bytes, time until
  cards appear and peak memory under normal and throttled networking. Repeat after phase 6.
- [ ] If cold startup is unacceptable, identify whether requests, payload size or decoding
  dominates before changing the design. Consider a bulk JSON:API read with a consistent
  database snapshot for request overhead. Never truncate history to meet a timing goal.

### Walkthrough and release checks

1. Create the sample garage. Verify the phase 2 readings and tooltips.
2. Log an unrelated service at 105,000 km. Tires become overdue by 4,750 km.
3. Link a tire rotation operation to that service. The tire alert disappears. Verify its
   operation name on the Services card and the updated alert state back in Garage.
4. Remove the operation. The previous tire service becomes the baseline again. Delete the
   105,000 km service and verify the original 250 km warning returns.
5. Create a date-only schedule with no linked work. Change its interval and then change
   the vehicle manufacture date, keeping it before the earliest service. Verify the number
   of days overdue changes after each edit without a service history download.
6. Exercise a failed read, Retry, cancelled form, lost write response, Back during a pending
   read and account switch. Confirm no stale data, duplicate writes or lost drafts.

Run targeted tests throughout. From the repository root use the applicable package targets
in the [Makefile](Makefile), then `make db-start`, `make test`, `make analyze` and
`make format-check` for the integrated change. Run `flutter test --platform chrome` in
`app/` and verify the release web build against the [local stack](README.md).

**Exit** — Record results and any accepted startup trade-offs here. Update the app handover
and refresh documentation. Release the new app while the server still supplies legacy fields.
Until phase 6, the previous app remains a rollback option.

## Phase 6 — Retire server-side projections

**Compatibility gate** — Confirm supported clients, including already-open web sessions,
can operate without derived fields. If older clients still need them, retain the compatible
server until they retire or provide a separately versioned contract. Missing fields can
silently suppress alerts in an older client.

- [ ] Move permanent calculation assertions into shared tests. Retain server use cases for
  persisted facts, relationship completeness, ordering, ownership and write validation.
  Verify that the new client accepts responses both with and without the legacy fields.
- [ ] Remove `VehicleRecord.odometer`, `ScheduleRecord.lastPerformed` and
  `ScheduleRecord.nextDue` from the shared records and their
  response mapping in `resource_to_record.dart`. Keep `ServiceRecord.odometer` and the
  derived properties on `Vehicle` and `Schedule`. Move `Odometer` and `ScheduleNextDue`
  into `src/model/` and export them only through `model.dart` once records no longer use them.
- [ ] Simplify vehicle and schedule list queries to read their own tables. Remove both
  lateral joins, prefixed service mapping, vehicle `last_service`, schedule `lastPerformed`,
  included last services and [nextDue serialization](server/lib/src/schedules/schedule_resource.dart).
  Preserve list order and the missing-vehicle response for related collections.
- [ ] Keep JSON:API service-operation linkage, tenant isolation, foreign keys, transaction
  locks, chronological odometer checks and operation-link validation. No schema migration
  is expected.
- [ ] Repeat phase 5 checks against simplified responses. If deployment fails, restore the
  compatible server before rolling back to an app that needs the removed fields.

**Exit** — One shared implementation computes maintenance results. The server returns raw
records and enforces writes. Both the app and server can construct the same snapshot from
complete history.

## Limits and follow-up decisions

- **Freshness** — Tags observe writes through this app instance. A cold reload gets fresh
  data. Other tabs and devices can change data without invalidating this session. Independent
  reads can span concurrent commits. Consider explicit refresh, resume checks or revisions
  if cross-device freshness becomes a requirement.
- **Time** — Re-evaluating alerts uses the supplied date. Automatic midnight updates and
  a user's reminder time zone are separate product decisions.
- **Reminders** — A future job can map tenant-scoped DAO rows to shared records, preserve
  phase 1 order, build a `Vehicle` and call `alerts(asOf)`. Defer delivery, scheduling and persisted
  summaries until needed. Avoid scanning every user's full history on each reminder run.
- **Scope** — Persistent offline storage, routing changes, linked-schedule deletion policy
  and unrelated UI fixes remain separate work.
