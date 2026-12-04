class_name BundledContent
extends RefCounted

static func path(relative: String) -> String:
	var installed := OS.get_executable_path().get_base_dir().path_join("content").path_join(relative)
	if FileAccess.file_exists(installed) or DirAccess.dir_exists_absolute(installed): return installed
	return "res://content/" + relative

static func preview(path_value: String) -> String:
	if FileAccess.file_exists(path_value): return path_value
	if path_value.begins_with("user://"):
		return path("previews/" + path_value.trim_prefix("user://"))
	return path_value

static func pose_folders() -> Array[String]:
	var result: Array[String] = []
	var manifest = JSON.parse_string(FileAccess.get_file_as_string(path("manifest.json")))
	if not manifest is Dictionary: return result
	for entry in manifest.get("pose_files",[]):
		var directory: String = str(entry.path).get_base_dir().trim_prefix("poses/")
		if directory not in ["Jyn animacje/F1","Jyn animacje/F2","Jyn animacje/F3"] and directory not in result:
			result.append(directory)
	result.sort()
	return result
