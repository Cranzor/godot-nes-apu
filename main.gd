extends Node
@onready var apu: APU = $Apu
@onready var music_display: Control = $MusicDisplay
@onready var piano: Control = $MusicDisplay/Piano


func _ready():
	$Replay.pressed.connect(_on_replay_pressed)
	apu.stream.mix_rate = apu.SAMPLE_RATE
	get_window().files_dropped.connect(on_files_dropped)


func _input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("restart"): _on_replay_pressed()


func on_files_dropped(files: PackedStringArray):
	print("File dropped")
	FileParser.set_file_path(files)
	apu.set_initial_state(FileParser.get_initial_state())
	var write_data: Array = FileParser.get_write_data()
	#var dmc_sample_data: Dictionary = FileParser.get_dmc_sample_data()
	#apu.dmc.sample_data = dmc_sample_data
	var frame_number: int = write_data.size()
	var audio_length: float = snapped(float(frame_number) / 60.0, 0.1)
	var info: String = "Processing %s frames / %s seconds of audio data." % [str(frame_number), str(audio_length)]
	print(info)
	for frame in write_data:
		for register_and_value in frame: apu.handle_apu_write(register_and_value)
		update_display_vals()
		apu.run_one_frame()
	apu.stream.data += apu.output_data
	piano.generate_falling_notes()
	apu.play()
	print("Finished")
	piano.start = true
	#$Replay.show()


func _on_replay_pressed():
	apu.play()
	piano.reset_display()


func update_display_vals() -> void:
	var pulse_1_pitch: float = music_display.get_hz_from_period(apu.pulse_1.period)
	var pulse_2_pitch: float = music_display.get_hz_from_period(apu.pulse_2.period)
	var triangle_pitch: float = music_display.get_hz_from_period(apu.triangle.period, true)
	
	if apu.pulse_1.volume == 0: piano.handle_frame_update(piano.PULSE_1, pulse_1_pitch, true)
	else: piano.handle_frame_update(piano.PULSE_1, pulse_1_pitch)
	
	if apu.pulse_2.volume == 0: piano.handle_frame_update(piano.PULSE_2, pulse_2_pitch, true)
	else: piano.handle_frame_update(piano.PULSE_2, pulse_2_pitch)
	
	if apu.triangle.period < 2 or apu.triangle.length_counter <= 0 or apu.triangle.linear_counter <= 0: piano.handle_frame_update(piano.TRIANGLE, triangle_pitch, true)
	else: piano.handle_frame_update(piano.TRIANGLE, triangle_pitch)
