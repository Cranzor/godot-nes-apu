extends Node


func _ready():
	get_window().files_dropped.connect(on_files_dropped)

func on_files_dropped(files: PackedStringArray):
	FileParser.get_file_data(files)
