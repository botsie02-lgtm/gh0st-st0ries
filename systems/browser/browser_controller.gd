extends RefCounted
## Presentation-neutral local router. Economy remains the only purchase boundary.
const State = preload("res://core/game_state.gd")
const Services = preload("res://systems/services/employee_services.gd")
const Resolver = preload("res://systems/browser/url_resolver.gd")
const Pages = preload("res://content/websites/prototype_websites.gd")
const HOME := Pages.HOME
const HISTORY_LIMIT := 100

var _state: State
var _services: Dictionary
var _address := HOME
var _back: Array[String] = []
var _visited: Array[String] = []
var _pending: Dictionary = {}
var _busy := false

func _init(state: State) -> void:
	_state = state
	_services = Services.create(state)

func balance() -> int:
	return int(_state.get_transaction_snapshot().employee.money)

func current_address() -> String:
	return _address

func can_go_back() -> bool:
	return not _back.is_empty()

func navigate(raw: String) -> Dictionary:
	var target := Resolver.normalize(raw)
	if target != _address:
		_back.append(_address)
		if _back.size() > HISTORY_LIMIT:
			_back.pop_front()
		_address = target
	return refresh()

func home() -> Dictionary:
	return navigate(HOME)

func back() -> Dictionary:
	if not _back.is_empty():
		_address = _back.pop_back()
	return refresh()

func history() -> Array[String]:
	# Only successfully visited pages. Recheck restricted entries at read time.
	var result: Array[String] = []
	for address in _visited:
		var page: Dictionary = Pages.PAGES.get(address, {})
		if not page.is_empty() and _allowed(page):
			result.append(address)
	return result

func _allowed(page: Dictionary) -> bool:
	var vendor: String = page.get("vendor", "")
	if vendor == "company" and not _services.company.can_access_company_shop():
		return false
	return vendor.is_empty() or _services.economy.can_access_vendor(vendor)

func _error_page(status: String, title: String, body: String) -> Dictionary:
	# Do not include authored hidden title, stock, or evidence on denial.
	return {"status": status, "title": title, "subtitle": "LOCAL NETWORK",
		"body": body, "items": [], "links": [], "product_copy": {}, "vendor": ""}

func refresh() -> Dictionary:
	var page: Dictionary = Pages.PAGES.get(_address, {})
	if page.is_empty():
		return _error_page("not_found", "Page not found", "No internal page found. Enter a local .invalid address.")
	if not _allowed(page):
		return _error_page("denied", "Access denied", "Request could not be verified. No stock displayed.")
	if page.get("hidden", false):
		var saved := _discover(page.id)
		if not saved.ok:
			return _error_page("save_failed", "Page unavailable", "Could not save the discovery. Try the address again.")
		# The transaction emits synchronous signals; revalidate after publication.
		if not _allowed(page):
			return _error_page("denied", "Access denied", "Request could not be verified. No stock displayed.")
	var result := page.duplicate(true)
	result["status"] = "ok"
	var vendor: String = page.get("vendor", "")
	result["vendor"] = vendor
	result["items"] = [] if vendor.is_empty() else _services.economy.list_items(vendor)
	result["product_copy"] = page.get("product_copy", {}).duplicate(true)
	# Public links may never target hidden content, even if authored by mistake.
	var safe_links: Array[Dictionary] = []
	for link in page.get("links", []):
		var target := Resolver.normalize(link.address)
		var destination: Dictionary = Pages.PAGES.get(target, {})
		if not destination.is_empty() and not destination.get("hidden", false):
			safe_links.append({"label": link.label, "address": target})
	result["links"] = safe_links
	if _visited.is_empty() or _visited.back() != _address:
		_visited.append(_address)
		if _visited.size() > HISTORY_LIMIT:
			_visited.pop_front()
	return result

func _discover(site_id: String) -> Dictionary:
	var snapshot := _state.get_transaction_snapshot()
	var section: Dictionary = snapshot.extensions.get("browser", {})
	var raw: Variant = section.get("discovered_sites", {})
	if not raw is Dictionary:
		return {"ok": false, "error": "invalid_browser_state"}
	var discovered: Dictionary = raw
	if discovered.get(site_id, false) == true:
		return {"ok": true, "error": ""}
	discovered[site_id] = true
	section["discovered_sites"] = discovered
	return _state.commit_transaction(snapshot.revision, {"extensions": {"browser": section}},
		"website_discovered", {"site_id": site_id})

func _purchase_error(code: String) -> Dictionary:
	return {"ok": false, "error": code}

func _current_vendor(item_id: String) -> String:
	var view := refresh()
	if view.status != "ok":
		return ""
	var vendor: String = view.vendor
	if vendor.is_empty():
		return ""
	for listing in view.items:
		if listing.id == item_id:
			return vendor
	return ""

## Generate once per intentional confirmation. A failed save/stale revision
## keeps this same request available for a safe retry, even after navigation.
func begin_purchase(item_id: String) -> Dictionary:
	var vendor := _current_vendor(item_id)
	if vendor.is_empty() or _busy:
		return _purchase_error("access_denied")
	var key := vendor + "/" + item_id
	if not _pending.has(key):
		_pending[key] = _state.new_item_instance_id()
	return {"ok": true, "error": "", "vendor": vendor, "item_id": item_id, "request_id": _pending[key]}

## An explicit request ID also permits safe receipt replay while access is valid.
## Never pass a UI price or authorization flag to the economy.
func purchase(item_id: String, request_id: String) -> Dictionary:
	if _busy:
		return _purchase_error("busy")
	var vendor := _current_vendor(item_id)
	if vendor.is_empty():
		return _purchase_error("access_denied")
	_busy = true
	var result: Dictionary = _services.economy.purchase(item_id, vendor, request_id)
	_busy = false
	var key := vendor + "/" + item_id
	if _pending.get(key, "") == request_id and (result.ok or result.error not in ["save_failed", "stale_revision"]):
		_pending.erase(key)
	return result
