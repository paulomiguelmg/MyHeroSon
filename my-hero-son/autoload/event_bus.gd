extends Node

## EventBus (autoload): eventos globais que cruzam sistemas.
## Use só para o que vários sistemas distantes precisam ouvir (HUD, áudio,
## mapa). Comunicação local continua com signals normais.

## O herói trocou de Forma.
@warning_ignore("unused_signal")
signal form_changed(form: FormData)
