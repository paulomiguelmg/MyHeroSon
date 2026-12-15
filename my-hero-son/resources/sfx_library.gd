class_name SfxLibrary
extends Resource

## Lista de todos os efeitos sonoros do jogo (id → SfxData).
## Gerada pelo tools/gen_sfx.py junto com os arquivos .wav.

@export var entries: Array[SfxData] = []


## Monta o dicionário id → SfxData (o Audio chama uma vez).
func build_map() -> Dictionary[StringName, SfxData]:
	var map: Dictionary[StringName, SfxData] = {}
	for entry: SfxData in entries:
		if entry and entry.id != &"":
			map[entry.id] = entry
	return map
