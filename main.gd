extends Node
@onready var apu: APU = $Apu


func _ready():
	$Replay.pressed.connect(_on_replay_pressed)
	apu.stream.mix_rate = apu.SAMPLE_RATE
	get_window().files_dropped.connect(on_files_dropped)


func on_files_dropped(files: PackedStringArray):
	print("File dropped")
	FileParser.set_file_path(files)
	apu.set_initial_state(FileParser.get_initial_state())
	var write_data: Array = FileParser.get_write_data()
	var dmc_sample_data: Dictionary = FileParser.get_dmc_sample_data()
	apu.dmc.sample_data = dmc_sample_data
	var frame_number: int = write_data.size()
	var audio_length: float = snapped(float(frame_number) / 60.0, 0.1)
	var info: String = "Processing %s frames / %s seconds of audio data." % [str(frame_number), str(audio_length)]
	print(info)
	for frame in write_data:
		for register_and_value in frame: apu.handle_apu_write(register_and_value)
		apu.run_one_frame()
	apu.stream.data += apu.output_data
	apu.play()
	print("Finished")
	$Replay.show()


func _on_replay_pressed():
	apu.play()
