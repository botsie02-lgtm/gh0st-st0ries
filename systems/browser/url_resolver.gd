extends RefCounted
## Only bare .invalid addresses and the optional internal:// prefix.
## No URI decoding, ports, queries, credentials, fragments or external schemes.
static func normalize(raw: String) -> String:
	var address := raw.strip_edges().to_lower()
	if address.begins_with("internal://"):
		address = address.trim_prefix("internal://")
	if address.length() > 240 or address.is_empty():
		return ""
	if address.ends_with("/"):
		address = address.trim_suffix("/")
	var pattern := RegEx.new()
	if pattern.compile("^[a-z0-9]+(-[a-z0-9]+)*(\\.[a-z0-9]+(-[a-z0-9]+)*)*\\.invalid(/[a-z0-9_-]+)*$") != OK:
		return ""
	if pattern.search(address) == null:
		return ""
	return address
