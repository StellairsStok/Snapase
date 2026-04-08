class_name GameManagerClass
extends Node

## Manages macro game state: life stages, ATP metabolic energy pool,
## level transitions, and the core survival loop.

signal stage_changed(new_stage: int)
signal atp_changed(new_value: float)
signal atp_depleted
signal game_over

enum LifeStage {
	INFANCY,
	CHILDHOOD,
	ADOLESCENCE,
	ADULTHOOD,
	AGING,
}

# --- Configuration ---
const ATP_MAX := 1000.0
const ATP_REGEN_RATES := {
	LifeStage.INFANCY: 5.0,
	LifeStage.CHILDHOOD: 4.0,
	LifeStage.ADOLESCENCE: 3.0,
	LifeStage.ADULTHOOD: 2.0,
	LifeStage.AGING: 1.0,
}
const METABOLIC_TICK_INTERVAL := 1.0  # seconds

# --- State ---
var current_stage: LifeStage = LifeStage.INFANCY
var atp_pool: float = ATP_MAX
var is_game_over: bool = false

# Tracks active axon paths and their per-second ATP drain
var _active_axon_costs: Dictionary = {}  # key: node instance_id, value: float cost
var _metabolic_timer: float = 0.0


func _ready() -> void:
	set_process(true)


func _process(delta: float) -> void:
	if is_game_over:
		return
	_metabolic_timer += delta
	if _metabolic_timer >= METABOLIC_TICK_INTERVAL:
		_metabolic_timer -= METABOLIC_TICK_INTERVAL
		_metabolic_tick()


func _metabolic_tick() -> void:
	# Drain ATP from all active axon paths
	var total_drain := 0.0
	for cost in _active_axon_costs.values():
		total_drain += cost

	# Apply natural regeneration based on life stage
	var regen: float = ATP_REGEN_RATES.get(current_stage, 2.0)
	atp_pool = clampf(atp_pool - total_drain + regen, 0.0, ATP_MAX)
	atp_changed.emit(atp_pool)

	if atp_pool <= 0.0:
		atp_depleted.emit()


func register_axon(axon_id: int, cost_per_second: float) -> void:
	_active_axon_costs[axon_id] = cost_per_second


func unregister_axon(axon_id: int) -> void:
	_active_axon_costs.erase(axon_id)


func consume_atp(amount: float) -> bool:
	if atp_pool >= amount:
		atp_pool -= amount
		atp_changed.emit(atp_pool)
		return true
	return false


func advance_stage() -> void:
	var next_index: int = current_stage + 1
	if next_index <= LifeStage.AGING:
		current_stage = next_index as LifeStage
		stage_changed.emit(current_stage)


func get_stage_name() -> String:
	match current_stage:
		LifeStage.INFANCY: return "Infancy"
		LifeStage.CHILDHOOD: return "Childhood"
		LifeStage.ADOLESCENCE: return "Adolescence"
		LifeStage.ADULTHOOD: return "Adulthood"
		LifeStage.AGING: return "Aging"
	return "Unknown"


func trigger_game_over() -> void:
	is_game_over = true
	game_over.emit()
