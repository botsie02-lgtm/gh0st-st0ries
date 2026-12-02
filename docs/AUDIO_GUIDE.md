# Audio foundation — W13 / Wave 03

## Intent
Normal life comes first: wet asphalt, shelter rain, an unremarkable bus, an underfunded but comfortable office. Horror is the failure of a dependable rhythm, not a loud event. Leave room for silence and player reading. No constant score, screams, volume spikes or implication that every domestic object is threatening. Dorm and Yesterday Radio remain future sound work; the dorm is safe and all radio speech must be readable.

## Source manifest
The original playable pack is res://assets/audio/cue_bank.gd. It constructs native AudioStreamWAV resources on demand using 22,050 Hz mono signed 16-bit PCM, fixed Park-Miller seeds, original oscillators, filtered noise, envelopes and short loop seams. No samples, external files, streaming, internet, plugins or import settings are necessary. The generated audio is original project contribution, with no third-party asset licences or attribution requirements; distribution follows the repository's applicable terms. Rebuild via Bank.build(id), no external generator. Identical calls in one engine produce identical bytes; cross-platform floating-point bit identity is not promised.

| Cue ID | Channel | Length | Sound / placement |
| --- | --- | --- | --- |
| street_ambience | ambient | 8 s loop | rain on shelter, distant tire wash |
| bus_arrival | sfx | 4 s | approaching motor and three ordinary indicator clicks |
| bus_anomaly | sfx | 3 s | irregular indicator and detuned motor; 1.1 s silent tail |
| office_ambience | ambient | 6 s loop | ventilation and quiet room tone |
| ui_confirm | sfx | 0.18 s | soft two-part confirmation tone |
| opening_theme | music | 12 s one-shot | sparse original D–A–F–E–D motif; optional, off unless requested |

The PCM peak ceiling is 0.32 full scale per channel. Default linear master 0.8, ambient 0.7, music 0.55, SFX 0.8. These are provisional gains, not calibrated loudness or hearing-safety guarantees. No claim of actual listening. Ambient seam is blended over 80 ms; manual headphone and speaker review needed.

## Integration contract
Instantiate res://systems/audio/cue_player.tscn as a child of each scene owner (or instantiate its script and add_child). Call after ready. No autoload, no global bus edits, no persistence, no change to project.godot. Keep one mixer per active scene. The component caches generated streams for its scene lifetime, stops/clears all channels on exit, and can play again after re-entry. One voice per group; latest SFX replaces previous, duplicate active ambient loop does not restart. Scene transition is an explicit cut, not a crossfade; no overlapping outgoing beds.

    var audio = preload("res://systems/audio/cue_player.tscn").instantiate()
    add_child(audio)
    audio.transition_to("street_ambience") # optional music argument defaults to silence
    audio.play_cue("bus_arrival")
    # At the threshold, stop the ordinary bed before the anomalous cue:
    audio.stop_group("ambient")
    audio.stop_group("music")
    audio.play_cue("bus_anomaly")
    # After withdrawal, restore ordinary life at the authored moment:
    audio.transition_to("street_ambience")

API: play_cue(id) -> bool; transition_to(ambient_id="", music_id="") -> bool (clears previous channels); stop_group(group), stop_all(); get_stream(id) -> AudioStreamWAV or null; active_cue(group) -> String; set_master_volume(linear 0..1), set_group_volume("ambient"|"music"|"sfx", linear 0..1) -> bool, set_muted(bool), effective_volume(group) -> float. Values clamp; non-finite values become zero. Local gain settings are not saved; future settings owner can pass its own values to each scene. cue_requested(id, caption) reports known cue requests independently of sound/mute; cue_unavailable(id) and false signal missing/wrong/unready cue. A failed cue must not block progression. Missing replacement leaves an existing bed unchanged for play_cue, while transition_to clears prior audio and attempts valid remaining channels.

## Caption and narrative equivalence
Display relevant captions from Bank.metadata(id).caption or cue_requested; do not require successful playback to display them. Do not repeat captions every loop. Empty caption for optional score/confirmation; show actual confirmed UI state after successful gameplay transaction, never sound-only confirmation.

- street_ambience: [Rain patters against the shelter. Tires wash across the wet road.]
- bus_arrival: [A bus approaches. Its indicator ticks as it slows.]
- bus_anomaly: [The road sound drops away. The bus indicator repeats unevenly.]
- office_ambience: [A low ventilation hum in the quiet office.]

Route Zero reflection lag is a separate visual observation: when actually observed, describe the bus and reflection being out of sync. For departure use the authored caption [The doors shut. The reflection moves a moment later.] only when the scene depicts it. Ticket, seat and timetable details remain inspectable and explicitly described; audio never grants observations, items or rewards. No timed listening gate. Scene authors must handle caption/visual presentation and withdrawal/re-entry; this pack changes no gameplay scenes.

## Technical acceptance
Run from repository root: bash tests/audio/run_audio_tests.sh (GODOT_BIN may specify the approved engine). Imports the project and invokes the isolated SceneTree suite with --test-memory, fails on engine errors or nonzero exit, rejects profile writes. It checks the exact IDs, native resource generation, format/duration, reproducible bytes, peak bounds, loop metadata/seam bound, silent tail, missing cue handling, caption parity, channel assignment, volume/mute, explicit transition and scene exit/re-entry. Headless playback checks engine requests/state, not audibility or driver performance. Shared CI and the existing test harness are intentionally unchanged; W06 should register the dedicated suite at the Stage A gate.

## Manual review pending
Listen to each cue with headphones and speakers, test quiet room and typical laptop/mobile devices, check loop joins for clicks, distinguish ordinary indicator from irregular version, verify silence is deliberate rather than a bug, adjust gains and motif balance against dialogue, test mute and captions in integrated scenes, assess cuts between scenes and exported build. Test with audio disabled throughout. No listening/mixing/export pass is claimed. Creative choices (mono synthesis, sparse one-shot score, hard scene cuts, provisional levels) are reviewable by the Creative Director.
