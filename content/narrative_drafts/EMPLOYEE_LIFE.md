# Employee life — dorm, retail and radio
**PROPOSED copy and scene direction, not canon.** Wave 02 prototype contract takes precedence; identifiers/prices below are existing plan fixtures, not new balance decisions.

## Starter dorm / RES-STARTER-DORM
A converted upstairs room with a narrow bed, cheap desk, chipped sill, radiators and an ordinary window facing a lit takeaway sign. Shared hall suggested beyond door, not required as playable space. Warm amber bedside light against cool streetlight, hum of refrigerator through wall; silence can be restful. Leave accessible paths and placement area clear; use readable labels and silhouettes.

| Inspectable | Copy | Story function |
| --- | --- | --- |
| Bed | "Someone has put a folded towel at the foot of the bed. It smells of laundry powder." | Care without surveillance. |
| Desk | "A faint circle where somebody used a mug as a coaster for a plant." | Previous resident lived an ordinary life. |
| Window | "The takeaway shop closes its shutters. The light inside stays on while they clean." | Establish reliable ordinary rhythm. |
| Wardrobe | "Spare hangers. One has been repaired with thread." | Underfunded, not abandoned. |
| Hall notice | "Laundry rota. If you remove someone's washing, put it in a basket, not on the floor. — Leda" | Coworker voice. |
| Shelf | "Slightly crooked. Holds objects perfectly well." | Not every oddity is paranormal. |

Optional future variants: Nessa's herb cutting as a non-reward dialogue prop; ordinary postcards; Ivo's repaired lamp. No additional Wave 02 placement items required. Dorm is safe; radio's oddities do not cause damage, contamination or surprise encounters. Inspect, place, move/remove through Worker 07 housing service with the owned item instance; ownership remains in inventory. If placement invalid: "That won't fit there." If entitlement absent: "No room assigned. Check employment status." Save failure: "Placement not saved. Your room is unchanged." No invented access or automatic furniture.

## Company shop — surplus counter
Internal fictional store only; name "Staff Supply / Surplus Counter". Banner: "Issue stock and inspected surplus. Prices in game dollars. Personal purchases stay with your employee." Anik: "The company doesn't reimburse an impulse purchase just because it has a warning label."

| Definition ID | Display copy | Price |
| --- | --- | --- |
| ITEM-FLASHLIGHT | Inspection Torch — "A practical light with a scratched battery cover. Check it before leaving." | 25 |
| ITEM-YESTERDAY-RADIO | Yesterday Radio — "Second-hand receiver. Dial holds its position. Forecast occasionally arrives after the weather. Domestic use only." | 45 |

Shop availability follows company entitlement. Use economy service for actual catalog and purchase; UI does not own prices or eligibility. Radio unique, flashlight repeatability per Worker 08. No required equipment purchase to access prior test Stories. No selling/trading in slice.
Purchase copy: "Purchase recorded." / "Not enough game dollars." / "Already owned." / "Could not save purchase. No charge recorded." Only display success after service confirms; retry is one logical purchase per request. No external checkout, actual money, scarcity countdown or advertised supernatural safety guarantees.

## Yesterday Radio
An ordinary thrift receiver, faded silver, fabric grille, one missing tuning label. A faint click when switched on; subtitle all speech, no required audio recognition. The weather is misleading because it mixes plausible observations, retrospective language and impossible descriptions. Not a real forecast, horoscope or reliable guide to events. No buffs, injuries or actual predictions.

Sample deterministic day-key copy pool (selection implementation belongs to Worker 07; repeat same test day, no required randomness):
- "Good morning. Yesterday's rain will clear shortly before it begins. Expect dry laundry in most rooms."
- "Local outlook: bright intervals between unoccupied chairs. Yesterday's temperature remains unchanged."
- "A light shower is reported beneath a roof that was removed last winter. Carry an umbrella if you already have one."
- "Tomorrow's report is delayed. Today's report was received in good condition yesterday."
- "No warning in effect. Some listeners may remember a warning. Both reports have been filed."

At first inspect of placed radio, visual clue on reverse label (available regardless of day, no audio-only gate): "SERVICE RETURN / afterhours.invalid / evidence reference required." This is the published low-value toy address, not an external link or future secret. Repeat inspect shows same label. Do not show vendor contents before eligibility. No claim that radio predicts the case, causes the market or belongs to a specific faction. Optional discovery through housing transaction only; do not award missing test evidence here.

## Hidden fictional vendor — The Unlisted Counter
Internal resolver address afterhours.invalid. Public prototype requirements: possess ITEM-TEST-KEY from GS-TEST-001 and discover GS-TEST-002/RULE-02 (cabinet opened using brass key in The Unanswered Call); radio gives the address only. Preserve key ownership and existing rule text. The Unanswered Call's Mori and existing outcomes remain unchanged. Do not make the register page an extra requirement or consume the key. No general listing, no real navigation, no production secret claims. Offline build is inspectable.

Denied page (including before join, subject to service contract): "Request could not be verified. No stock displayed." Avoid revealing missing evidence or price before authorised. Normal invalid address: "No internal page found." Eligible page header: "THE UNLISTED COUNTER / returns, unclaimed stock, exchange discrepancies." Vendor persona signs only "Counter staff"; replies in precise retail language, never threatens the player.
Vendor product: ITEM-ODD-COIN, 20 game dollars, unique. "Odd Coin — Unissued denomination. Both faces show a different wear pattern. Not accepted as currency." Purchase receipt: "One item released. Keep the record." No ability, provenance solution or secret follow-up specified. If eligibility lost, deny new access; do not delete legally owned inventory. Worker 10 enforces gate in service/controller, Worker 08 validates purchase. No browser page may launch actual internet.

Future concept only: mundane pawn stalls, overlooked return counters, impossible storefronts with incompatible opening hours. Rare access should arise from earned inference and corroboration rather than loot odds. Never commit future valuable solutions to public repository; server-authoritative controls later.

## Slice continuity
Join once (+150), browse normal shop, buy ordinary torch and radio (-25/-45), place/inspect radio, complete existing evidence chain as needed, enter internal hidden page, optionally buy coin (-20), return to terminal and restart with state retained. That yields 80 before coin / 60 after coin if no other transactions. This is illustrative QA narrative, not a new implementation or hardcoded balance. Failed or duplicate actions must not debit twice or add rewards. Do not require future Route Zero or social Story to complete the Wave 02 path.
