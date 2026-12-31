import { marquerAppareil } from "./appareil.js";
import { brancherLecteur } from "./lecteur.js";
import { brancherPartage } from "./partage.js";

marquerAppareil(document.documentElement);
document.querySelectorAll("[data-lecteur]").forEach(brancherLecteur);
document.querySelectorAll("[data-partager]").forEach(brancherPartage);
