class_name ReplicaClock extends RefCounted
## Bucket by elapsed time to avoid accumulating rounded frame intervals.
const RATES := {"pose":30.0,"enemy":15.0,"shot":10.0,"recovery":0.5,"check":0.2}
var _last := {}

func due(stream: String, elapsedMs: int) -> bool:
	var bucket := floori(elapsedMs*float(RATES[stream])/1000.0)
	if _last.get(stream,-1) >= bucket:
		return false
	_last[stream] = bucket
	return true
