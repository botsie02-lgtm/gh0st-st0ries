# Company and employment system — Wave 02 Stage B (Worker 09)

Provisional, non-canon local single-player implementation. No narrative employer identity selected. The starter resource uses neutral "Local Contractor"; Worker 11's alternatives remain proposals. Base: 3de610e368732e3b85f867faa3a3ec1df15eef49.

## Integration contract

Construct a lightweight service with the existing GameState autoload (or detached State in tests). No new autoload, no scene dependencies, no direct persistence writes.

```gdscript
const CompanyService = preload("res://systems/companies/company_service.gd")
var companies := CompanyService.new(GameState)

var eligibility := companies.can_join_company()
if eligibility.ok and not eligibility.already_joined:
    var result := companies.join_company()
    # Update UI from committed state; handle result.error on failure.

var show_shop := companies.can_access_company_shop()
var show_dorm := companies.has_accommodation_entitlement("RES-STARTER-DORM")
```

API (all reads return detached data; call on main thread):
- list_companies() -> Array[Dictionary]; get_company_definition(company_id = STARTER_COMPANY_ID) -> Dictionary, empty for unknown.
- get_employment() -> Dictionary: current active relationship for this employee or empty. Keys employee_id, company_id, status, rank, clearance (int on valid data), privileges, residence_entitlements.
- can_join_company(company_id = STARTER_COMPANY_ID) -> Dictionary; eligibility, no writes. Same shape as join; stipend_awarded always 0 on check.
- join_company(company_id = STARTER_COMPANY_ID) -> Dictionary: {ok: bool, error: String, revision: int, already_joined: bool, stipend_awarded: int}. Replay of an existing active relationship returns ok=true, already_joined=true, stipend_awarded=0, current revision and no mutation or signal. No caller-supplied payment, rank or entitlement.
- is_employed_by(company_id = STARTER_COMPANY_ID) -> bool.
- has_clearance(minimum: int, company_id = STARTER_COMPANY_ID) -> bool: scoped company clearance, independent of the legacy Story clearance projection.
- has_privilege(privilege_id: String, company_id = STARTER_COMPANY_ID) -> bool; can_access_company_shop(company_id = STARTER_COMPANY_ID) -> bool wraps company_shop.
- has_accommodation_entitlement(residence_id = STARTER_RESIDENCE_ID) -> bool. Housing must guard entry and actions; browser/economy should guard company shop in service/controller, not only UI.
- get_employment_history() -> Array: entries for current employee ID, even if inactive.

Stable identifiers: COMPANY-LOCAL-001, RES-STARTER-DORM, TRAINEE (rank ID), clearance 1, privilege company_shop. Constants STARTER_COMPANY_ID, STARTER_RESIDENCE_ID, SHOP_PRIVILEGE exported on the script. The resource under content/companies/ is authored data; future companies can be registered in DEFINITIONS. No runtime identity selection.

Eligibility: known open recruitment, active employee with nonblank ID, no other structured relationship, valid namespace containers and balance within JSON-safe integer limit. A legacy employer display label is not a structured relationship and never grants shop or dorm access. Old active profiles may opt in; previous label is recorded. Preserve higher existing employee.clearance (legacy Story access); company-specific trainee clearance remains 1. No Story prerequisites or Story access gates introduced. Inactive and mismatched employee relationships deny access. Unknown privileges/residences deny access.

Errors: unknown_company, employee_ineligible, invalid_company_state, employee_mismatch, already_employed, recruitment_closed, balance_limit; core stale_revision, invalid_patch, revision_exhausted, save_failed propagate unchanged. A stale revision should be handled by calling join again to re-read eligibility, not by reusing a stale patch. No automatic retry. Failed commit returns stipend_awarded=0. Core last_save_error provides underlying disk error. No-op repeat is recognised by stable employee/company identity, not a volatile request token.

## Persistence and atomicity

extensions.company is the sole structured employment source:
- current: {employee_id, company_id, status: "active", rank: "TRAINEE", clearance: 1, privileges: ["company_shop"], residence_entitlements: ["RES-STARTER-DORM"]}.
- starter_stipends: dictionary keyed by employee ID, value true for the one-time starter grant. Kept separately from active relationship so future transitions must not erase it.
- employment_history: append-only array of joined records (employee_id, company_id, action, rank, clearance, previous_employer, stipend_awarded, unix_time). Numeric history values may reload as JSON floats; clearance query validates and normalizes integral values. No history edit API.
- Unrelated fields in company and other extension namespaces are retained.

Joining takes one transaction snapshot and commits employee.employer, money (+150 once), clearance (at least 1), the relationship, entitlement, receipt and employment history together as one company_joined event. A previously paid employee with an absent relationship receives no further starter grant. Other namespaces, inventory, discoveries and previous global history are not replaced. No additional save, direct mutation, or event. On failure nothing is published; on successful replay nothing is written. Legacy employer names and Story data remain compatible. The employee field is a display projection; structured employment is authoritative for company access.

## Isolated verification for Worker 06

From repository root on Linux with Godot 4.7.x:

```sh
GODOT_BIN=/path/to/godot bash tests/companies/run_company_tests.sh
```

The runner imports project resources, runs memory eligibility/access/atomicity fixtures, and runs disk seed and check in separate engine processes sharing only disposable XDG data. It rejects parser/runtime errors and checks no production profile was created. Disk fixture uses detached GameState with explicit user://company_test_profile.json; --test-memory also protects the autoload. It migrates schema 1, simulates blocked staging, checks rollback including primary bytes and signals, retries, spends currency, then restarts and replays without granting more money. Tests preserve legacy employee fields, Story items/rules, history and unknown extensions. Worker 06 should add these phases to shared headless harness at integration (not modified here). Existing parse_all recursively compiles new scripts in PR CI but does not execute domain fixtures.

## Deliberate boundaries

No promotions, credential issuance, job offers, transfers, termination, multiple simultaneous employments, player-owned companies, faction reputation or global simulation. Company definition data is separate from persistent employee relationship, and stable IDs/history/receipts permit later extension. Future transfers must retain receipts and history and update entitlement atomically; no automatic migration of authored grants. Existing saves retain the recorded employer display name until an explicit migration or employment transition. No real money, networking, server authority or tamper resistance. Core backup recovery can roll back a generation; no extra cross-process locking. The service is not a replacement for legacy Story authorization and never changes Story definitions. No changes to core or any other worker-owned module.

## Integrated Stage B snapshot authorization (Worker 06)
For runtime composition use preload("res://systems/services/employee_services.gd").create(GameState),
which returns a Dictionary with company and economy services bound to the
same state. has_privilege_in_snapshot(snapshot, privilege_id, company_id)
and can_access_company_shop_in_snapshot(snapshot) are pure authoritative
predicates over the supplied valid GameState snapshot. The latter fixes the
company to COMPANY-LOCAL-001; the existing live query delegates to the same
privilege predicate. No second snapshot is read when authorizing a purchase.
Housing can use services.company.has_accommodation_entitlement(residence_id)
and inventory queries; terminal can use get_employment, can_join_company,
join_company and the entitlement queries. Do not infer access from employer
display name. The shared harness now runs all company phases.
