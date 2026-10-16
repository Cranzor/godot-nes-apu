extends APUChannel
class_name APUPulse

var duty_cycle: String
var sweep_enabled: bool
var sweep_period: int
var sweep_negate: bool
var sweep_shift: int
var sweep_silence: bool

var sweep_clock_counter: int
var sweep_reload_flag: bool
var sweep_target_period: int
var change_amount: int
var is_pulse_1: bool = false


func clock() -> void:
	clock_sequencer_timer()
	if sequencer_timer < 0:
		sequencer_timer = period
		phase += 1
		if phase > 7: phase = 0


func half_frame() -> void:
	super()
	
	update_sweep_target_period()

	if sweep_clock_counter == 0 and sweep_enabled and sweep_shift != 0 and sweep_target_period < 0x7ff:
		period = sweep_target_period
		
	if sweep_clock_counter == 0 or sweep_reload_flag:
		sweep_clock_counter = sweep_period
		sweep_reload_flag = false
	else: sweep_clock_counter -= 1


func update_sweep_target_period() -> void:
	change_amount = period >> sweep_shift
	if sweep_negate:
		change_amount = -change_amount
		if is_pulse_1: change_amount -= 1
	sweep_target_period = period + change_amount
	if sweep_target_period < 0: sweep_target_period = 0


func get_sample() -> int:
	if enabled == 0 or length_counter == 0 or period < 8 or sweep_target_period > 0x7ff:
		return 0
	
	var val: int = 0
	if period > 0: val = int(duty_cycle[phase])
	
	var output_vol: int
	if constant_volume: output_vol = volume
	else: output_vol = envelope_decay_level_counter
	
	return val * output_vol


func set_duty_cycle(value: String) -> void:
	var bin_value: String = BinOps.get_string_of_bits(value, 6, 7)
	var new_duty_cycle: String
	match bin_value:
		"00" : new_duty_cycle = "01000000"
		"01" : new_duty_cycle = "01100000"
		"10" : new_duty_cycle = "01111000"
		"11" : new_duty_cycle = "10011111"
	
	duty_cycle = new_duty_cycle


func set_period() -> void:
	var prev_period: int = period
	super()
	if period != prev_period: phase = 0
	sequencer_timer = period + 1
	update_sweep_target_period()


func set_sweep(value) -> void:
	sweep_enabled = BinOps.get_value_of_bits(value, 7, 7)
	sweep_period = BinOps.get_value_of_bits(value, 4, 6)
	sweep_negate = BinOps.get_value_of_bits(value, 3, 3)
	sweep_shift = BinOps.get_value_of_bits(value, 0, 2)
	
	sweep_reload_flag = true
