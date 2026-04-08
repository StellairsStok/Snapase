class_name NeurotransmitterManagerClass
extends Node

## Monitors the global neurochemical environment.
## Controls concentration thresholds and buff/debuff multipliers
## for Dopamine, Serotonin, and Cortisol.

signal dopamine_changed(value: float)
signal serotonin_changed(value: float)
signal cortisol_changed(value: float)
signal chemical_threshold_reached(chemical: String, level: String)

enum Chemical { DOPAMINE, SEROTONIN, CORTISOL }

const MAX_CONCENTRATION := 100.0
const DECAY_RATES := {
	Chemical.DOPAMINE: 2.0,
	Chemical.SEROTONIN: 1.0,
	Chemical.CORTISOL: 0.5,
}
const BASELINES := {
	Chemical.DOPAMINE: 50.0,
	Chemical.SEROTONIN: 50.0,
	Chemical.CORTISOL: 20.0,
}
const THRESHOLDS := {
	"low": 25.0,
	"medium": 50.0,
	"high": 75.0,
	"critical": 90.0,
}

var concentrations: Dictionary = {
	Chemical.DOPAMINE: 50.0,
	Chemical.SEROTONIN: 50.0,
	Chemical.CORTISOL: 20.0,
}


func _process(delta: float) -> void:
	for chem: int in concentrations:
		var decay: float = DECAY_RATES.get(chem, 1.0)
		var baseline: float = BASELINES.get(chem, 50.0)
		var current: float = concentrations[chem]
		concentrations[chem] = move_toward(current, baseline, decay * delta)

	dopamine_changed.emit(concentrations[Chemical.DOPAMINE])
	serotonin_changed.emit(concentrations[Chemical.SEROTONIN])
	cortisol_changed.emit(concentrations[Chemical.CORTISOL])


func add_chemical(chem: Chemical, amount: float) -> void:
	concentrations[chem] = clampf(concentrations[chem] + amount, 0.0, MAX_CONCENTRATION)
	_check_thresholds(chem)


func get_speed_multiplier() -> float:
	## Dopamine affects signal transmission speed (0.5x to 2.0x).
	var dopamine_level: float = concentrations[Chemical.DOPAMINE]
	return remap(dopamine_level, 0.0, 100.0, 0.5, 2.0)


func get_stress_level() -> float:
	## Returns cortisol as a 0.0-1.0 normalized stress value.
	return concentrations[Chemical.CORTISOL] / MAX_CONCENTRATION


func get_plasticity_bonus() -> float:
	## Serotonin provides a plasticity bonus for synapse formation (0.8x to 1.5x).
	var serotonin_level: float = concentrations[Chemical.SEROTONIN]
	return remap(serotonin_level, 0.0, 100.0, 0.8, 1.5)


func _check_thresholds(chem: Chemical) -> void:
	var value: float = concentrations[chem]
	var chem_name := Chemical.keys()[chem]
	for level: String in THRESHOLDS:
		if value >= THRESHOLDS[level]:
			chemical_threshold_reached.emit(chem_name, level)
