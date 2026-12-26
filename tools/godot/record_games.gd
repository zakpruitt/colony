extends SceneTree
## Plays every game of [RecordedGames] and writes what they come to over what was on record, saying
## of each whether it moved. Run by python tools/dev.py record-games.


func _init() -> void:
	var before: Dictionary[String, Array] = RecordedGames.recorded()
	var played: Dictionary[String, Array] = {}
	for game: RecordedGames.Game in RecordedGames.all():
		played[game.name] = RecordedGames.play(game)
		var moved: int = RecordedGames.moved_by(before, game.name, played[game.name])
		var said: String = "plays otherwise by tick %d" % moved if moved > 0 else "as recorded"
		if not before.has(game.name):
			said = "new"
		print("[games] %s: %s" % [game.name, said])
	for name: String in before:
		if not played.has(name):
			print("[games] %s: gone" % name)
	var file: FileAccess = FileAccess.open(RecordedGames.PATH, FileAccess.WRITE)
	file.store_string(RecordedGames.written(played))
	file.close()
	quit()
