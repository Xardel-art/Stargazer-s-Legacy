class_name ArtLibrary
extends RefCounted

## Resolves a manifest id to a texture path. Missing ids keep the greybox fallback
## so a later art swap in data/art_manifest.json does not require a code change.


static func resolve(manifest: Dictionary, id: String, fallback: String) -> String:
	if id == "":
		return fallback
	for group in ["sprites", "tiles", "ui"]:
		for entry in manifest.get(group, []):
			var row: Dictionary = entry
			if str(row.get("id", "")) != id:
				continue
			var rel := str(row.get("path", ""))
			if rel == "":
				return fallback
			if rel.begins_with("res://"):
				return rel
			return "res://" + rel
	return fallback
