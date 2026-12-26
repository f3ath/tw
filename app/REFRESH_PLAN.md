# Simplify screen refresh in TorqueWrench

**Status** — Phase 6 complete. Two walkthrough findings remain open for follow-up.

**Decision** — A list reads its repository on entry and again whenever the user returns from a child page. A pending save or delete keeps the user on the surface that started it until the write settles. Reads never hold the user on a page.

This trades extra reads, including after Cancel, for a rule that can be understood from one screen. No screen needs to know which descendants changed data.

**Scope** — Back means in-app navigation throughout this plan. Keep the existing Flutter Navigator. Browser Back and Forward are outside this iteration, including implementation and testing. Defer routing migration, reloadable URLs, deep links and repository caching.

## What users should experience

| Action | Expected result |
| --- | --- |
| Open a list | Load the selected vehicle or service's data. Keep the current loading, empty, error and Retry views. Resizing or rebuilding alone triggers no fetch. |
| Leave a page without saving | Return immediately. Discard the closed form's edits. Reload the exposed list even if nothing changed. |
| Save, then press Back while saving | Keep the form and its Saving state visible. Ignore the attempted Back. Do not queue it. Disable repeat saves and navigation actions. |
| Save succeeds | Close exactly once. The list reads after the write. A successful Garage shortcut continues to Operations as described below. |
| Save fails or conflicts | Stay on the form with inputs, selection and draft ID intact. Show the existing actionable message. Re-enable retry and Back. Reload on actual return, including after a lost response. |
| Open a delete confirmation and cancel, press Back, Escape or tap outside | Dismiss only the idle dialog. No delete or reload. Ordinary menus, pickers and logout confirmation also do not count as child pages. |
| Confirm deletion | Keep the modal open with visible progress. Ignore dismissal and repeated confirmation until the write finishes. Close it, show existing failure feedback if needed, then reload on either outcome. A lost response can hide a committed delete. |
| Leave while a list, suggestions or reconciliation read is pending | Allow Back. The next visible list loads independently. An older read cannot replace newer data or update a disposed screen. |
| Return to a still-open draft | Keep the draft. A form is not a list. Opening history from a conflict must not reinitialize the form underneath. |

**Ordering example** — In Garage → Services → Operations → Edit, press Save, then Back while Saving is visible. Operations stays covered until the update finishes. Success closes Edit and reloads Operations. Back during that read opens Services and reloads its operation summaries. Back again reloads Garage, including the odometer and due alerts. Failure keeps Edit open until the user retries or leaves. No ancestor receives a change notification.

**Limits** — Blocking lasts for the write future, including a slow request. It ends before the follow-up read. There is no new timeout, background retry or promise of server consistency after an ambiguous failure. A request that never settles will keep the UI busy. Record this trade-off at the first review.

## Implementation map

Paths below are relative to `app/`. Work from the outside of the navigation stack inward **after** protecting writes. This lets a parent stop consuming change signals before deleting the child code that produces them.

| Owner under `lib/ui/` | When to read |
| --- | --- |
| `garage/garage_screen.dart` | On entry, return from Vehicle, Schedules or Services, completion of the Log Service flow, confirmed deletion and closure of the one-time sample prompt. |
| `garage/vehicle_due_schedules.dart` | Render alerts from the schedules and odometer supplied by Garage. No independent reads or retries. |
| `services/service_screen.dart` | On entry, return from the service form or Operations, and confirmed deletion. Service cards include operation names. |
| `schedules/schedule_screen.dart` | On entry, return from the schedule form, and confirmed deletion. |
| `operations/operation_screen.dart` | On entry, return from the operation form, and confirmed deletion. |
| All four `*_form_screen.dart` files | Preserve prefill and local edits. Operation suggestions load on initialization and explicit Retry. A suggestion read alone never blocks Back. |
| Welcome, session restoration and logout | Preserve existing authentication, cancellation and retry behavior. A fresh signed-in Garage gets its normal initial read. |

Keep `ListViewModel.load`, its latest-request and disposal guards, `ListStateView`, and `FormSubmissionController` as the existing owners of their respective state. Use one small UI helper for repeated push → await → mounted check → reload sequences. Keep exceptional navigation explicit. No route observer, global write tracker, dirty flags, repository changes or new packages.

## How to execute and revise this plan

