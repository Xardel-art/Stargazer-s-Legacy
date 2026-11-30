extends Node

## Water-owned signal contract. New signals go through the Project Bible first.

signal combat_started(zone_id, encounter_id)
signal combat_ended(result)
signal strain_changed(value, state)
signal aura_changed(pct, aura_state)
signal power_changed(power)
signal atb_ready(unit_id)
signal tod_changed(period)
signal zone_entered(zone_id)
signal cluster_pressure_changed(density, resistance, band)
signal monolith_cleared(cluster_id)
signal breakthrough_resolved(wall, success)
signal save_requested
signal save_completed(ok)
