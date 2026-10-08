extends Node
class_name APUChannel

# register values
var length_counter_halt: bool
var constant_volume: bool
var volume: int
var timer_low: String
var timer_high: String
var length_counter_load: int

# other values
var sequencer_timer: int
var period: int


func get_sample() -> int:
	return 0


func clock_sequencer_timer() -> void:
	sequencer_timer -= 1
