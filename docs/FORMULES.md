# Formules de simulation

Toutes les formules sont des fonctions pures dans `src/sim/`. Les coefficients d'équilibrage sont dans `data/*.json` : on équilibre sans toucher au code. `tools/bench_table.gd` affiche l'effet d'un réglage sur les scores.

## Temps (`GameClock`, `TimeScale`)

- 1 tick = 1 minute in-game, 1 440 ticks par jour.
- 1 jour in-game = 600 s réelles à x1, soit 2,4 ticks par seconde réelle (x2 : 4,8, x3 : 7,2).
- La fraction de tick non consommée est reportée à la frame suivante : la vitesse moyenne est exacte quel que soit le framerate.

## Argent (`Ledger`)

- Montants en **centimes entiers** : aucune dérive d'arrondi.
- Le solde peut devenir négatif ; la faillite est gérée par un module dédié (M3).

## Aléatoire (`RngService`)

- Un seul générateur seedé pour toute la simulation : même seed + mêmes actions = même partie.
- Seed et état sont sauvegardés en texte (un entier 64 bits perd sa précision en JSON).

## Inférence (`InferencePerf`, coefficients dans `data/perf_coefficients.json`)

Notations : `P` paramètres totaux (milliards), `Pa` paramètres actifs (= `P` pour un modèle dense), `b` octets par poids (`bits_per_weight / 8`), `n` nombre de GPU, `BW` bande passante d'un GPU (Go/s), `F` TFLOPS FP16 d'un GPU.

**VRAM**

```
poids    = P × b                                   (Go)
cache KV = kv_kb_par_token × (prompt + sortie) × requêtes / 10⁶   (Go)
VRAM     = (poids + cache KV) × (1 + vram_overhead_ratio) + runtime_overhead_gb
```

Le modèle tourne si `VRAM ≤ n × VRAM_GPU`, sinon toutes les vitesses valent 0.

**Parallélisme multi-GPU** : chaque doublement de GPU ne rapporte que `tensor_parallel_efficiency` (0,85).

```
facteur(n) = n × 0,85^log2(n)        → 1 GPU : 1 · 2 GPU : 1,7 · 4 GPU : 2,89
```

**Vitesse de génération d'une requête** (limitée par la mémoire : chaque token relit tous les poids actifs) :

```
tokens/s = bandwidth_efficiency × BW × facteur(n) / (Pa × b)
```

**Plafond de calcul** (2 FLOP par paramètre actif et par token) :

```
plafond = compute_efficiency × F × 10¹² × facteur(n) / (2 × Pa × 10⁹)
```

**Débit total pour R requêtes simultanées** : `min(R × tokens/s, plafond)`. Chaque requête reçoit `débit / R`. Au-delà du plafond, le serveur est « limité par le calcul » et chaque requête ralentit.

**Latence**

```
premier token = 2 × Pa × 10⁹ × tokens_prompt / (F × 10¹² × facteur(n) × prefill_efficiency)
réponse       = premier token + tokens_sortie / vitesse par requête
```

**Ordres de grandeur obtenus** (vérifiés par les tests) :

| Modèle | Quantif. | GPU | Résultat |
|---|---|---|---|
| Lama 3.1 8B | Q4 | GeFarce RTX 4090 | ~126 tokens/s (réel : ~130) |
| Lama 3.1 8B | Q4 | Radeom RX 6600 | ~28 tokens/s |
| Lama 3.1 8B | FP16 | Radeom RX 6600 | ne tient pas (16 Go > 8 Go) |
| Lama 3.1 70B | Q4 | 2 × RTX 4090 | tient dans 48 Go |

Limite connue : le temps du premier token ne tient pas compte de la file d'attente quand plusieurs prompts arrivent en même temps.

## Qualité d'un modèle (`ModelQuality`, coefficients dans `data/scaling_coefficients.json`)

Loi d'échelle de Chinchilla (Hoffmann et al., 2022), avec les constantes publiées :

