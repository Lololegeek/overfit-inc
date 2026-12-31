/** Dit sur quoi on est : "ordi", "android" ou "tactile" (iPhone, iPad...). */
export function appareil() {
  if (/Android/i.test(navigator.userAgent)) return "android";
  const doigtSeulement = matchMedia("(hover: none) and (pointer: coarse)").matches;
  return doigtSeulement ? "tactile" : "ordi";
}

export function marquerAppareil(racine) {
  racine.dataset.appareil = appareil();
}
