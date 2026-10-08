extends Node
class_name BinOps


static func get_value_of_bits(hex_value: String, start: int, end: int) -> int: # 7 is leftmost bit, 0 is rightmost bit
	var bin_chars: String = get_string_of_bits(hex_value, start, end)
	return bin_chars.bin_to_int()


static func get_string_of_bits(hex_value: String, start: int, end: int) -> String: # 7 is leftmost bit, 0 is rightmost bit
	var reverse_values: PackedInt32Array = [7, 6, 5, 4, 3, 2, 1, 0]
	var adjusted_start: int = reverse_values[end]
	var adjusted_end: int = reverse_values[start]
	
	var bin_value: String = String.num_int64(hex_value.hex_to_int(), 2).pad_zeros(8)
	var target_bits: String = bin_value.substr(adjusted_start, adjusted_end - adjusted_start + 1)
	return target_bits