```
perte = E + A / N^α + B / D^β
E = 1,69   A = 406,4   α = 0,34   B = 410,7   β = 0,28
```

- `N` = paramètres effectifs. Dense : `P`. MoE : `Pa + 0,25 × (P − Pa)` (`moe_expert_efficiency`).
- `D` = tokens effectifs = tokens d'entraînement × `data_quality` (1,0 = moyen ; Phee-3 Mini à 3,0 grâce à ses données synthétiques).
- La quantification ajoute sa `loss_penalty` : Q8 +0,002, Q4 +0,02, Q2 +0,14.

Exemples : Lama 3.1 8B ≈ 1,949, Lama 3.1 70B ≈ 1,857, DeepSick V3 ≈ 1,831. Plus bas = meilleur.

## Scores de benchs (`BenchScore`, définitions dans `data/benches.json`)

```
perte_bench = perte − bonus du domaine (ModelSpec.skills, ex. Qwan +0,02 en maths)
x           = (midpoint_loss − perte_bench) / loss_scale
score       = plancher + (plafond − plancher) × 1 / (1 + e^−x)
évaluation  = score + bruit gaussien (noise_stddev), borné à [plancher, plafond]
```

- `floor` : score du hasard (25 sur MMLOL, QCM à 4 choix).
- `ceiling` : maximum atteignable (les erreurs d'étiquetage empêchent 100).
- `midpoint_loss` : perte qui donne un score à mi-chemin. `loss_scale` : pente (plus petit = plus discriminant).

Scores attendus en FP16 (`tools/bench_table.gd`) :

| Modèle | MMLOL | HumanEvil | GSM8Kilo | Babel-Bench |
|---|---|---|---|---|
| Gemmo 2 2B | 44 | 27 | 24 | 17 |
| Phee-3 Mini | 55 | 41 | 49 | 32 |
| Mistrale 7B | 63 | 51 | 59 | 46 |
| Qwan 2.5 7B | 69 | 62 | 75 | 56 |
| Lama 3.1 8B | 68 | 58 | 68 | 51 |
| Mixtrale 8x7B | 74 | 65 | 77 | 66 |
| Qwan 2.5 32B | 81 | 77 | 89 | 75 |
| Lama 3.1 70B | 83 | 78 | 89 | 77 |
| DeepSick V3 | 86 | 85 | 93 | 82 |

Écarts connus avec le réel, à revoir à l'équilibrage (M9) : Phee-3 Mini (réel ~69 sur MMLU) et Gemmo 2 2B (réel ~51) sortent un peu bas.

## Labo d'entraînement (`TrainingPlan`, `Lab`, `LabModelFactory`, réglages dans `data/training.json`)

```
calcul (PF-jours) = 6 × paramètres actifs × tokens / 8,64e19
durée (jours)     = ⌈calcul / puissance de la grappe (PF-jours par jour)⌉
coût              = tokens × prix de la recette + durée × loyer quotidien de la grappe
mémoire (Go)      = paramètres × 6 (fine-tuning)  ou  paramètres × 16 (from scratch)
```

- Un plan dont la mémoire dépasse celle de la grappe est refusé (« Trop gros pour… »).
- Un fine-tuning garde la perte de son modèle de base (mêmes tokens, même qualité) : il ne gagne que des bonus de domaine.
- Bonus de spécialité : `gain = focus_bonus × qualité de la recette × tokens / (tokens + fine_tune_reference_tokens_t)`. Un focus général ajoute `gain × 0,5` partout. Tout bonus est plafonné à `max_skill_bonus`.
- Si la trésorerie ne couvre pas la journée, l'entraînement se met en pause au lieu de creuser la dette.

## Progression des concurrents (`NpcReleasePlan.improved`)

Les nouveaux modèles des rivaux progressent dans l'espace logit, pour ne jamais dépasser le plafond d'un bench :

```
p     = (score − plancher) / (plafond − plancher)
score = plancher + (plafond − plancher) / (1 + e^−(ln(p / (1 − p)) + gain))
gain  = points d'amélioration × rival_logit_per_point (0,02, data/economy.json)
```

## Cache KV partagé (`Company._predict`)

Sur une même machine, tous les contrats en cours partagent la mémoire : la VRAM nécessaire compte le modèle une fois, plus le cache KV de la somme des `concurrence × contexte` de chaque contrat. Signer un nouveau contrat peut donc faire lâcher ceux déjà en place ; `Company.would_break` les liste et l'interface prévient avant la signature.

## Réputation des SLA (`Company._settle`, `data/economy.json`)

- Jour tenu : +0,15 ; jour raté : −1,5 ; contrat terminé : +1,5.
- Plafonds par jour, tous contrats confondus : perte au plus 5 (`max_sla_reputation_loss_per_day`), gain au plus 1,5 (`max_sla_reputation_gain_per_day`), contrats terminés compris.

## API et abonnements (`ProductMarket`, `ApiService`, `ChatService`, `data/products.json`)

Qualité `q` = score attendu moyen du modèle servi sur tous les benchs. Prix juste = prix de référence × (q / quality_reference)^quality_exponent.

```
attrait        = (0,5 + réputation/100) × (0,5 + hype/100)              (0,25 à 2,25)
marché         = (1 + palier)^tier_growth
facteur prix   = min((prix juste / prix)^élasticité, 3)
places         = ⌈ requêtes (ou messages) par jour / requêtes par place ⌉
```

**API** : devs visés = base_developers × attrait × marché × facteur prix ; chaque jour, les devs comblent `adoption_rate` de l'écart. Requêtes = devs × requests_per_developer. Le quota borne les places ; l'excédent est refusé et fait partir `rejection_churn × part refusée` des devs. Revenu = requêtes servies × tokens par requête / 10⁶ × prix. Panne ou lenteur : rien de facturé, `failure_churn` des devs partent, réputation `failure_reputation`.

**Chat** : facteur qualité `fq = min((q/réf)^exp, 2)`, ratio de quota `r = quota gratuit / quota de référence`.

```
inscrits/jour  = base_signups × attrait × fq × √r × max(0, 1 − utilisateurs / (market_size × marché))
conversion     = min(conversion × fq / √r × facteur prix, 0,2)          (part des gratuits qui passent Pro)
messages       = gratuits × min(quota, free_messages) + Pro × pro_messages
revenu/jour    = Pro × prix mensuel / 30
départs        = gratuits × (free_churn + panne) ; Pro × (pro_churn × max(1, prix/prix juste) + panne)
```

La machine d'un produit est vérifiée avec toute sa charge (contrats, API, chatbot) contre `min_stream_tps` et `max_response_s` ; les contrats comptent aussi la charge des produits.

## Robots, agents et produits grand public

**Robots** (`Robots`, `RobotJob`, `data/robots.json`) : mémoire du cerveau = paramètres (milliards) × bits / 8 × 1,1 Go, doit tenir dans la puce du corps. Réussite = clamp(0,6 + (q − qualité minimale du métier) / 40, 0,05, 0,97). Revenu du soir = paie × robots × réussite × part de marché, moins l'entretien (`upkeep_share`).

- Paie = paie du métier × grade × agences (`pay`) × Gratte-Cloud (`robot_pay`). Places = marché du métier × agences (`market`) × Gratte-Cloud (`robot_market`). Remboursement = prix du robot / (paie × réussite × (1 − entretien)).
- Expérience : +1 par jour travaillé ; ×0,7 après un nouveau cerveau, ×0,4 après un nouveau métier.
- Fermer une agence rend 25 % de son prix.
- Pour les investisseurs, la recette des robots est plafonnée à `robot_revenue_cap_eur` par jour et celle du Gratte-Cloud ne compte pas.

**Gratte-Cloud** (`Tower`, `data/tower.json`) : les effets des étages ouverts se multiplient (`factor`) ou s'ajoutent chaque soir (`daily`). Refaire un étage = prix × `refit_share`, fermé `refit_days` jours.

**Agents employés** (`AgentTeam`, `data/agents.json`) : rendement = réussite du rôle (clamp(0,6 + (q − min) / 35, 0,05, 0,97)) × autonomie × (1 + bonus des outils). Les montants suivent √(échelle d'argent du palier des événements). Chaque agent prend `slots_per_agent` requêtes et `context_tokens` de cache sur sa machine.

**Assistants vendus au public** (`ConsumerMarket`, `AssistantDesk`, `data/consumer.json`, section `assistants`) :

```
attrait assistant = attrait du caractère × (1 + Σ attrait des talents)
prix juste       = prix de référence × fq × (1 + ½ × Σ attrait des talents)
inscrits/jour    = base_signups × attrait entreprise × fq × attrait assistant × facteur prix
                   × max(0, 1 − abonnés / (market_size × marché)) × (1 + palier)^(tier_growth / 2)
messages         = abonnés × messages_per_user × (1 + Σ charge des talents)
revenu/jour      = abonnés × prix mensuel / 30
départs          = abonnés × (churn × max(1, prix / prix juste) + panne)
```

Un jour où la machine ne tient pas la charge (VRAM, débit, délai), l'assistant n'a aucun nouvel abonné, la journée est remboursée et `failure_churn` des abonnés partent.

**Gadgets** (section `gadgets`) :

```
coût d'une pièce = coût de la forme + Σ coût des options ; lot × remise (1 000 : ×0,85, 5 000 : ×0,75, 20 000 : ×0,65)
prix juste       = (prix de la forme + Σ prix des options) × (0,5 + 0,5 × min((q/réf)^exp, 2))
acheteurs/jour   = base_demand × attrait de la forme × (1 + Σ attrait des options) × attrait entreprise
                   × fq × facteur prix × (1 + palier)^tier_growth   (× 0,2 sans assistant en ligne)
nouveaux abonnés = vendus × activation
```

`q` est la qualité du modèle servi par la machine de l'assistant.

## Atelier de montage (`BuildPlanner`, `WorkOrder`, `WorkshopDesk`, `data/components.json`, `data/blueprints.json`)

- Prix d'une machine : `GPU × quantité × multiplicateur d'événement + somme des composants`. Le kit conseillé vaut 450 €, l'ancien prix du châssis.
- Prix d'un prototype de robot : `prix du corps + écarts des composants` (batterie et module cerveau standard : 0 €).
- Alimentation : `puissance ≥ (80 W + CPU + GPU × quantité) × 1,15`. Socket et type de RAM doivent être les mêmes partout.
- Risque de panne de la machine : `risque du GPU × quantité × produit des « fail » des composants × pâte thermique`. Pâte : ×1,15 sous 30 % de la dose, ×1,08 au-dessus de 72 %. Pour un robot, ce produit multiplie les bêtises de toute la gamme.
- Pièce morte à l'arrivée : tirage `doa` à la commande, découverte à l'essai, échangée sans frais.
- Annulation : 60 % du prix rendu. Stagiaire : +150 € et risque ×1,15, seulement après un premier montage du même type à la main.

## Équilibrage vérifié (`tests/sim/balance/test_balance.gd`)

Un joueur automatique prudent (il évite l'hébergeur qui tombe en panne, ne signe que ce qui tient, entraîne des fine-tunings) joue 360 jours sur trois graines. Il doit survivre, atteindre au moins Scale-up, sortir un modèle maison, valider 8 objectifs et ne pas gagner avant le jour 150. Relevé actuel : Hyperscaler vers le jour 120, victoire au jour 180 sur une graine, pas encore sur les deux autres au bout d'un an.
