/** Envoie le lien du jeu avec le menu de partage, ou le copie à défaut. */
export function brancherPartage(bouton) {
  const etat = document.querySelector("[data-partage-etat]");
  const url = new URL("/", location.href).href;

  bouton.addEventListener("click", async () => {
    try {
      if (navigator.share) {
        await navigator.share({ title: "Overfit Inc.", url });
        return;
      }
      await navigator.clipboard.writeText(url);
      etat.textContent = "Lien copié. Colle-le où tu veux.";
    } catch (erreur) {
      if (erreur.name !== "AbortError") etat.textContent = `Le partage n'a pas marché. L'adresse : ${url}`;
    }
  });
}
