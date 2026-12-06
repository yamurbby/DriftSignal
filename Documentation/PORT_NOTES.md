# PORT_NOTES — Unreal C++ → Godot GDScript

Source of truth for porting the gameplay logic. Read from `D:\DriftSignal\Source\DriftSignal` on 2026-12-05 (read only).
Units: Unreal works in cm and cm/s; everything below is converted to **meters, km/h, degrees** unless noted. In Godot, 1 unit = 1 m, forward is **-Z**, up is **+Y**.

Numbers marked *(C++ default)* come from the C++ class defaults. The saved Unreal data assets (`DA_Tuning_Default`, etc.) may store other values; those `.uasset` files cannot be read as text. Known saved overrides from `TUNING_NOTES.md` session 3 are listed where relevant.

---

## 1. Drift detection (`UDSDriftComponent`, tick after physics)

Every frame:
1. `speed_kmh` = horizontal speed (ignore vertical) in km/h.
2. **Slip angle**: angle on the ground plane between the car's forward vector and the horizontal velocity, in degrees. Signed: positive = velocity points to the **right** of the nose (Unreal: sign of `Cross(Forward, VelDir).Z`; in Godot with Y up, re-derive the sign and test it).
   - Forced to 0 when `speed_kmh < DriftLowSpeedGripKmh` (5) — stops a stopped car reading ±180°.
3. `moving_backward` = dot(forward, horizontal velocity) < 0. `reverse_gear` = car in reverse. Both block drifting.
4. `is_spinning` = not too slow for slip AND `speed_kmh >= SpinReportMinSpeedKmh` (10) AND `|slip| > DriftSpinAngleDegrees` (90).
5. `can_drift` = not too slow, not too slow to spin, not backward, not reverse, not spinning.
6. Drift flag with hysteresis:
   - not drifting → starts when `speed >= DriftEnterSpeedKmh` (30) AND `|slip| >= DriftEnterAngleDegrees` (12).
   - drifting → stays while `speed >= DriftExitSpeedKmh` (22) AND `|slip| >= DriftExitAngleDegrees` (8).
   - `can_drift` false → not drifting.
7. **Band** (only while drifting, else NONE):
   | Band | Min° | Max° |
   |---|---|---|
   | SHALLOW | 8 | 22 |
   | MID | 22 | 40 |
   | DEEP | 40 | 65 |
   - Band hysteresis `DriftBandHysteresisDegrees` = 2: the current band is kept while `|slip|` is inside it ± 2°.
   - Otherwise checked deepest first (DEEP, MID, SHALLOW), so a shared edge belongs to the deeper band.
   - Above 65° and below 90° while drifting → NONE (HUD shows "OVER").
8. Signals: `drift_started`, `drift_ended`, `band_changed(band)`.

Debug readout format (useful to keep): `slip +23.4 deg  64 km/h  DRIFT  MID`.
Telemetry CSV columns (optional later): `time,speed_kmh,slip_deg,state,band,steer_input,throttle_input,handbrake,assist_accel,drift_id,target_deg,signal_id,clarity,pos_x,pos_y`.

### Godot port status (step 2, 2026-12-05)
- Ported as `scripts/ds_drift_detector.gd` (`DSDriftDetector`, child of the car). All numbers above live in `resources/vehicle_tuning.tres`.
- One deliberate change: driving in reverse never reports SPIN (the C++ did above 10 km/h, which would cost a Clarity spin penalty).
- Godot slip sign checked headless: steering right gives negative slip (velocity to the left of the nose), as in Unreal.

## 2. Drift assist (`UDSDriftAssistComponent`, tick before physics) — "v7" controller

> **Not ported** (owner decision 2026-12-05). In Godot the slip angle comes only from the tire model in `ds_car.gd`. This section stays as history and as a reference if a light helper is wanted later.

Applied as **yaw acceleration** (rad/s², torque with acceleration change) plus a speed-retention force. In Godot this maps to `angular_velocity` changes / `apply_torque` on a RigidBody3D, or direct yaw-rate changes on an arcade body.

**Handbrake initiation window**
- On a fresh handbrake press with `speed >= HandbrakeDriftMinSpeedKmh` (25; saved asset may say 30):
  - if steering ≠ 0: kick sign = sign(steer), window = `HandbrakeDriftWindowSeconds` (0.4 s);
  - else, once: if `|yaw_rate| >= HandbrakeYawKickDeadzone` (0.2 rad/s): kick sign = sign(yaw rate), open the window.
