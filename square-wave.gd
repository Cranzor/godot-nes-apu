# adapted from: https://www.nayuki.io/res/band-limited-square-waves/generate-square-wave.py
# original comments marked with #-
extends AudioStreamPlayer

var stream_data: PackedByteArray


func _ready() -> void:
	main(["440.0", "0.5", "48000", "1.0", "BandLimited"])


func main(args: PackedStringArray) -> void:
	#- Get all command line arguments
	var frequency: float = float(args[0])
	var dutycycle: float = float(args[1])
	var samplerate: int = int(args[2])
	var duration: float = float(args[3])
	var mode: String

	stream.mix_rate = samplerate
	mode = args[4]
	
	#- Check value ranges
	if frequency <= 0: push_error("Frequency must be positive")
	if not (dutycycle >= 0 and dutycycle <= 1): push_error("Duty cycle must be between 0 and 1")
	if samplerate <= 0: push_error("Sample rate must be positive")
	if duration < 0: push_error("Duration must be non-negative")
	if mode != "BandLimited" and mode != "Naive": push_error("Invalid mode specification")
	
	#- Start writing file data
	var numsamples: int = int(round(duration * samplerate))
	stream_data.resize(numsamples * 2) # two bytes for each sample
		
	var scaler: float
	var val: float
	
	if mode == "BandLimited":
		#- Calculate harmonic amplitudes
		var coefficients: PackedFloat32Array = [dutycycle - 0.5]  #- Start with DC coefficient
		var numharmonics: int = int(samplerate / (frequency * 2))
		for i in range(1, numharmonics + 1):
			coefficients.append(sin(i * dutycycle * PI) * 2 / (i * PI))
		
		#- Generate audio samples
		scaler = frequency * PI * 2 / samplerate
		var offset: int = 0
		for i in range(numsamples):
			var temp: float = scaler * i
			var sum: float
			for j in coefficients.size():
				sum += coefficients[j] * cos(j * temp)
			val = sum
			stream_data.encode_half(offset, val)
			offset += 2

	
	elif mode == "Naive":
		scaler = frequency / samplerate
		var shift: float = dutycycle / 2
		var offset: int = 0
		for i in range(numsamples):
			if fmod(i * scaler + shift, 1) < dutycycle: val = 0.5
			else: val = -0.5
			stream_data.encode_half(offset, val)
			offset += 2
		
	else:
		push_error("Error")
	
	stream.data = stream_data
	play()
