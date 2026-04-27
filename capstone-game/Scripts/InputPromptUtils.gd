extends RefCounted
class_name InputPromptUtils

static func action_text(action: StringName, fallback: String = "Unbound") -> String:
	if not InputMap.has_action(action):
		return fallback

	var events: Array[InputEvent] = InputMap.action_get_events(action)
	if events.is_empty():
		return fallback

	return events[0].as_text()

static func action_list_text(actions: Array[StringName], separator: String = "/") -> String:
	var parts: Array[String] = []
	for action in actions:
		parts.append(action_text(action))
	return separator.join(parts)
