extends Node
@onready var apu: AudioStreamPlayer = $Apu


func _ready():
	get_window().files_dropped.connect(on_files_dropped)


func on_files_dropped(files: PackedStringArray):
	print("File dropped")
	var data: Array = FileParser.get_file_data(files)
	for frame in data:
		for register_and_value in frame:
			apu.handle_apu_write(register_and_value)
		#apu.set_pulse_1_data()
		#apu.set_pulse_2_data()
		apu.set_triangle_data()
		apu.clock()
	print("Finished")
	apu.play()
	
