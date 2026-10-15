extends APUChannel
class_name APUNoise

var linear_feedback_shift_register: int = 1
var mode: int
var feedback_output: int


func get_sample() -> int:
	if length_counter <= 0: return 0
	
	var output_vol: int
	if constant_volume: output_vol = volume
	else: output_vol = envelope_decay_level_counter
	
	return feedback_output * output_vol


func set_mode(value: String) -> void:
	mode = BinOps.get_value_of_bits(value, 7, 7)


func set_noise_period(value: String) -> void:
	var val: int = BinOps.get_value_of_bits(value, 0, 3)
	var periods: PackedInt32Array = [4, 8, 16, 32, 64, 96, 128, 160, 202, 254, 380, 508, 762, 1016, 2034, 4068]
	period = periods[val]


func shift_register_clock() -> void:
	var bit_0: int = (linear_feedback_shift_register & (1 << 0)) >> 0
	var bit_1: int = (linear_feedback_shift_register & (1 << 1)) >> 1
	var bit_6: int = (linear_feedback_shift_register & (1 << 6)) >> 6

	if mode: feedback_output = bit_0 ^ bit_6
	else: feedback_output = bit_0 ^ bit_1

	linear_feedback_shift_register = linear_feedback_shift_register>>1
	
	if feedback_output == 1: linear_feedback_shift_register = linear_feedback_shift_register | (1 << 14)
	else: linear_feedback_shift_register = linear_feedback_shift_register & ~(1 << 14)
