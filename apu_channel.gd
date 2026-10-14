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
var length_counter: int
var phase: int
var enabled: int = 1

var envelope_start_flag: int
var envelope_divider: int
var envelope_decay_level_counter: int


func clock() -> void:
	pass


func get_sample() -> int:
	return 0


func quarter_frame() -> void:
	if not envelope_start_flag:
		envelope_divider -= 1
	else:
		envelope_start_flag = false
		envelope_decay_level_counter = 15
		envelope_divider = volume + 1
	
	if envelope_divider == 0:
		envelope_divider = volume + 1
		
		if envelope_decay_level_counter > 0:
			envelope_decay_level_counter -= 1
		elif length_counter_halt: # length_counter_halt is same value as loop flag
			envelope_decay_level_counter = 15


func half_frame() -> void:
	if not length_counter_halt:
		length_counter -= 1
		length_counter = clampi(length_counter, 0, 254)


func get_raw_period(low_raw_period: String, high_raw_period: String) -> int:
	var low: String = BinOps.get_string_of_bits(low_raw_period, 0, 7)
	var high: String = BinOps.get_string_of_bits(high_raw_period, 0, 2)
	var combined: String = high + low
	
	return combined.bin_to_int()


func clock_sequencer_timer() -> void:
	sequencer_timer -= 1


func set_length_counter_halt(value: String) -> void: # pulse and noise use this as is, but triangle overrides it
	var val: int = BinOps.get_value_of_bits(value, 5, 5)
	if val: length_counter_halt = true
	else: length_counter_halt = false


func set_constant_volume(value: String) -> void:
	var val: int = BinOps.get_value_of_bits(value, 4, 4)
	if val: constant_volume = true
	else: constant_volume = false


func set_volume(value: String) -> void:
	volume = BinOps.get_value_of_bits(value, 0, 3)


func set_period() -> void:
	period = get_raw_period(timer_low, timer_high)


func set_length_counter(value: String) -> void:
	var length_counter_index = BinOps.get_value_of_bits(value, 3, 7)
	var length_counter_table: Array = [10, 254, 20, 2, 40, 4, 80, 6, 160, 8, 60, 10, 14, 12, 26, 14, 12, 16, 24, 18, 48, 20, 96, 22, 192, 24, 72, 26, 16, 28, 32, 30]
	length_counter = length_counter_table[length_counter_index]


func reset_length_counter() -> void:
	if not enabled: length_counter = 0
