extends Node
class_name FileParser

static var file_path: String


static func set_file_path(file: PackedStringArray) -> void:
	file_path = file[0]


static func get_initial_state() -> Dictionary:
	var file_content: String = FileAccess.open(file_path, FileAccess.READ).get_as_text()
	var state_and_write_data: PackedStringArray = file_content.split(",")
	var state: String = state_and_write_data[0].strip_edges(true, true)
	var state_split: PackedStringArray = state.split("\r") # TODO: replace newline checks with something else to prevent platform-specific issues
	
	var state_data: Dictionary
	
	for line in state_split:
		var key_and_value: PackedStringArray = line.split(":")
		var key: String = key_and_value[0].strip_edges(true, true)
		var value: String = key_and_value[1].strip_edges(true, true)
		var value_converted = value
		
		if value.is_valid_int(): value_converted = int(value)
		elif value == "true": value_converted = true
		elif value == "false": value_converted = false
		
		state_data[key] = value_converted
	
	return state_data


static func get_write_data() -> Array:
	var file_content: String = FileAccess.open(file_path, FileAccess.READ).get_as_text()
	var state_and_write_data: PackedStringArray = file_content.split(",")
	var write_data: String = state_and_write_data[1].strip_edges(true, true)
	
	var all_data: Array
	var current_frame_data: Array
	var counter: int = 0
	
	while counter < write_data.length():
		if write_data[counter] == "\n" or write_data[counter] == "\r": # new line indicates the end of the current frame
			all_data.append_array([current_frame_data.duplicate()]) # append current frame data as an entry in all_data
			current_frame_data.clear()
			counter += 1
		else:
			var register_and_value: PackedStringArray # 0 is register, 1 is value
			var register: String = write_data.substr(counter, 4) # register is 4 characters
			var value: String = write_data.substr(counter + 4, 2) # value is 2 characters
			register_and_value.append(register)
			register_and_value.append(value)
			current_frame_data.append_array([register_and_value])
			counter += 6 # each register + value pairing is 6 characters, so skip to the next 6 characters
	
	return all_data


static func has_dmc_sample_data() -> bool:
	var file_content: String = FileAccess.open(file_path, FileAccess.READ).get_as_text()
	var comma_count: int = file_content.count(",")
	if comma_count == 2: return true
	else: return false


static func get_dmc_sample_data() -> Dictionary:
	var file_content: String = FileAccess.open(file_path, FileAccess.READ).get_as_text()
	var sample_data: String = file_content.split(",")[2].strip_edges(true, true)
	var sample_data_separated: PackedStringArray = sample_data.split("\n")
	var register_to_data: Dictionary[int, int]
	
	for sample in sample_data_separated:
		var register: String = sample.substr(0, 4)
		var data: String = sample.substr(4, -1)
		
		var counter: int = 0
		
		for i in data.length() / 2:
			var byte_hex: String = data.substr(counter, 2)
			register_to_data[register.hex_to_int() + i] = byte_hex.hex_to_int()
			##print("%x" % byte_hex.hex_to_int())
			counter += 2
	
	return register_to_data
