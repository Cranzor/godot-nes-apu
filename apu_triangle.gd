extends APUChannel
class_name APUTriangle

const SEQUENCE: Array = [15, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1, 0, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]

var linear_counter_load: int
var linear_counter_reload_flag: bool
var linear_counter: int


func clock() -> void:
	if linear_counter > 0:
		clock_sequencer_timer()
		if sequencer_timer < 0:
			sequencer_timer = period
			phase += 1
			if phase > 31: phase = 0


func get_sample() -> int:
	return SEQUENCE[phase]


func quarter_frame() -> void:
	linear_counter -= 1
	linear_counter = clampi(linear_counter, 0, linear_counter_load)


func set_linear_counter_load(value: String) -> void:
	linear_counter_load = value.hex_to_int()


func set_period() -> void:
	super()
	sequencer_timer = period + 1
