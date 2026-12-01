extends RefCounted
const State = preload("res://core/game_state.gd")
const Catalogue = preload("res://systems/items/item_catalogue.gd")
const COMPANY_VENDOR := "company"
const HIDDEN_VENDOR := "afterhours.invalid"

var _state: State
## Trusted composition-root callback (snapshot -> bool), supplied by company integration.
## Never accept a UI-supplied authorization boolean or a caller-defined price.
var _company_access: Callable

func _init(state: State, company_access: Callable = Callable()) -> void:
	_state = state
	_company_access = company_access

func _error(code: String, revision: int) -> Dictionary:
	return {"ok": false, "error": code, "revision": revision}

func _vendor_allowed(snapshot: Dictionary, vendor: String) -> bool:
	if vendor == COMPANY_VENDOR:
		if not _company_access.is_valid():
			return false
		var allowed: Variant = _company_access.call(snapshot.duplicate(true))
		return allowed is bool and allowed
	if vendor != HIDDEN_VENDOR:
		return false
	var has_key := false
	for item in snapshot.inventory:
		if item.id == "ITEM-TEST-KEY":
			has_key = true
	var rule: Dictionary = snapshot.discoveries.get("GS-TEST-002", {}).get("RULE-02", {})
	return has_key and rule.get("verified", false) == true

func can_access_vendor(vendor: String) -> bool:
	return _vendor_allowed(_state.get_transaction_snapshot(), vendor)

func list_items(vendor: String = COMPANY_VENDOR) -> Array[Dictionary]:
	if not can_access_vendor(vendor):
		return []
	return Catalogue.list_definitions(vendor)

## Return an existing durable receipt on identical replay, even if access changed.
## expected_revision is optional, process-local, and never persisted.
func purchase(item_id: String, vendor: String, request_id: String, expected_revision: int = -1) -> Dictionary:
	var snapshot := _state.get_transaction_snapshot()
	var rev: int = snapshot.revision
	if request_id.is_empty() or request_id != request_id.strip_edges() or request_id.length() > 128:
		return _error("invalid_request_id", rev)
	var economy: Dictionary = snapshot.extensions.get("economy", {})
	var raw_receipts: Variant = economy.get("purchase_receipts", {})
	if not raw_receipts is Dictionary:
		return _error("invalid_receipts", rev)
	var receipts: Dictionary = raw_receipts
	if receipts.has(request_id):
		var raw: Variant = receipts[request_id]
		if not raw is Dictionary:
			return _error("invalid_receipts", rev)
		var receipt: Dictionary = raw
		if receipt.get("item_id") != item_id or receipt.get("vendor") != vendor:
			return _error("request_conflict", rev)
		var price: Variant = receipt.get("price")
		if not (price is int or price is float) or not is_finite(float(price)) or price < 0 or price > State.MAX_SAFE_INT or floor(float(price)) != float(price):
			return _error("invalid_receipts", rev)
		if not receipt.get("instance_id") is String or receipt.instance_id.is_empty():
			return _error("invalid_receipts", rev)
		return {"ok": true, "error": "", "revision": rev, "replayed": true,
			"instance_id": receipt.instance_id, "price": int(price), "request_id": request_id}
	if expected_revision != -1 and expected_revision != rev:
		return _error("stale_revision", rev)
	var definition := Catalogue.get_definition(item_id)
	if definition.is_empty():
		return _error("unknown_item", rev)
	if definition.vendor != vendor or not _vendor_allowed(snapshot, vendor):
		return _error("access_denied", rev)
	for item in snapshot.inventory:
		if item.id == item_id and (definition.unique or item.metadata.get("unique", true)):
			return _error("already_owned", rev)
	# Unique acquisitions also remain unique if future code removes the inventory record.
	if definition.unique:
		for existing in receipts.values():
			if existing is Dictionary and existing.get("item_id") == item_id:
				return _error("already_owned", rev)
	var cost: int = definition.price
	if snapshot.employee.money < cost:
		return _error("insufficient_funds", rev)
	# Stable proposal ID even across failed attempts/restarts; domain separated
	# from core random/migrated IDs. Core validates collisions before publishing.
	var instance_id := JSON.stringify(["economy.purchase.v1", snapshot.employee.id, request_id]).sha256_text().substr(0, 32)
	var receipt := {"item_id": item_id, "vendor": vendor, "price": cost,
		"instance_id": instance_id, "request_id": request_id}
	snapshot.employee.money -= cost
	snapshot.inventory.append({"id": item_id, "name": definition.name, "instance_id": instance_id,
		"metadata": {"unique": definition.unique, "category": definition.category,
			"owner_id": snapshot.employee.id, "provenance": {"kind": "purchase", "vendor": vendor,
				"request_id": request_id, "price": cost}}})
	receipts[request_id] = receipt
	economy["purchase_receipts"] = receipts
	var result := _state.commit_transaction(rev, {"employee": snapshot.employee,
		"inventory": snapshot.inventory, "extensions": {"economy": economy}},
		"item_purchased", receipt)
	if not result.ok:
		return result
	result["instance_id"] = instance_id
	result["price"] = cost
	result["request_id"] = request_id
	result["replayed"] = false
	return result
