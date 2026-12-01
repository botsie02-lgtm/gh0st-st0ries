extends RefCounted
## Authored local pages, not executable scripts or final canon.
const HOME := "portal.invalid"
const PAGES := {
	"portal.invalid": {
		"id": "SITE-PORTAL", "title": "Local Network / Directory",
		"subtitle": "Employee network • local edition",
		"body": "Welcome. The directory contains internal resources available on this device. Service notices are maintained by the local office.",
		"links": [{"label": "Staff Supply / Surplus Counter", "address": "company.invalid/shop"}],
		"hidden": false
	},
	"company.invalid/shop": {
		"id": "SITE-SUPPLY", "title": "Staff Supply / Surplus Counter",
		"subtitle": "Issue stock and inspected surplus",
		"body": "Personal purchases stay with your employee. The company does not reimburse an impulse purchase just because it has a warning label.",
		"links": [{"label": "Return to directory", "address": "portal.invalid"}],
		"vendor": "company", "hidden": false,
		"product_copy": {
			"ITEM-FLASHLIGHT": "A practical light with a scratched battery cover. Check it before leaving.",
			"ITEM-YESTERDAY-RADIO": "Second-hand receiver. Forecast occasionally arrives after the weather. Domestic use only."
		}
	},
	"afterhours.invalid": {
		"id": "SITE-UNLISTED-COUNTER", "title": "THE UNLISTED COUNTER",
		"subtitle": "Returns • unclaimed stock • exchange discrepancies",
		"body": "Stock is released against a recorded transaction. Keep the record. — Counter staff",
		"links": [{"label": "Return to directory", "address": "portal.invalid"}],
		"vendor": "afterhours.invalid", "hidden": true,
		"product_copy": {
			"ITEM-ODD-COIN": "Unissued denomination. Both faces show a different wear pattern. Not accepted as currency."
		}
	}
}
