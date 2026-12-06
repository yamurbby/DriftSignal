# Drift Tuning Notes (telemetry-based)

Telemetry: `Saved/Telemetry/drift_<timestamp>.csv` (ds.Telemetry 1). Analyzed offline after each session.

## Session 1 — 2026-11-17 22:53 (v4, 123 s)
- Handbrake did NOT start slides: 100 km/h, full steer + handbrake → slip ~3°, car just braked straight (~55 km/h/s).
- Only drifts came from throttle + steer (13–27°), all recovered to grip.
- Assist never fired (target 32° > max slip 27°).
- Most "SPIN" = wall hits / stopping and reversing; slip noise at ~0 km/h.
- Fixes requested: handbrake rear-grip reduction + yaw kick, assist target 18°, slip forced to 0 below 5 km/h (v5).

## Session 2 — 23:08 (v5, 101 s)
- Handbrake now initiates: 11 drifts, slip 35–89°, MID/DEEP reachable.
- 5 of 11 ended in SPIN (over-rotation). Player holds handbrake for the whole drift (hb = 1.0).
- Speed collapses ~60 → 25 km/h in 0.8 s; "clean" exits were really speed dying below the 22 km/h exit.
- Assist saturated at Max Yaw Accel 2.5.

## Session 3 — 23:16 (v5, 76 s) — data asset changes only
Changes: Handbrake Strength 1 → 0.3, Assist Strength 0.35 → 0.6, Max Yaw Accel 2.5 → 5, Yaw Damping 3 → 5.
- 14 drifts, **12 back to grip, 2 SPIN (86%)** — meets the M1 "4 of 5" bar for start/recover.
- Still holding handbrake through the drift (hb 0.86–1.0) — keyboard players naturally hold it.
- **Main remaining problem: drifts are short (0.3–1.1 s).** Speed still drops ~65 → 24 km/h in ~1 s even at full throttle, so the drift ends when speed passes the 22 km/h exit. Signal Lock needs drifts held for several seconds.

## Next (M1 finish)
1. Handbrake should be a *trigger*, not a sustained state: limit rear-grip reduction to a short window (e.g. 0.3–0.5 s) even if held, then let throttle sustain the slide.
2. Preserve momentum while drifting: reduce drag/brake effect during DRIFT (e.g. small forward assist force or lower rear lateral friction loss), target: a 60 km/h entry holds a 25–45° drift for 3+ s with full throttle.
3. Re-test with telemetry; success = median drift duration ≥ 2.5 s, ≥ 80% clean exits.

## Session 4 — 23:32 (v6)
- Speed retention works: 117 → 113 km/h.
- Drifts still last about 0.6 s. Slip peaks at 35–40° during the 0.4 s handbrake window, then rear grip returns and the assist pulls slip down toward the target, so the car straightens while steer stays held.

## Session 5 — 23:44 (v7)
- Median drift 2.4 s (was 0.6 s). Longest 4.2 s.
- 10 drifts, 1 spin.
- Angle hold and sustained rear grip keep a keyboard slide up. Median is just under the 2.5 s target.

---

# Godot port

## Step 2 — 2026-12-05, first car (no drift assist)
Model: `DSCar` (`CharacterBody3D`) with a planar two-axle tire model. Each axle: lateral force linear up to the peak slip angle, then falling to a slide ratio; friction circle shares rear grip with drive/brake force (throttle cuts rear lateral grip); handbrake multiplies rear lateral grip. No angle controller. Values: `resources/vehicle_tuning.tres`.

