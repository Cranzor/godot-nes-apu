extends APUChannel
class_name APUPulse

var duty_cycle: String
var sweep_enabled: bool
var sweep_period: int
var sweep_negatie: bool
var sweep_shift: int
var phase: int


func clock() -> void:
	clock_sequencer_timer()
	if sequencer_timer < 0:
		sequencer_timer = period
		phase += 1
		if phase > 7: phase = 0


func get_sample() -> int:
	var val: int = 0
	if period > 0: val = int(duty_cycle[phase])
	return val * volume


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
