# World lore proposal — Wave 02
**Status: PROPOSED / non-canon. Worker 11. Creative Director approval required.**
Baseline: integration/wave-02 at 0b8b78e63142ae70abb7dd5e2a3f71af8ba8794b.
Read with [Game Bible](../GAME_BIBLE.md), [Technical Architecture](../TECHNICAL_ARCHITECTURE.md), [Wave 02 plan](../WAVE_02_PLAN.md). These drafts do not supersede those documents.

## Narrative thesis
The extraordinary is a job. The ordinary is a life. A player should want to return from an incident not only because they survived, but because a friend saved them dinner, the rent is due, or their radio is doing something peculiar again.

The protagonist is an ordinary adult, not a prophesied saviour. Recognising a threshold is different from understanding it; anyone may cross one. Perception grants an opportunity to make decisions, not guaranteed protection. The first employer has limited money, local clients, overdue invoices and imperfect procedures. Overseas firms, insurers, municipal offices, researchers and independent contractors appear through invoices, redacted circulars, branded surplus and differing accounts rather than an encyclopedia. No universal guild ranking, origin myth or all-knowing agency.

## Authoring principles
- Begin with a recognisable obligation; let one specific detail become wrong. Give mundane characters agency and credible reactions.
- A rule is an observed working hypothesis with scope and evidence, not a universal magical law. Contradictions can survive in archives. Label hearsay separately from observation.
- The interface normally works. Distort fictional in-story surfaces sparingly; never counterfeit real OS errors, corrupt actual saves or mislead about real purchases.
- Humour emerges from human coping and material scarcity, not from mocking victims. Safe domestic/social spaces remain genuinely safe unless clearly signposted otherwise.
- No fixed player background, appearance, family, nationality or gender beyond ordinary employment context. No mandatory romance. Do not equate perception with a real psychiatric condition.
- A shift can end inconclusively; withdrawal and honest uncertainty are valid. Consequences belong to employee history, not account-wide punishment. Rare fatal outcomes require separately approved high-risk content.
- Pixel-first normal world; deliberate grammar shifts inside Stories. Use readable text alternatives to audio, colour and timing cues. No necessary clue behind a random roll.

## Reading order
- [Employer and staff](EMPLOYER_AND_STAFF.md): three mutually exclusive names for the same prototype employer, five proposed recurring coworkers.
- [Mystery register](MYSTERY_REGISTER.md): public-facing questions only.
- [Route Zero / recruitment / orientation](../../content/narrative_drafts/ROUTE_ZERO.md)
- [Dorm, shop, radio, marketplace](../../content/narrative_drafts/EMPLOYEE_LIFE.md)
- [Social Story and five case pitches](../../content/narrative_drafts/CASE_PORTFOLIO.md)

## Integration and review contract
All draft files are Markdown, not loadable Story definitions, item catalogs, or API specifications. Labels RZ, DRAFT-SOCIAL and DRAFT-CASE are editorial handles only. Company definition vs company instance, Story definition vs run, item definition vs instance, and employee vs account remain separate. Any future implementation uses the shared StoryRunner and approved domain services; no direct money/inventory/save mutations by scenes. Choices below describe narrative intent, not new flags or balance values.

Wave 02 is the local single-player employee-life slice. Only the planned join/shop/dorm/radio/internal browser flow is required; opening scenes and new cases are future candidates, not dependency gates. Preserve GS-TEST-001 and GS-TEST-002 and their existing rewards/rules. Worker 09 owns employer data; 08 owns item/economy; 07 owns residence and radio; 10 owns internal browser; 04 owns shell. Worker 06 verifies integration. No external URLs, real money or player-to-player commerce.

Review decisions: choose one employer name (or request alternatives); approve cast and opening beats; decide if the assessment and orientation should later be a mandatory introduction or optional replayable tutorial; approve harmless social scene and prioritise case formats. Keep Game Bible OPEN questions unresolved. Names are original working inventions, not trademark clearance. Nothing here establishes canon by commit alone; public git history is not a vault for future secret answers.