Headless scripted tests (bot input, not a human; real feel not tested):
- 0–100 km/h 6.9 s. 90–0 km/h braking 3.2 s.
- First values (front μ 1.1 > rear 1.0) spun out of a half-throttle 60 km/h corner. Changed to front 0.95 / rear 1.05, slide ratios 0.8 / 0.8: the same corner and a lift-off 100 km/h full-lock corner now stay at 2–5° slip (understeer).
- Handbrake + steer at 80 km/h starts a slide; full throttle + full steer spins (expected).
- Countersteer catch sweep (handbrake flick at 80 km/h, then full countersteer): steering lock 32°/18° could not catch. Picked lock 40° (32° at 140 km/h) and steer ramp 4 / 8 per second: no spin at half or zero throttle, a 3 s slide held at half throttle. Results swing a lot between nearby settings, so the owner's play test decides.
- Known feel item: at full lock the front tires go past their peak, so fast corners understeer (yaw rate peaks, then drops back).

## Step 2b — 2026-12-05, owner: "slides too much, feels like always drifting"
Cause: on a keyboard W is either 0 or 1. At full throttle the engine force used almost all rear grip (friction circle), leaving about 31% lateral grip below 100 km/h, so any steer with W held slid the rear. The step 2 bot tests mostly used half or no throttle and missed it.
Keyboard test (W held, full steer 3 s): spun at 30, 60 and 90 km/h.
Fix: new `drive_grip_use` (share of engine force that counts against rear lateral grip; brakes and handbrake still count fully).

| drive_grip_use | 30 km/h | 60 km/h | 90 km/h | handbrake flick at 80 + countersteer |
|---|---|---|---|---|
| 1.0 (before) | spin | spin | spin | spin |
| 0.5 | 2° grip | 4° grip | short 0.1 s slide | 1.4 s drift, then spin |
| **0.3 (picked)** | 2° grip | 4° grip | short 0.1 s slide | 1.8 s drift, max 65°, no spin |
| 0.0 | 2° | 3° | short 0.1 s slide | 2.1 s drift, no spin |

With 0.3 a held W no longer slides the car; the handbrake starts drifts. Owner to judge in play.

## Step 2c — 2026-12-05, final check with a keyboard bot
Finding: with `drive_grip_use` 0.3 alone, nothing kept a slide going after the handbrake, and a short flick at 60 km/h did not start one. A bot that holds W/A/D like a player could not lock MID or DEEP.
Fix: new `sliding_drive_grip_use`. While the rear grips, throttle uses `drive_grip_use` (0.3); once the rear is past its peak slip it blends up to `sliding_drive_grip_use`, so throttle keeps an existing slide going (like wheelspin in a real RWD car). Still no angle controller.

Lock bot (real Clarity rule: 2 s, wrong band 0.4, decay 0.1/s, spin −0.25; re-flicks the handbrake when the slide ends; 20 s per band):

| sliding_drive_grip_use | SHALLOW | MID | DEEP |
|---|---|---|---|
| 0.3 | locked 9.1 s | 33%, no lock | 33%, no lock |
| **0.7 (picked)** | ~99.5% in 20 s | locked 9.2 s | locked 7.4 s |
| 1.0 | (band-hold bot spun in MID and DEEP) | | |

W held + full steer at 30/60 km/h still grips (2–4° slip) with 0.7. Owner to judge in play.

## Drift lock bot baseline — 2026-12-05 (repo version, `tests/drift_lock_bot.gd`)
```
FAIL  SHALLOW not locked, best clarity 99.7%   flicks 3  spins 0
PASS  MID     locked at  9.2 s   flicks 2  spins 0
PASS  DEEP    locked at  7.5 s   flicks 1  spins 0
RESULT: 1 of 3 FAILED
```
SHALLOW misses the 20 s limit by a hair. Not tuned yet; waiting for the owner's play test.