Follow [repository instructions](../AGENTS.md) and [app instructions](AGENTS.md). Each checkbox is a work item. Read the phase through before starting. Pair a signature change with its callers and test cleanup so each commit is green. For behavior changes, first change the smallest relevant test and run it red, then implement and run it green. Compilation failure counts. Review each TDD step. Do two or three short refactoring passes with reruns, first simplifying production code and then removing duplicate test setup or assertions. For pure deletions and refactors, keep equivalent behavior covered and green.

Use existing robots, in-memory maps, `pauseNextCreate/Update/Delete/List` and fixed clocks. Pump at least one frame between user actions. Same-frame interactions are outside this iteration. Keep the write pending while checking the rendered busy state. Release the gate before awaiting a blocked route's result or settling a continuous progress animation. Use `tester.pageBack()` for the app bar and `tester.binding.handlePopRoute()` to request route dismissal. Assert which screen or dialog remains visible.

**Leave changes uncommitted until the user reviews and approves them.** After each phase, run the affected suites, review the diff, then update that phase's checkpoint with the outcome, evidence, open questions and any revised next steps. Leave unrelated boxes unchecked. If behavior is ambiguous, stop and clarify before continuing.

### Phase 0 — Establish the baseline and resolve repository constraints

- [x] **0.1** Run `make test-app` from the root. Record pre-existing failures separately.
- [x] **0.2** Check the [300-line rule](../AGENTS.md#readability-and-duplication) and record the decision for the affected tests below.
- [x] **0.3** Identify necessary harness changes up front, especially the operation callback and typed result capture in form tests. If a new test needs a harness change or exposure of internals, stop for confirmation. Prefer driving an existing screen through its parent and observing visible content.

**Checkpoint** — At `d077c56`, `make test-app` passed all 260 tests with no baseline failures. No production class in the planned UI changes exceeds 300 lines. Six test `main()` functions do.

| Test file under `test/ui/` | Lines in `main()` |
| --- | ---: |
| `services/service_form_screen_test.dart` | 344 |
| `operations/operation_form_screen_test.dart` | 494 |
| `garage/garage_screen_test.dart` | 639 |
| `services/service_screen_test.dart` | 559 |
| `schedules/schedule_screen_test.dart` | 367 |
| `operations/operation_screen_test.dart` | 588 |

**Decision** — Defer refactoring based solely on line count for this iteration. Edit the six test functions in place without another approval request about their length. Continue removing obsolete tests and duplicate assertions as planned.

**First behavior change** — In 1.1, reuse the Service form's existing pending-create test, `pauseNextCreate()`, `tester.pageBack()` and `findServiceFormScreen`. Assert the form remains visible before releasing the request. This needs no harness changes or access to private state.

**Later harness cleanup** — In 3.5 remove the Operations harness's `onOperationsChanged` parameter with the callback. In 4.8 retire boolean result capture from the Vehicle, Schedule and Operation form harnesses. Keep the Service form's typed create result for the Garage shortcut. No shared robot, fake or request gate changes are anticipated.

### Phase 1 — Keep each pending save on its form

Keep the default app-bar Back button. Use the existing `ListenableBuilder` and bind `Form.canPop` to `!_submission.isSubmitting`. Keep the current duplicate guard and disabled fields. User actions must respect the guard. Only successful completion deliberately pops the current form after checking it is still mounted and current. Do not add a second busy flag.

- [x] **1.1** Start with `test/ui/services/service_form_screen_test.dart`. Replace “can leave while creation later …” with a gated creation. Back while pending leaves the draft visible. Success returns the created service once. Failure shows the error and permits Back. Implement in `services/service_form_screen.dart`.
- [x] **1.2** In the Garage shortcut conflict test, retry while the previous **View history** action could still be visible. Prevent that action from pushing history during the retry. Preserve the existing mounted and current-route checks. Verify ordinary View history still works after a conflict.
- [x] **1.3** In `test/ui/operations/operation_form_screen_test.dart`, split the mixed “can leave while …” cases. Keep leaving during schedule reads. Replace leaving during scheduled and custom writes with one focused guard case and retain distinct persistence and retry coverage. Apply the same form rule.
- [x] **1.4** Update “Back during an update … skips refresh” in `test/ui/operations/operation_screen_test.dart` with 1.3 if needed to keep the suite green. Prove a successful edit becomes visible after completion and a failed edit retains the draft. Remove duplicate success/failure permutations already covered by the form.
- [x] **1.5** Extend a gated Vehicle save test in `test/ui/garage/vehicle_form_screen_test.dart` with a Back attempt. Apply the guard to `garage/vehicle_form_screen.dart`.
- [x] **1.6** Do the same for a gated Schedule edit in `test/ui/schedules/schedule_form_screen_test.dart` and `schedules/schedule_form_screen.dart`. Reuse the existing failure/retry cases.

**Checkpoint** — All four forms rely on `Form.canPop` alone to block Back once the saving state renders. The Service test covers app-bar Back, Flutter route dismissal, successful return and Back after failure. View history stays on the draft during retry. Schedule reads remain dismissible.

Removed six obsolete Operation cases that expected early exit during writes. Folded draft retention and visible update checks into the existing retry tests. `make test-app` passed all 254 tests, `make analyze-app` found no issues, and `make format-check-app` passed. Chrome hot reload succeeded. Timing checks used controlled widget tests.

### Phase 2 — Keep confirmed deletes inside the modal

The shared `DeleteConfirmationDialog` owns the pending delete. It keeps the underlying list and Garage's logout button inaccessible until the write settles.

- [x] **2.1** In `test/ui/delete_confirmation_dialog_test.dart`, replace the boolean-only confirmation test with a gated delete. Once the busy state renders, show that a second tap, a Flutter dismissal request, Escape and barrier dismissal cannot close the busy dialog or start another write. Preserve idle cancellation. Test the dismissal paths once here.
- [x] **2.2** In `delete_confirmation_dialog.dart`, accept the delete callback. Reuse `FormSubmissionController.submit<void>` for duplicate protection, progress and error conversion. Dispose it with the dialog. Use `PopScope` while submitting, disable both buttons and show “Deleting…” with an accessible label.
- [x] **2.3** In `confirm_delete_and_refresh.dart`, make `confirmDeleteAndRefresh` await the dialog outcome. Idle dismissal means no attempt. Completed success and failure both trigger one mounted reload. Only failure shows the existing resource-specific snackbar. Return the existing submission result or equivalent explicit outcome, so cancellation cannot be confused with failure. Never call delete again in the caller.
- [x] **2.4** Move `operations/operation_screen.dart` off its private confirmation path to the same helper. Keep any still-consumed parent notification until phase 3. Remove the redundant `deleteAndRefresh` entry point when unused. Land required caller and dialog signature changes together.
- [x] **2.5** Run all deletion groups. Use one pushed list to prove Back cannot expose its parent during deletion but can during a paused follow-up read. Keep retained and committed-before-error coverage. Rename the Service test using `pumpWidget(const SizedBox())` to describe forced disposal. That case still matters even though ordinary Back is blocked.

**Checkpoint** — Both gated tests failed before implementation. Once “Deleting…” renders, repeated taps, Escape, a Flutter dismissal request and a barrier tap leave the dialog open with one write pending. The Garage → Services test verifies Back becomes available during the follow-up read. Existing tests cover cancellation, failed deletes with retained or already-deleted records, and forced disposal.

All four lists share `confirmDeleteAndRefresh`. The Operations parent notification stays in the mounted refresh callback until phase 3. All 255 app tests passed. Analysis, formatting and Chrome hot reload passed. Timing and dismissal checks used widget tests.

### Phase 3 — Reload when a child list returns

For a useful red test, change data in the existing fake while the child is open, without using the child's Save action. Go Back and expect the new text on the parent. A test that only finds the original card also passes when no read happens.

- [x] **3.1** In `test/ui/garage/garage_screen_test.dart`, replace “opens schedules … without reloading” with a changed due alert visible after Back. Start with the red case described in 5.1. Introduce `lib/ui/open_and_refresh.dart` for this path. Await the pushed page, check the owning context is still mounted and reload regardless of its result. Pass a page builder and the owner's load function. If the alert stays stale, bring 5.2 forward before completing this step.
- [x] **3.2** Use the helper for Garage → Services. Change a vehicle name in the fake during a visit with no edits and assert the new name on return. Update the “returns without reloading” cases and the Garage assertion in `test/ui/app_test.dart` in the same step. Keep the odometer/overdue regression. Remove Garage's use of `openAndRefreshOnChange`. Give the shortcut's **View history** action a plain history push above the draft so returning to the draft never reloads a hidden Garage.
- [x] **3.3** In `test/ui/services/service_screen_test.dart`, use its linked operation repo to change a service's visible operation summary while Operations is open. Back must show the new summary. Use the helper for Services → Operations. Update the Services assertion in `test/ui/app_test.dart`. The app test should check the route sequence and resource identity without counting GETs.
- [x] **3.4** Remove unused screen-level `onChanged` and `onOperationsChanged` parameters and forwarding. Remove the operation delete notification and the operation form's custom `onSaved` signal. Keep Flutter field callbacks. Reduce `_reloadAfterChange` to the local load wherever still required. Delete `open_and_refresh_on_change.dart` after its last use.
- [x] **3.5** With 3.4, drop the injected `onOperationsChanged` harness parameter and `operationsChanged` counter in `test/ui/operations/operation_screen_test.dart`. Keep the lost-response setup, linked schedule, draft ID and eventual visible record. Run the complete Garage → Services → Operations round trip.

**Checkpoint** — Six return cases failed before implementation. The new `openAndRefresh` helper waits for a child list to close and reloads its mounted parent. Garage now shows fresh vehicle names and due alerts. Services shows updated operation summaries. Returning through Services to Garage during a pending history read stays safe even when that read later fails. View history above a shortcut draft uses a plain push. Form return values and conflict callbacks remain for Phase 4.

The alert case required steps 5.1 and 5.2 below. Garage now waits for vehicles and all their schedules. A failure in either read shows the Garage error view. Retry repeats the entire load. All 257 app tests passed. Analysis, formatting and Chrome hot reload passed.

### Phase 4 — Remove refresh results from forms

Migrate one parent/form pair at a time. For each pair, change the old Back test first. Keep assertions that the abandoned edits were never written. Cover a fresh parent read using changed fake data or an armed `pauseNextList()`. Remove the corresponding `onCreateConflict` parameter and invocation in the same step. A conflict leaves the form open. The parent reconciles on return. Fold 4.6 and 4.8 into the relevant migrations.

- [x] **4.1** Garage → Vehicle. Replace the add-form no-reload assertion. Move both add and edit to the common helper. Retire the boolean success pop. In the conflict test verify the draft survives and the committed vehicle appears after Back.
- [x] **4.2** Schedules → Schedule form. Consolidate the New/Edit “Back preserves the list” cases around targeting, prefill and discarded edits. Use the helper, remove the boolean result, and check the recovered schedule only after return.
- [x] **4.3** Operations → Operation form. Replace “Back skips refresh” expectations. Remove the boolean result and the remaining conflict-triggered local load. Preserve custom versus scheduled work, edit association and retry with the same draft ID.
- [x] **4.4** Services → Service form. Reload after any return. Ignore the result here, keeping a compatible route type. Remove “refresh only after retry succeeds” assertions about hidden lists. Preserve the actual retry, visible saved values and original vehicle targeting.
- [x] **4.5** Garage → Log Service. Await the service form explicitly. On a null result, reload Garage. On a created `Service`, check mounted, open Operations for that `VehicleService`, then reload Garage on return. Treat this as one trip. Avoid an intermediate Garage fetch or a second push on Back. Keep the typed create result for this flow.
- [x] **4.6** In `test/ui/garage/garage_screen_test.dart`, exercise shortcut cancellation, success, retry and conflict → View history → Back to the same draft → Back to refreshed Garage. Keep checks that a conflict never opens Operations. Remove obsolete exact list-call totals. Update these tests alongside the corresponding behavior changes.
- [x] **4.7** Simplify `services/service_form_screen.dart` once no edit caller consumes a synthesized `Service`. Return the created entity only for create. On successful update just close. In `test/ui/services/service_form_screen_test.dart` keep assertions about the persisted edit and form closure. Remove assertions that reconstruct the edit result.
- [x] **4.8** In the Vehicle, Schedule and Operation `*_form_screen_test.dart` suites, remove `isTrue` success-result checks and unused boolean result capture with each migration. Assert closure, saved data or discarded input as appropriate. Keep the ability to push a real route for Back tests. Do not change the shared harness to expose refresh internals.
- [x] **4.9** Remove the repeated conflict catch/flag/rethrow pattern. In `test/ui/form/form_submission_controller_test.dart` first prove a caller can distinguish a conflict from another failure. Let `SubmissionFailure` carry the caught exception. Match `CreateConflict` at the form boundary for existing messages and the shortcut action. Never display a raw exception. Keep duplicate, disposal and typed success behavior.

**Checkpoint** — Seven return cases failed before implementation. One reproduced stale Garage alerts after a Log Service conflict, an edit through View history and dismissal of the original draft. All four lists now reload on return from forms. Only the created service determines the next destination. The form conflict callbacks and boolean result captures are gone. Shared `submitForm` handles validation, submission, feedback and closure. The controller test verifies that failures preserve the exception.

All 258 app tests passed. Analysis, formatting, diff checks and Chrome hot reload passed. Next, verify that declining the sample prompt also refreshes Garage in 5.3.

### Phase 5 — Verify Garage loading and the sample prompt

- [x] **5.1** Verify the regression case from 3.1. Change only a due schedule while Schedules is open. Return to the same vehicle ID and odometer. Check that the old alert disappears and the new one appears. Use the existing fake without pausing the read. The existing odometer test alone cannot prove a fresh schedule read.
- [x] **5.2** Completed in Phase 3. `loadGarage` reads vehicles and fetches their schedules concurrently, preserving vehicle order. Garage owns the combined loading, error and retry states. `VehicleDueSchedules` is stateless. A fresh load updates alerts even if the vehicle ID and odometer are unchanged.
- [x] **5.3** Simplify the one-time sample prompt return in `garage/garage_screen.dart`, `garage/sample_garage_dialog.dart` and the `lib/app/app.dart` wiring. First arrange for another vehicle to appear while the prompt is open, then decline. Garage should show it. Await prompt closure and reload even on decline. Remove the refresh boolean and `_creationAttempted`. Keep preference saving, the existing busy guard and the first-success listener removal before opening the dialog.
- [x] **5.4** Run the `test/ui/app_test.dart` sample cases. Preserve opt-out, initial error → Retry, conflict, partial creation and no repeated prompt on an empty reload. Keep session restoration and login behavior unchanged.

**Checkpoint** — The decline case failed before the fix. Now both prompt choices reveal a vehicle added while the prompt was open. An empty reload leaves the prompt closed. The existing app wiring inferred the new callback type without edits. Garage still reads vehicles once per load and fetches schedules for every vehicle, including offscreen vehicles. Caching remains deferred.

All 14 app-level tests and all 259 tests in the full app suite passed, including fresh alerts, opt-out, retry, conflict and partial creation. Analysis, formatting, diff checks and Chrome hot reload passed. The Phase 6 browser walkthrough remains outstanding.

### Phase 6 — Prune, verify and hand over

- [x] **6.1** Audit the tests with the search below. Delete cases whose only purpose was to check change propagation, late callback delivery or redundant route booleans. For mixed tests remove only obsolete assertions and rename the test. Replace request totals with visible outcomes. Retain focused checks for no work on rebuild, duplicate writes and no mutation on cancellation. Do not just change every `1` to `2`.
- [x] **6.2** Keep `list_view_model_test.dart` coverage for overlapping reads, failure, retry and disposal. Keep form controller disposal tests, forced unmount cases, existing lost-response scenarios, selection, validation and draft ID checks. Avoid repeating the full pending-write matrix per resource. Do not delete counters still used by a meaningful test.
- [x] **6.3** Remove unused imports, helper files and parameters. Update the architecture and testing notes in [README.md](README.md) to describe the verified refresh rules. Replace stale verification counts only with actual results.
- [x] **6.4** Run the package checks and web app walkthrough below. Record results and unresolved limitations here. Mark complete only after each implemented phase has passed its review.

From the repository root, substitute the affected test paths for each targeted run.

```sh
(cd app && flutter test test/ui/operations/operation_screen_test.dart)
rg -n 'openAndRefreshOnChange|onOperationsChanged|onCreateConflict|_reloadAfterChange|_creationAttempted' app/lib app/test
rg -n 'listCalls|harness\.result|without reloading|skips refresh|can leave while' app/test/ui
make test-app
make analyze-app
make format-check-app
git diff --check
```

The first search should be empty. Review remaining matches in the second individually.

#### Web app walkthrough

Use Chrome against the [local stack](../README.md#local-web-app-and-persistent-database) with disposable data. Navigate with the app's own controls. Throttle the network for timing checks. Inspect request **ordering** in DevTools. Use gated widget tests for exact failure timing.

| Try | Pass condition |
| --- | --- |
| Navigate Garage → Services → Operations, then use app-bar Back twice. | Each exposed list reads its own data. Titles and selected IDs agree. No replayed save, unexpected extra pop or duplicate page. |
| Open an edit, change a field, then Back without saving. Repeat from a scrolled list. | The unsaved edit is absent. The parent reloads. Check for distracting jumps, lost scroll position or repeated loading. Record any regression before expanding UI scope. |
| Save on a slow connection. Press Back while Saving. Repeat on a failed save and retry. | The form stays until completion. The parent read starts after success or later manual exit. Failure keeps the draft. A blocked Back is never replayed. |
| Confirm a slow delete, try Escape and click outside the dialog. Then leave during reconciliation. | Only one delete is sent. The modal blocks navigation through the write. Once it closes, Back works even with the read pending. |
| Open Log Service from Garage, save and return from Operations. Visit Schedules and change an alert. | Operations belongs to the new service. Back returns directly to Garage. Updated mileage and alerts appear on return. |
| Fail a parent read, retry, resize the window, then hard reload while idle. | Existing Retry recovers, resize alone causes no fetch, and startup restores the session as before. No child URL restoration is required. |

#### Phase 6 checkpoint — 2026-12-26

The obsolete callback search returned no matches. Earlier phases removed the dedicated change propagation tests. This pass removed redundant assertions in mixed tests. Remaining read counters check rebuilds, idle dialog cancellation, disposal and the absence of separate operation requests when history already contains summaries. Two service result checks cover creation and cancellation. The pending-read tests still exercise safe dismissal. All four repository counters remain in use.

`make test-app` and `(cd app && flutter test --platform chrome)` each passed all 259 tests. `make analyze-app`, `make format-check-app`, `git diff --check`, `make build-local-web` and Chrome hot reload passed.

Chrome 160.0.8195.45 ran the release web build against an isolated local Compose stack with temporary PostgreSQL storage and the server's test OAuth provider. The stack was shut down after verification. Production Google sign-in was outside this check.

| Walkthrough | Observed in Chrome and DevTools |
| --- | --- |
| Garage → Services → Operations → Back twice | The selected service opened its operations. Back fetched history, then vehicles and schedules. No extra page or write appeared. |
| Discard edits | Back discarded vehicle and service edits. The original service still showed 89,500 km. See the scroll finding below. |
| Log Service | Offline Save kept 105,000 km and showed retry feedback. On Slow 3G, Back during retry left Saving visible. One successful POST led directly to the new service's Operations. Garage fetched only after Back. |
| Delete | While deleting on Slow 3G, attempted Escape and the dialog's dismiss action left progress visible. Back worked during schedule reconciliation. Deleting the unlinked service produced one DELETE (204) followed by one history read. The browser used the accessible dismiss action for the barrier. Widget tests cover outside taps. |
| Alerts | Renaming the due oil schedule changed the Garage alert. Removing the 105,000 km service changed the tire reminder from red to amber. |
| Recovery | Offline return showed the Garage error. Retry restored cards. Resizing produced no new API read. An idle hard reload restored the session and loaded Garage. |

**Open findings**

- At 430 × 310, scroll to the oldest of four services, edit the odometer and press app-bar Back. History reloads at the top. Decide separately whether to preserve the scroll offset. No scroll behavior changed in Phase 6.
- Deleting the sample oil schedule while an operation referenced it returned HTTP 500. PostgreSQL reported foreign key violation 23503. The list reloaded and retained the schedule. Define how linked schedules should be deleted or how to report the restriction in a separate backend task.

The additional reads on return and the per-vehicle schedule reads remain intentional.

## Future iteration only

When reloadable URLs and deep links become a requirement, revisit [Flutter navigation and routing](https://docs.flutter.dev/ui/navigation). At that point a page can become visible without an awaited push completing. Revisit the return trigger then.

Add caching in repos so that it tracks and invalidates dependent cache keys.

Load full state(vehicles + schedules + services) on start, calculate due status and mileage in the app.
