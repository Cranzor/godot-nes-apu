extends AudioStreamPlayer

const sample_rate: int = 48000


func _ready() -> void:
	var pulse_1: AudioStream = stream.get_sync_stream(0)
	pulse_1.data = PulseWave.generate_pulse_wave_data(440.0, 0.5, sample_rate, 2)
	play()