## Drift bot v2 baseline — 2026-12-06 (human timing, hold and recovery tests)
Bot now: reaction 100–220 ms random per key change, min press 70 ms, 5 tries per test, pass = 4 of 5.
"Hold" reading of the 2–5 s goal: one drift stays in the band 2 s without a break; the bot stops at 5 s. (No "Phase 1" plan with that number was found in either repo; the owner gave it.)
Car tuning unchanged since 2028fcb.
```
SHALLOW (8-22°)
  FAIL  lock    0/5   locked at: no(51%) no(50%) no(50%) no(54%) no(50%)
  FAIL  hold    0/5   longest in band: 0.4s 0.4s 0.5s 0.4s 0.4s
          best try: that drift lasted 1.0 s, slip mean 21° (8-29°), 59% of it in SHALLOW
  FAIL  recover 1/5   straight after: no-drift no-drift no-drift no-drift 1.1s   (spins 0)
MID (22-40°)
  PASS  lock    5/5   locked at: 10.5s 10.9s 12.3s 11.9s 12.3s
  FAIL  hold    0/5   longest in band: 0.7s 0.6s 0.8s 0.7s 1.4s
          best try: that drift lasted 2.0 s, slip mean 29° (9-41°), 70% of it in MID
  FAIL  recover 2/5   straight after: 2.2s 2.6s slow slow slow   (spins 0)
DEEP (40-65°)
  PASS  lock    5/5   locked at: 7.9s 7.9s 7.9s 8.1s 7.9s
  PASS  hold    4/5   longest in band: 1.9s 2.3s 3.5s 2.0s 2.5s
          best try: that drift lasted 4.8 s, slip mean 45° (12-65°), 73% of it in DEEP
  PASS  recover 4/5   straight after: slow 2.9s 2.5s 2.4s 2.6s   (spins 0)
RESULT: 5 of 9 tests FAILED
```
Reading: with human timing the car only drifts well deep. Shallow and mid slides die quickly or swing through the band (MID locks only through wrong-band credit adding up). With perfect timing (bot v1) SHALLOW reached 99.7%, so shallow control is timing-sensitive. Recovery from a mid drift is slow (over 3 s in 3 of 5). Not tuned yet; owner to decide the next step.

## Side-view speed bands — Step 3 baseline (2026-12-06)
Game numbers: `resources/side_view/side_tuning.tres`. Bot numbers: `resources/side_view/speed_band_bot_settings.tres`.
Speed model per physics step: `+throttle_accel × (1 − v / max_speed)` on gas, `− coast_decel − drag_per_meter × v²` always, `− brake_decel` on brake (`DSSpeedBand.step_speed`).
Chosen: throttle 6.5 m/s², coast 1.2 m/s², drag 0.0005, brake 8 m/s², max_speed 170 (real top ≈ 123 km/h, 0–100 ≈ 10 s).
Bands 8 km/h wide: LOW 42–50, MID 70–78, HIGH 98–106.
Why "needs attention" (paper numbers at the band centers, km/h per second, gas / no keys):
LOW +12.5 / −4.6, MID +8.1 / −5.1, HIGH +3.6 / −5.8. With no keys the speed falls through a whole band in about 1.5 s; full gas crosses LOW/MID in about 1 s. So you must tap gas about every 1.5 s.
First try (bands 12 km/h, coast 0.5) was too easy: −2.2 km/h/s coasting, the bot needed a key press only every 2–3 s.
Bot (reaction 120–260 ms, min press 80 ms, gas taps around the band center, brake when 4 km/h over), 5 tries per band, hold cap 10 s:
```
LOW  42.0-50.0 km/h: PASS (5/5 tries held 3 s)   longest hold 10.0 s each, in band after 2.8 s, 0.6 key presses/s while holding
MID  70.0-78.0 km/h: PASS (5/5 tries held 3 s)   longest hold 10.0 s each, in band after 5.4 s, 0.7 key presses/s
HIGH 98.0-106.0 km/h: PASS (5/5 tries held 3 s)  longest hold 10.0 s each, in band after 9.9 s, 0.6 key presses/s
BRAKE 100 -> 0 km/h: 40.8 m, 3.0 s
```
The bot watches the speedometer every frame; a human also looks at the road. Feel is still the owner's call.
Look pass (2026-12-06): `pixels_per_meter` 14 → 16, measured from the pack (shop door ≈ 34 px ≈ 2.1 m, garage door ≈ 55 px). The 4.4 m car is now 70 px long and about 22 px tall. Speed physics unchanged; bot result unchanged (all PASS, brake 100 → 0 in 40.8 m).

