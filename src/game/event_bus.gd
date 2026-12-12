extends Node
## Bus d'événements global (autoload "EventBus").
##
## Relaie les événements qui traversent plusieurs systèmes (fin de journée,
## faillite, résultat de bench...) sans lien direct entre scènes. Les signaux
## sont déclarés ici au fil des jalons, chacun typé et documenté.

## Le joueur a activé un objet interactif. `action` identifie ce qu'il faut faire
## (voir Interactable.action), `source` est l'objet activé.
@warning_ignore("unused_signal")
signal interaction_requested(action: StringName, source: Node3D)

## Un nouveau jour in-game commence (index à partir de 0).
@warning_ignore("unused_signal")
signal day_started(day: int)
