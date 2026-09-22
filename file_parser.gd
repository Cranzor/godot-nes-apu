extends Node
class_name FileParser


static func get_file_data(file: PackedStringArray) -> Array:
	var file_content: String = FileAccess.open(file[0], FileAccess.READ).get_as_text()
	
	var all_data: Array
	var current_frame_data: Array
	var counter: int = 0
	
	while counter < file_content.length():
		if file_content[counter] == "\n": # new line indicates the end of the current frame
			all_data.append_array([current_frame_data.duplicate()]) # append current frame data as an entry in all_data
			current_frame_data.clear()
			counter += 1
		else:
			var register_and_value: PackedStringArray # 0 is register, 1 is value
			var register: String = file_content.substr(counter, 4) # register is 4 characters
			var value: String = file_content.substr(counter + 4, 2) # value is 2 characters
			register_and_value.append(register)
			register_and_value.append(value)
			current_frame_data.append_array([register_and_value])
			counter += 6 # each register + value pairing is 6 characters, so skip to the next 6 characters
	
	return all_data