## Side view: softer launch (2026-12-06)
Owner: "speed rises too evenly, not gradually". Added a gas pedal ramp (`throttle_rise_per_second` 1.5 → full pedal in 0.67 s, `throttle_fall_per_second` 4) and a launch curve (`launch_accel_share` 0.4 of the pull at a standstill, full from `launch_full_kmh` 50). `throttle_accel` 6.5 → 7.5 so the top end stays the same.
Paper, full gas: 0–20 km/h 1.1 → 2.8 s, 0–50 3.3 → 5.1 s, 0–74 5.7 → 7.1 s, 0–100 10.2 → 10.5 s.
Bot: all PASS. LOW holds 9.6–10 s, MID 10 s, HIGH 4.2 s in 4 of 5 tries (10 s in 1); the pedal lag makes HIGH harder to hold. In band after 4.8 s / 7.0 s / 10.4 s. Brake unchanged (40.8 m from 100).

## Side view: speed feel (2026-12-06)
Owner: the speed number rises fine, but the screen does not feel like speeding up. Physics unchanged; added visual cues only:
- Camera look-ahead grows with speed (`camera_lead_per_kmh` 0.6, `camera_lead_response` 1.5/s): the car sits 120 px from the left edge at rest and about 60 px at 100 km/h, so it slides left as it speeds up.
- Body pitch (`pitch_deg_per_mps2` 0.6, max 2.5°, response 6/s): nose up on gas, nose down on brake.
- Speed lines on the road above 30 km/h (`streak_*`); more, longer and faster with speed.
Bot unchanged: all PASS, brake 100 → 0 in 40.8 m.

## Side view: easier launch (2026-12-06)
Owner: build-up now good, but the first moment is a bit sluggish. `launch_accel_share` 0.4 → 0.55, `throttle_rise_per_second` 1.5 → 2.0 (full pedal in 0.5 s).
Paper, full gas: 0–10 km/h 1.8 → 1.2 s, 0–20 2.8 → 2.0 s, 0–50 5.1 → 4.2 s, 0–100 10.5 → 9.6 s.
Bot: all PASS; HIGH longest holds 10 / 10 / 6.1 / 8.2 / 4.1 s. Brake unchanged.

## Side view: Signal Lock 4a (2026-12-06)
Clarity: in the band +1/`clarity_lock_seconds` (3.0) per second; out of the band inside the zone −`clarity_decay_per_second` (0.15) per second (owner: slow fall, not a reset); outside a zone it is kept.
Signals (`signals.tres`, street loop 2300 m; bands mapped from the drift version: DEEP→HIGH, SHALLOW→LOW):
First Contact HIGH 350 m ±90, Harbor Static MID 700 ±70, Concrete Echo LOW 1000 ±50, Switchback HIGH 1450 ±90, LAST TRANSMISSION MID 1900 ±80.
Signal lock bot (same human timing and driver as the speed band bot):
```
LOCK 1/5  First Contact     HIGH at   16.9 s  lap 1  3.0 s in zone  speed 101 km/h
LOCK 2/5  Harbor Static     MID  at   33.8 s  lap 1  3.0 s in zone  speed 71 km/h
LOCK 3/5  Concrete Echo     LOW  at   57.1 s  lap 1  3.2 s in zone  speed 46 km/h
LOCK 4/5  Switchback        HIGH at   74.9 s  lap 1  3.0 s in zone  speed 99 km/h
LOCK 5/5  LAST TRANSMISSION MID  at   96.2 s  lap 1  3.0 s in zone  speed 75 km/h
RESULT: ALL 5 LOCKED in 96.2 s
```
The bot is already in the band when each zone starts (the radio shows the band 200 m ahead), so it locks in the minimum 3 s. Zones last about 6–8 s at band speed, so a player who enters late or drifts out still has room. LAST TRANSMISSION has no opening rule yet (step 4b).
