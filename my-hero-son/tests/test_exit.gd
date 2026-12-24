class_name TestExit
extends RefCounted

## Os testes podem avançar milhares de quadros por segundo com --fixed-fps.
## O mixer continua no relógio real, inclusive com o driver Dummy.
const MIX_TIMEOUT_MS := 1500


static func finish(tree: SceneTree, failures: int) -> void:
	# Encerra primeiro a cena que gera passos, tiros e loops presos aos atores.
	if tree.current_scene:
		tree.current_scene.queue_free()
		await tree.current_scene.tree_exited
	await tree.process_frame
	Audio.stop_music(0.0)
	for id: StringName in Audio.get_sound_ids():
		Audio.stop(id)

	# Um ciclo processa os pedidos de parada. O próximo garante que o primeiro
	# terminou. A árvore ainda precisa atualizar as referências após a mixagem.
	var deadline := Time.get_ticks_msec() + MIX_TIMEOUT_MS
	for cycle in 2:
		var start := Time.get_ticks_usec()
		while Time.get_ticks_usec() - start < AudioServer.get_time_since_last_mix() * 1e6 + 1000:
			if Time.get_ticks_msec() >= deadline:
				push_error("O mixer não concluiu a parada dos sons do teste.")
				tree.quit(1)
				return
			OS.delay_msec(2)
			await tree.process_frame
	await tree.process_frame
	print("RESULTADO: %s" % ("TUDO PASSOU" if failures == 0 else "%d FALHA(S)" % failures))
	tree.quit(1 if failures > 0 else 0)
