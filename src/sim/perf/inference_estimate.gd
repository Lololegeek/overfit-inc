class_name InferenceEstimate
extends RefCounted
## Résultat d'une estimation d'inférence. Si le modèle ne tient pas en VRAM,
## `fits` est faux et toutes les vitesses valent 0.

var fits: bool = false
var vram_required_gb: float = 0.0
var vram_available_gb: float = 0.0
## Vitesse de génération vue par une requête, en tokens/s.
var stream_tokens_per_s: float = 0.0
## Débit total du serveur, toutes requêtes confondues, en tokens/s.
var total_tokens_per_s: float = 0.0
## Temps avant le premier token (traitement du prompt), en secondes.
var time_to_first_token_s: float = 0.0
## Temps total d'une réponse complète, en secondes.
var response_time_s: float = 0.0
## Vrai si le débit est limité par le calcul plutôt que par la mémoire.
var compute_bound: bool = false