- During the window: rear grip × `HandbrakeRearGripMultiplier` (0.2), yaw accel += sign × `HandbrakeYawKick` (1.5 rad/s²).
- The window runs out even if the key is held (handbrake is a trigger, not a state).
- While drifting with handbrake held, handbrake brake torque is set to 0 (so it doesn't kill speed). `HandbrakeStrength` 1 *(C++ default)*, **0.3 saved** (session 3).

**Sustain / exit** (rear grip)
- `holding` = throttle > `DriftSustainThrottle` (0.5) OR handbrake held.
- While drifting: holding → sustain on. Exit latches when any of:
  - speed < `DriftExitSpeedKmh` (22),
  - sustain was on and both throttle & handbrake released for `InputReleaseExitSeconds` (0.4 s),
  - counter-steer held for `CounterSteerExitSeconds` (0.6 s).
  - Counter-steer = `|steer| >= SteerNeutralThreshold` (0.2) and steer has the **same sign as slip**.
- Rear grip scale: initiation window → 0.2; sustaining → `DriftRearGripMultiplier` (0.6); otherwise eases back to 1 at rate `(1 − 0.6) / ExitRecoverySeconds (0.4)` per second.

**Angle controller** (keyboard picks the band)
- While sustaining, desired |slip|:
  - no steer (|steer| < 0.2) → `MidTargetDegrees` 30
  - steering into the slide → `DeepTargetDegrees` 50
  - counter-steering → `ShallowTargetDegrees` 15
- Not sustaining → desired 0.
- The target moves at `TargetBlendSpeed` (90°/s) toward the desired value; sign follows the current slip side.
- If `|slip| > DriftSpinCorrectionDegrees` (80): yaw accel = sign(slip) × MaxYawAccel (pull out of the spin).
- Else if sustaining (or exit latched): `yaw_accel = (P × (slip − target) + D × slip_rate) × DriftAssistStrength`
  - `DriftAngleProportional` P = 0.25 (rad/s² per degree), `DriftAngleDerivative` D = 0.02.
  - `DriftAssistStrength` 0.35 *(C++ default)*, **0.6 saved** (session 3).
- Total yaw accel clamped to ±max(`DriftAssistMaxYawAcceleration`, |HandbrakeYawKick|). Max yaw accel 2.5 *(C++ default)*, **5 saved**.
- Positive yaw acceleration = nose turns right (Unreal convention). Check the sign in Godot.
- Unused by v7 but still in the asset: `DriftAssistTargetAngleDegrees` 18, `DriftAssistFullEffectDegrees` 25, `DriftAssistYawDamping` 3 (**5 saved**), `DriftAssistCounterSteer` 0.05.

**Speed retention** (keeps a drift alive on keyboard)
- While drifting and not spinning: `scale = min(max(throttle, handbrake) × strength × DriftSpeedRetention (1.5), 1)`.
- The speed lost since the last frame × scale is pushed back along the velocity. The car never gains speed from it.

**Steering input smoothing**: `SteeringRampUpSpeed` 2.0 /s away from center, `SteeringRampDownSpeed` 3.5 /s back. Handbrake ramp 8 / 8 /s.

Telemetry results (from `TUNING_NOTES.md`): v7 gave median drift 2.4 s, longest 4.2 s, 10 drifts, 1 spin. Goal was median ≥ 2.5 s and ≥ 80% clean exits.

> The Godot car will not be Chaos Vehicles. Port the **behavior** (bands, held angle, handbrake trigger, sustain, speed retention), not the exact physics. Expect to retune.

## 3. Clarity (`FDSClarityMath::Step`, pure function)

Inputs per frame: `dt`, `is_drifting`, `is_spinning`, `current_band`, `required_band`, `lock_seconds`, `decay_per_second`, `wrong_band_rate`, `spin_penalty`, `spin_started` (true only on the first frame of a spin).

```
if is_drifting and not is_spinning:
    correct = required_band != NONE and current_band == required_band
    rate = 1.0 if correct else max(0, wrong_band_rate)
    if lock_seconds <= 0: return 1.0 if rate > 0 else clamp(clarity, 0, 1)
    clarity += (dt / lock_seconds) * rate
elif spin_started:
    clarity -= max(0, spin_penalty)          # once per spin, no decay that frame
else:
    clarity -= max(0, decay_per_second) * dt
return clamp(clarity, 0, 1)
```
- A drift never decays clarity (even a wrong-band one adds).
- Signal data defaults: `LockSeconds` 2.0, `WrongBandRate` 0.4, `ClarityDecayPerSecond` 0.1, `SpinPenalty` 0.25.
- Unit tests that existed (and passed earlier): Clamps, CorrectBand, SpinPenalty, WrongBand — rewrite them as headless GDScript tests.

## 4. Signal zone (`ADSSignalZone`)

- Sphere trigger of `radius`. The player inside → zone is "occupied".
- **Auto-scan on enter** (`bAutoScanOnEnter` true): entering reveals the zone (ground ring sweeps in, lights on, band shows). Clarity only rises after the scan.
- Clarity steps only if: not locked, scanned, player inside, and the zone is not "too weak".
- **Too weak**: a LAST TRANSMISSION zone refuses the scan/lock until every other named signal is locked. HUD prompt: "SIGNAL TOO WEAK — LOCK N MORE".
- `spin_started` = spinning now and not spinning last frame (tracked per zone; reset when the player leaves).
- Clarity ≥ 1 → **Lock**: clarity = 1, play the lock fragment once (non-spatial), notify the signal manager, save.
- Only the **closest occupied zone** is the "observed" one (drives HUD and music ducking).
- Leaving the zone: clarity is kept (no reset), observed signal cleared.
- Procedural static volume: `falloff = max(radius × 1.25, 1 m)`, `near = clamp(1 − distance / falloff, 0, 1)`, `volume = near²`. Static fades out as clarity rises (asset audio: static vol = 1 − clarity, clear vol = clarity).
- Procedural radio constants (C++ `UDSProceduralRadio`): 22050 Hz, carrier 520 Hz, chirp 0.4 s, wobble 3.5 Hz ± 8 Hz. On Web prefer a looped noise sample + filter over generating PCM each frame.
- Look (later step): tall whitish-blue light column at the zone center; dim dashed ground ring before the scan; locked → column off, electric blue ring stays.

## 5. The five signals (graybox builder)

Positions are Unreal meters (X forward, Y right, Z up) on the old graybox map — layout reference only.

| # | Name | Band | Radius m | Lock s | Unreal pos (m) | Last |
|---|---|---|---|---|---|---|
| 1 | First Contact | DEEP | 38 | 2.0 | (48, 0, 1) | no |
| 2 | Harbor Static | MID | 32 | 2.0 | (182, 40, 1) | no |
| 3 | Concrete Echo | SHALLOW | 34 | 2.0 | (195, −110, 1) | no |
| 4 | Switchback | DEEP | 34 | 2.0 | (5, 150, 20.2) hillside | no |
| 5 | LAST TRANSMISSION | MID | 29 | 2.0 | (−260, 180, 31) | **yes** |

Ending text (LAST TRANSMISSION):
> If you can hear this, the night shift is over.
> You found every voice I left in this city.
> The signal was never in the radio.
> It was in the way you drove.

Voice lines per signal: see `AUDIO_PLAN.md`.

## 6. Signal rules / manager (`FDSSignalRules`, `UDSSignalSubsystem`)

- `can_lock_last_transmission(others, others_locked)` = `others_locked >= max(0, others)`.
- Count: registered = named signals; locked counts only ids that are also registered.
- Ending state: IDLE → SHOWING on the first new lock of a last transmission; SHOWING → DISMISSED on dismiss; reset → IDLE. A second last-id lock does not replay.
- Save: list of locked signal ids (Unreal slot `DriftSignalSignals`). In Godot: `user://` file (works on Web via IndexedDB).
- Dev commands worth porting later: Goto N, ResetSignals, UnlockAll, Lock (current zone), Respawn.

## 7. Music director (`ADSMusicDirector`, `UDSMusicSettings`)

- 4 stems started together, all looping in sync: `other` (pads), `bass`, `drums`, `piano`. Stem *i* fades in when `locked_count >= LocksNeeded` (1, 2, 3, 4). LAST TRANSMISSION counts as a lock too.
- Stem volume = `MasterVolume (0.8) × layer.Volume (1) × layer_gain × duck × ending_gain`.
- `layer_gain` moves toward its target at `1 / LayerFadeSeconds (4)` per second.
- `duck` moves at `1 / DuckFadeSeconds (0.8)` per second toward:
  - `FragmentShare` 0.3 while a lock fragment plays,
  - else `InZoneShare` 0.5 while inside an unlocked observed zone,
  - else 1.
- Title / frequencies screen: only stem 0 at `TitleFirstStemShare` 0.35, others 0.
- Ending: every stem target 1; `ending_gain` → `EndingShare` (1.0) at `1 / EndingFadeSeconds (6)` per second.
- Measured in Unreal: locks 1–3 brought stems in at 0.8; duck 0.4 in zone, 0.24 under fragment (= 0.8 × share).
- Stems are 120 s, 92 BPM, A minor (see `AUDIO_PLAN.md`). In Godot use `AudioStreamOggVorbis` with loop on; keep players in sync by starting them in the same frame (or `AudioStreamSynchronized` if available in 4.7 — not checked yet).

## 8. Recovery (`UDSRecoveryComponent`)

- Flipped: `up · world_up < FlipUpDot` (0.3) while slower than `FlipMaxSpeedKmh` (15) for `FlipSeconds` (2) → respawn.
- Fell: center below `FallBelowZMeters` (−1.2; sea at −1.5) for `FallSeconds` (0.4) → respawn.
- Respawn on the nearest road point, `RespawnLiftMeters` 1.2 up, fade `RespawnFadeSeconds` 0.6, then `RespawnGraceSeconds` 1.5 before auto checks again. Manual key: R.

## 9. Input (keyboard)

WASD / arrows to drive, Space = handbrake, R = respawn, E = scan (only if auto-scan is off), Esc = pause, Enter = menu confirm.
