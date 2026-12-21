extends RefCounted
## Hacknet-style active trace timer triggered by risky intrusions.
## Cleaning logs stops or slows the trace; timeout raises investigation Heat.

signal trace_expired(host: String)

var active := false
var target_host := ""
var remaining := 0.0
var duration := 45.0
var logs_cleaned := false

func start_trace(host: String, seconds := 45.0) -> void:
	active = true
	target_host = host
	duration = maxf(seconds, 10.0)
	remaining = duration
	logs_cleaned = false

func tick(delta: float, skills_ref = null) -> void:
	if not active:
		return
	var rate := 0.4 if logs_cleaned else 1.0
	remaining = maxf(remaining - delta * rate, 0.0)
	if remaining <= 0.0:
		var h := target_host
		active = false
		target_host = ""
		if skills_ref:
			skills_ref.add_heat(2)
		trace_expired.emit(h)

func cleanup() -> String:
	if not active:
		return "No active trace detected. Logs are clean.\n"
	logs_cleaned = true
	active = false
	target_host = ""
	remaining = 0.0
	return "Trace aborted: intrusion logs scrubbed.\n"

func cancel() -> void:
	active = false
	target_host = ""
	remaining = 0.0

func status() -> String:
	if not active:
		return "TRACE: Inactive"
	return "TRACE ACTIVE on %s: %.1fs left%s" % [target_host, remaining, " (slowed)" if logs_cleaned else ""]
