# In-game internet — Wave 02 Stage C / Worker 10

Provisional offline prototype, not canon or a real web browser. Approved base 311838beec72a8260d4fad94717393897651bea7. No changes to shared core, economy, company, housing, terminal or CI harness.

## Entry and presentation

- Scene: res://ui/browser/browser.tscn (Control, constructs controller in _ready).
- Return: res://scenes/boot/boot.tscn. Worker 04 owns terminal entry.
- Home: portal.invalid. Public link: company.invalid/shop.
- Address bar accepts Enter or Go, Back revisits the previous address, Home returns to the directory, History displays successfully visited and currently eligible pages. History is bounded to 100 entries, session-local and intentionally not persisted. Back can revisit denied/not-found pages; it rechecks live authorization. Invalid input is not reflected as a real URL.
- Desktop uses responsive container layout; mobile uses local portrait/landscape logical canvas matching terminal conventions, wrapping labels, scrollable content and 52 logical pixel actions. Previous window scale is restored on exit. Native focus, touch, rotation, safe areas and rendered layout require manual QA.

## Controller contract

Preload res://systems/browser/browser_controller.gd; Browser.new(GameState) constructs Services.create(GameState), from res://systems/services/employee_services.gd. Tests inject detached State. No caller-defined company callback. Calls are synchronous on the main thread.

- home(), navigate(address), back(), refresh(): view dictionary with status (ok, not_found, denied, save_failed), title, subtitle, body, links, items, vendor and product_copy. Returned authored data is detached. Errors contain no hidden metadata.
- current_address(), can_go_back(), history(), balance(): presentation queries. Balance is read from GameState's transaction snapshot employee.money (integer game dollars); no separate account.
- begin_purchase(item_id): validates current vendor/listing, returns ok/error and item_id/vendor/request_id. The same pending item/vendor returns its existing ID. UI asks for explicit confirmation.
- purchase(item_id, request_id): validates current page and listing, calls economy.purchase(item_id, vendor, request_id). Returns the authoritative receipt or error. Rejects concurrent submission and rechecks access on every attempt, including receipt replay. The underlying economy may replay after access loss, but this browser does not permit it through a denied page.
- Services.company.can_access_company_shop() and Services.economy.can_access_vendor(vendor) guard the company page. Hidden access uses only the approved economy predicate. list_items(vendor) provides all items, categories, uniqueness and prices. No raw catalogue access from browser.
- Fresh request ID comes from State.new_item_instance_id(). Retry save_failed or stale_revision with the same request; reread eligibility and use a new snapshot in economy. A definitive result clears pending ID. The UI clears its confirmation before a new intentional purchase and requires confirmation again. Pending tokens live in the controller for the scene session; no pending token is written to a second ledger. The synchronous local commit contract returns definite success or rollback; there is no remote uncertain outcome. Durable receipts are owned solely by economy and explicit receipt IDs may be replayed across restart while eligible. Backup rollback retains core's documented limitation.

## Content definitions and resolver

res://content/websites/prototype_websites.gd is a declarative dictionary keyed by canonical address. Each page has stable id, title, subtitle, body, hidden boolean, links (label/address), optional vendor and optional product_copy (definition ID -> flavour text). Prices and stock never belong in website definitions. Existing page templates render text, internal links and optional service-backed listings. Future pages can add content entries; future forums, news, classifieds or real estate need explicit renderers and validated service adapters, not downloaded scripts. Hidden targets are filtered from all authored hyperlinks; no autocomplete or public discovery index. Content scripts are developer-authored data constants, not website-supplied executable code.

res://systems/browser/url_resolver.gd normalizes case, edge whitespace, optional internal:// prefix and a trailing slash. Accepts only ASCII .invalid hostnames and simple slash-delimited path segments; rejects queries, fragments, ports, userinfo, percent encoding, traversal, and all HTTP/HTTPS/file/other schemes. Unknown valid internal addresses get not-found; invalid addresses also get not-found. No HTTPRequest, networking, OS.shell_open, downloaded HTML, external URL navigation or dynamic code execution. Existing authored pages are bundled via preload (no runtime JSON export filter required).

## Hidden page and persistence

afterhours.invalid is taught by Worker 07's radio. It is not advertised by the browser. Economy's sole hidden gate is ownership of ITEM-TEST-KEY and verified GS-TEST-002/RULE-02; employment, radio ownership and prior discovery are not extra prerequisites. No stock or missing requirement is rendered before eligibility; denial is generic. Eligible access transactionally records extensions.browser.discovered_sites[SITE-UNLISTED-COUNTER] = true with one website_discovered event, preserving unknown browser fields and other namespaces. Failed discovery write returns a retryable page-unavailable view with no stock. Revisits do not append another event; discovery is a historical marker, not a permanent entitlement. Access is revalidated on navigation, history, refresh and purchase. Purchases use economy's existing transaction/receipt flow exclusively. No separate inventory, balance, purchase history or price logic.

Copy follows the proposed Employee Life draft: Staff Supply / Surplus Counter and The Unlisted Counter. Other site names, address paths and copy are provisional. Offline source and save data are inspectable; secrecy against datamining, server authority, multiple profiles, networking and future shops are out of scope.

## Tests and integration

Worker 06: run from repository root using Godot 4.7.x on Linux:

    GODOT_BIN=/path/to/godot bash tests/browser/run_browser_tests.sh

The runner imports once, uses disposable XDG directories, rejects engine errors and nonzero exits, audits production filename, and runs these phases:

    godot --headless --path . --editor --import -- --test-memory
    godot --headless --path . --script res://tests/browser/test_browser.gd -- --test-memory
    godot --headless --path . --script res://tests/browser/test_browser.gd -- --test-memory seed
    godot --headless --path . --script res://tests/browser/test_browser.gd -- --test-memory check

Keep seed/check in the same disposable XDG_DATA_HOME, separate processes. Disk fixture uses detached State with user://browser_test_profile.json; --test-memory protects the real autoload. Memory fixture checks URL normalization, history, company denial/authorization, receipt dedupe/conflict, insufficient funds, missing/unverified evidence, hidden eligibility without employment, revocation and disclosure. Disk phases verify purchase and discovery staging rollback, same-ID retry, restart, receipt replay and no duplicate event. No fixture alters a production profile.

Existing shared CI compiles scripts and exercises Stage B/Wave 01; Worker 06 must register these three browser phases in the shared harness. Do not claim a browser fixture passed based only on parse coverage. Authoring environment has no Godot executable or direct GitHub clone access; runtime execution not claimed here. Manual UI checks: open scene using terminal integration or editor, visit home/shop, enter hidden address before/after Story evidence, buy products, retry errors, return, restart; check 320x568, 360x640, 640x360 and desktop, focus, touch, scrolling, rotation and scale restoration. Integration must verify radio clue from housing and terminal entry without modifying browser access predicates.

## Stage C integration (Worker 06)
The shared harness runs browser memory, seed and check, plus cross-module and real scene-return tests. Enter res://ui/browser/browser.tscn from the terminal using the ordinary scene change; the browser resolves /root/GameState, allows public directory access without employment, and enforces both storefront gates itself. Do not use the radio clue as authorization. Return is res://scenes/boot/boot.tscn.
