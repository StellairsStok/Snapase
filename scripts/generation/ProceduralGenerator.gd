class_name ProceduralGenerator
extends Node

## Encapsulates cellular automata and random walk algorithms
## for procedural level generation.
## Accepts life-stage parameters and outputs tile map data.

const CELL_EMPTY := 0
const CELL_GREY_MATTER := 1
const CELL_OBSTACLE := 2
const CELL_NEURON_SPAWN := 3


func generate_map(
	age_stage: GameManagerClass.LifeStage,
	stress_level: float,
	plasticity_rate: float,
	grid_size: Vector2i = Vector2i(30, 17)
) -> Dictionary:
	var map_data: Dictionary = {
		"cells": [],
		"neuron_spawns": [],
		"grid_size": grid_size,
	}

	# Phase 1: Initialize with FastNoiseLite
	var noise := FastNoiseLite.new()
	noise.seed = randi()
	noise.frequency = _get_frequency_for_stage(age_stage)

	var cells: Array[Array] = []
	for x in range(grid_size.x):
		var column: Array[int] = []
		for y in range(grid_size.y):
			var noise_val := noise.get_noise_2d(float(x), float(y))
			if noise_val > (0.3 - stress_level * 0.2):
				column.append(CELL_GREY_MATTER)
			else:
				column.append(CELL_EMPTY)
		cells.append(column)

	# Phase 2: Cellular automata smoothing (organic grey matter boundaries)
	cells = _cellular_automata_pass(cells, grid_size, 4)

	# Phase 3: Random walk to carve navigable pathways
	cells = _random_walk_carve(cells, grid_size, plasticity_rate)

	# Phase 4: Place neuron spawn points in empty cells
	var spawns := _place_neuron_spawns(cells, grid_size, age_stage)

	map_data["cells"] = cells
	map_data["neuron_spawns"] = spawns
	return map_data


func _get_frequency_for_stage(stage: GameManagerClass.LifeStage) -> float:
	match stage:
		GameManagerClass.LifeStage.INFANCY: return 0.08
		GameManagerClass.LifeStage.CHILDHOOD: return 0.06
		GameManagerClass.LifeStage.ADOLESCENCE: return 0.05
		GameManagerClass.LifeStage.ADULTHOOD: return 0.04
		GameManagerClass.LifeStage.AGING: return 0.07
	return 0.05


func _cellular_automata_pass(
	cells: Array[Array], grid_size: Vector2i, iterations: int
) -> Array[Array]:
	for _i in range(iterations):
		var new_cells: Array[Array] = cells.duplicate(true)
		for x in range(grid_size.x):
			for y in range(grid_size.y):
				var neighbors := _count_neighbors(cells, x, y, grid_size)
				if neighbors > 4:
					new_cells[x][y] = CELL_GREY_MATTER
				elif neighbors < 3:
					new_cells[x][y] = CELL_EMPTY
		cells = new_cells
	return cells


func _count_neighbors(
	cells: Array[Array], cx: int, cy: int, grid_size: Vector2i
) -> int:
	var count := 0
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			var nx := cx + dx
			var ny := cy + dy
			if nx < 0 or nx >= grid_size.x or ny < 0 or ny >= grid_size.y:
				count += 1  # Treat out-of-bounds as filled
			elif cells[nx][ny] == CELL_GREY_MATTER:
				count += 1
	return count


func _random_walk_carve(
	cells: Array[Array], grid_size: Vector2i, plasticity: float
) -> Array[Array]:
	var walk_length := int(grid_size.x * grid_size.y * plasticity * 0.3)
	var pos := Vector2i(grid_size.x / 2, grid_size.y / 2)
	var directions := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

	for _step in range(walk_length):
		cells[pos.x][pos.y] = CELL_EMPTY
		var dir: Vector2i = directions[randi() % 4]
		pos += dir
		pos.x = clampi(pos.x, 1, grid_size.x - 2)
		pos.y = clampi(pos.y, 1, grid_size.y - 2)
	return cells


func _place_neuron_spawns(
	cells: Array[Array], grid_size: Vector2i,
	stage: GameManagerClass.LifeStage
) -> Array[Vector2i]:
	var spawn_count := 5 + int(stage) * 3  # More spawns in later stages
	var spawns: Array[Vector2i] = []
	var attempts := 0

	while spawns.size() < spawn_count and attempts < 1000:
		var x := randi() % grid_size.x
		var y := randi() % grid_size.y
		if cells[x][y] == CELL_EMPTY:
			cells[x][y] = CELL_NEURON_SPAWN
			spawns.append(Vector2i(x, y))
		attempts += 1
	return spawns
