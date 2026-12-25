class_name VrMode
extends RefCounted
## Dit au reste du jeu s'il tourne dans un casque. Vrai seulement quand la
## partie a été lancée par `VrGame` : sur ordinateur, téléphone et web, rien
## de ce dossier ne sert.

static var active: bool = false
## Vue du casque : c'est elle qui reçoit les réglages graphiques de la 3D,
## pas l'écran virtuel où s'affichent les menus.
static var eyes: Viewport = null
## Réglages du casque, montrés par le menu pause.
static var comfort: VrComfort = null


static func start(headset: Viewport, settings: VrComfort) -> void:
	active = true
	eyes = headset
	comfort = settings


static func stop() -> void:
	active = false
	eyes = null
	comfort = null
