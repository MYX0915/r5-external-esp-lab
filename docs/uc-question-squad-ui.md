# Highlight System: Squad Panel / Minimap Side Effects — Questions for UC

## Context

Build: `R5pc_r5-310_J40_CL11775409_FSv31_0_2026_11_18` (DX12)
Method: BYOVD kernel driver (kdmapper), arbitrary R/W, no DLL injection.

**What works:** through-wall colored model outline on enemy players.

Per-entity writes:

```c
+0x340  m_iTeamNum              = localTeam          // force into friendly highlight branch
+0x2A0  m_highlightGenericContexts[0..3] = {0x32, 0x32, 0xFF, 0x08}
+0x2A8  m_highlightFocused      = 3
+0x2AC  m_highlightFadeDuration = 1.0f
+0x2B4  m_highlightFadeParity  ^= 1                    // only when row changes
```

Table row 50 (native, `functionBits = 0xC040670F`, `DrawFunc/visibility = 8`, color `(1.0, 0.1, 0.0)`).
Result: enemies get an orange silhouette that renders through walls.

---

## The problem

`m_iTeamNum` is the only gate for the friendly highlight branch, so changing it has side effects in two UI systems.

### 1. Squad panel (left side, 4-slot teammate list)
- Every spoofed enemy is added as a squad member
- Entries are visually identical to real teammates (same frame, color, health-bar style)
- Panel goes from 3 entries to 10-30 entries
- Entries appear/disappear as enemies cross my 300 m spoofing radius
- Real teammates get pushed around in the list
- I cannot tell which entries are my actual teammates

### 2. Minimap + full map (press M)
- Every spoofed enemy shows up as a friendly marker
- Up to ~30 fake friendly markers at once
- Markers pop in/out as enemies cross the 300 m boundary
- I cannot find my 2 real teammates on the map

---

## Already ruled out

| Attempt | Result |
|---|---|
| Not writing `m_iTeamNum` | Nothing renders at all |
| Writing only `m_highlightTeamIndex` (+0x1D4) / `m_highlightTeamBits` (+0x1E4) | No effect; post-gather filters, do not switch render branch |
| Rows without `postProcess` bit (byte3 == 0x40): rows 82 / 70 / 63 | Only UI marker changes color; model outline never renders |
| Adding `postProcess` bit to row 70 (0x40 -> 0xC0) | Still no model outline |
| Cloning a row into a free slot (row 100+) | Engine ignores it |
| Distance-limiting the spoof to 300 m | Reduces fake entry count, does not fix confusion |

---

## Questions

1. Is there any field or flag that gates only the highlight render branch, without affecting squad-panel / minimap registration? Something like a per-entity highlight-team override, or a bit that suppresses squad registration while keeping the highlight path active.

2. Does the squad panel read `m_iTeamNum` live, or does it read from a `SquadManager` member array populated at registration time? If it is an array, can I safely null out a spoofed enemy's entry and keep the glow working? A `g_pSquadManager` offset for this build would help.

3. Is there a `m_bRegisteredToSquad` / `squadRegistered` boolean I could clear after writing the team number? Critically — does the highlight pipeline depend on that registration state? If yes, clearing it would kill the glow too.

4. Is there a way to detect "is this entity actually my teammate" client-side that is immune to a local `m_iTeamNum` write? e.g. a replicated original team value, or a squad-slot index. If such a value exists I can at least recolor the panel entries from my own overlay.

---

## Preference

A memory read/write answer, not a hook. I have arbitrary R/W from ring 0, so "read field X at offset Y" or "clear flag at offset Y" is directly usable. No full code needed — offset names and semantics are enough.

## Current mitigation

```c
#define ROW_ENEMY    50      // native, 0xC040670F, vis=8, orange, through-wall
#define ROW_DOWN     50      // same (row 70 lacks postProcess and falls back to blue)
#define MAX_DIST     30000.f // 300 m spoof radius
// teammates: skipped entirely, keep native blue outline
```
