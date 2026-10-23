extends Control


func get_hz_from_period(period: int, is_triangle: bool = false) -> float:
	if period == 0: return 0
	if not is_triangle: return round(111860.8 / period - 1)
	else: return round(55930.4 / period - 1)
