extends Node

## EventBus (autoload): eventos globais que cruzam sistemas.
## Use só para o que vários sistemas distantes precisam ouvir (HUD, áudio,
## mapa). Comunicação local continua com signals normais.

## O herói trocou de Forma.
@warning_ignore("unused_signal")
signal form_changed(form: FormData)
## Uma Forma nova foi desbloqueada (ex.: chefe derrotado).
@warning_ignore("unused_signal")
signal form_unlocked(form: FormData)

## Vida do herói mudou (a HUD escuta).
@warning_ignore("unused_signal")
signal player_health_changed(current: int, maximum: int)
## O herói morreu (a sala decide o que fazer: recomeçar, checkpoint...).
@warning_ignore("unused_signal")
signal player_died

## Luta contra chefe começou (a HUD mostra a barra do chefe).
@warning_ignore("unused_signal")
signal boss_fight_started(boss_id: StringName, display_name: String, max_health: int)
@warning_ignore("unused_signal")
signal boss_health_changed(boss_id: StringName, current: int, maximum: int)
@warning_ignore("unused_signal")
signal boss_defeated(boss_id: StringName)

## Pede um tremor de tela: `strength` em px, `duration` em segundos.
## A câmera do herói (PlayerCamera) atende; chefes e explosões podem pedir.
@warning_ignore("unused_signal")
signal screen_shake_requested(strength: float, duration: float)

## Mensagem curta no centro da tela (avisos, Forma obtida...).
@warning_ignore("unused_signal")
signal hud_message(text: String)

## O herói entrou numa sala (o mapa, quando existir, revela a sala).
@warning_ignore("unused_signal")
signal room_entered(room_path: String)
## Um checkpoint novo foi ativado (sala + id da entrada onde o herói volta).
@warning_ignore("unused_signal")
signal checkpoint_activated(room_path: String, entry_id: StringName)
