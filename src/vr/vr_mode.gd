class_name VrMode
extends RefCounted
## Dit au reste du jeu s'il tourne dans un casque. Vrai seulement quand la
## partie a été lancée par `VrGame` : sur écran, téléphone et web, rien de ce
## dossier ne sert, sauf `VrLaunch` qui ouvre le casque.

static var active: bool = false
## Casque relié à un ordinateur, avec son rendu complet : les économies faites
## pour la puce du Quest n'ont plus lieu d'être.
static var tethered: bool = false
## Vue du casque : c'est elle qui reçoit les réglages graphiques de la 3D,
## pas l'écran virtuel où s'affichent les menus.
static var eyes: Viewport = null
## Réglages du casque, montrés par le menu pause.
static var comfort: VrComfort = null


static func start(headset: Viewport, settings: VrComfort, on_computer: bool = false) -> void:
	active = true
	tethered = on_computer
	eyes = headset
	comfort = settings


static func stop() -> void:
	active = false
	tethered = false
	eyes = null
	comfort = null
