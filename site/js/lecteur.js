/** Bande-annonce : rien n'est téléchargé avant l'appui, et le son part avec lui. */
export function brancherLecteur(lecteur) {
  const video = lecteur.querySelector("video");
  const affiche = lecteur.querySelector("[data-lecteur-bouton]");
  affiche.hidden = false;
  video.controls = false;

  affiche.addEventListener("click", () => {
    // Même image dessous que dessus, le temps que la vidéo arrive.
    video.poster = affiche.querySelector("img").currentSrc;
    affiche.hidden = true;
    // Relit les sources : l'écran a pu tourner depuis l'arrivée sur la page.
    video.load();
    video.controls = true;
    video.focus({ preventScroll: true });
    // Si le navigateur refuse, les commandes de la vidéo restent là.
    video.play().catch(() => {});
  });

  video.addEventListener("ended", () => {
    if (document.fullscreenElement) document.exitFullscreen().catch(() => {});
    video.controls = false;
    affiche.hidden = false;
  });
}
