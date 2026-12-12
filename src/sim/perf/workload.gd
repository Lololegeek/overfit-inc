class_name Workload
extends RefCounted
## Charge à servir : requêtes simultanées et taille moyenne d'une requête.

var concurrent_requests: int
var prompt_tokens: int
var output_tokens: int


func _init(concurrent: int = 1, prompt: int = 512, output: int = 256) -> void:
	assert(concurrent >= 1 and prompt >= 1 and output >= 1, "Une charge vide n'a pas de sens.")
	concurrent_requests = concurrent
	prompt_tokens = prompt
	output_tokens = output


## Tokens de contexte occupés par une requête (prompt + réponse).
func context_tokens() -> int:
	return prompt_tokens + output_tokens
