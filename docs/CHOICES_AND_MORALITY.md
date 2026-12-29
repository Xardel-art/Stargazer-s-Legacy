# Story choices and hidden morality

Saint-Caelum scenes can offer 2–4 protagonist choices. The buttons never show numbers. Each pick shifts a hidden `world.morality` value stored in the save.

## Morality

File: `data/aquarius/morality.json`

- `start`: opening value (the boy is raised kindly).
- `bounds`: clamp, usually `-100` to `100`.
- `bands.good_min` / `bands.evil_max`: good, mixed, and evil ranges.
- `lines`: optional flavour keyed by band (`good` / `mixed` / `evil`).
- Runtime helpers live in `src/m4/morality_rules.gd`.

The Status tab may show a short indicator sentence. It does not show the number.

Example hooks (already wired):

- `kind_heart` — good band, small bonus HP.
- `cold_edge` — evil band, small STR bump.
- `held_middle` — mixed band.

## Choice scenes

File: `data/aquarius/choices.json`

Each scene:

```json
{
  "id": "v1_share_loaf",
  "trigger": "loaf_taken",
  "stage": "v1",
  "speaker": "You",
  "prompt": "The loaf is still warm. What do you do?",
  "flavor_key": "aftermath",
  "options": [
    { "id": "share", "label": "Take it to Cinderella.", "morality": 8, "reply": "You wrap the loaf and head for the yard." }
  ]
}
```

- `trigger` is the gameplay moment that opens the scene (`loaf_taken`, `first_slate`, `v2_start`, `aftermath_intro`, `medallion`, `situla_arrive`).
- `stage` must match `world.prologue_stage` when set.
- `options` should be 2–4 rows. `label` is player-facing. `morality` is the hidden delta.
- Optional `reply_good` / `reply_mixed` / `reply_evil` override `reply` after the shift.
- `ChoiceRules.apply(session, scene_id, index)` records `world.choice_log` and updates morality.

Write the bitter surface and the buried kindness as separate options. Do not print the morality delta on the button.
