# Détection d'anomalies sur trois capteurs

*[English version](README.md)*

Un capteur en panne se tait rarement. Il continue d'envoyer des nombres, et ces nombres semblent plausibles. Ce projet surveille un capteur de température, un d'humidité et un de lumière, et donne l'alarme quand une mesure n'est pas fiable : pics, valeurs manquantes, capteur bloqué, dérive lente, saut brusque.

Il combine quatre méthodes simples, chacune adaptée à un type de défaut, en MATLAB sans toolbox. Les mêmes méthodes fonctionnent hors ligne sur des données enregistrées, en ligne mesure par mesure, et en direct sur le texte qu'un Arduino envoie par le port série.

![Trois jours de signaux simulés avec six défauts injectés](docs/images/injected_faults.png)

*Trois jours simulés. Les zones orange sont les défauts injectés : 1 pics, 2 valeurs manquantes, 3 capteur de lumière bloqué, 4 dérive de l'humidité, 5 saut de température, 6 lumière la nuit.*

Projet d'équipe, module Chaîne d'acquisition et actionneurs, Master Systèmes Industriels Intelligents (S2I), ENSIAS, 2026-2027. Le propriétaire de ce dépôt y a contribué.

**Tous les résultats viennent de simulations. Aucune mesure n'a été faite sur de vrais capteurs.**

## Résultats

**Hors ligne** : 4320 mesures, dont 868 anormales.

| Méthode | Repère | Précision | Rappel | F1 |
|---|---|---|---|---|
| M1 plage normale | valeurs hors limites ou manquantes | 1,00 | 0,26 | 0,42 |
| M2 écart à la médiane glissante | pics, début d'un saut | 0,19 | 0,02 | 0,03 |
| M3 capteur bloqué | un signal qui ne bouge plus | 0,99 | 0,33 | 0,50 |
| M4 distance de Mahalanobis | des capteurs qui se contredisent | 0,97 | 0,54 | 0,69 |
| **Les quatre ensemble** (une alarme suffit) | | **0,90** | **0,88** | **0,89** |

Sur 100 autres tirages, le F1 de l'ensemble reste entre 0,87 et 0,92.

**En ligne**, avec des défauts de type, d'instant et d'amplitude tirés au hasard, inconnus du détecteur : sur 80 simulations, une alarme a eu lieu pendant 89 % des 900 défauts (87 % sans les alarmes qui auraient sonné de toute façon). Le résultat dépend beaucoup du défaut :

| Coupure | Blocage | Ligne corrompue | Pic | Saut | Dérive lente |
|---|---|---|---|---|---|
| 100 % | 100 % | 100 % | 95 % | 87 % | 57 % |

![Surveillance en ligne d'une simulation](docs/images/online_monitoring.png)

### Limites

- **Les dérives lentes sont le point faible** : une dérive n'est vue qu'une fois devenue assez grande.
- **La lumière la nuit passe inaperçue** (défaut 6, 2 % en moyenne) : 600 lux est une valeur normale, et aucune méthode ne connaît l'heure.
- **M2 donne de fausses alarmes sur la lumière** : 69 des 83 fausses alarmes hors ligne, car elle estime un seul bruit pour le jour et la nuit.
- **Les scores en ligne varient beaucoup d'une simulation à l'autre** : F1 par mesure de 0,09 à 0,94 (médiane 0,50), et 0,5 à 15 % des mesures normales en fausse alarme (médiane 1,5 %).
- Le détecteur est testé sur le simulateur avec lequel il a été conçu : il faut s'attendre à des scores plus bas sur de vrais capteurs.

## Fonctionnement

![Les quatre méthodes sur les mêmes trois jours](docs/images/methods.png)

Le détecteur apprend d'abord le comportement normal, puis applique les quatre méthodes à chaque mesure. Une seule alarme suffit, car les méthodes se complètent. En exiger deux sur quatre ferait passer les fausses alarmes de 83 à 1, mais le rappel tomberait de 0,88 à 0,26. Les formules, les seuils et le câblage sont dans [`docs/methods.md`](docs/methods.md) (en anglais).

## Lancer le projet

**Avec MATLAB** R2019b ou plus récent, sans toolbox. Dans le dossier `matlab/` :

```matlab
tester_tout
```

Le test lance les trois programmes en une à deux minutes et finit par `13 verifications OK sur 13`.

**Sans MATLAB**, avec [GNU Octave](https://octave.org), son paquet `statistics` et Python 3 :

```bash
git clone https://github.com/BLANK-242/multisensor-anomaly-detection.git
cd multisensor-anomaly-detection
python octave/preparer_octave.py matlab octave_copy
cd octave_copy
octave-cli --eval tester_tout
```

Octave tire d'autres nombres aléatoires : ses scores sont proches du tableau, mais pas identiques.

| Commande | Rôle |
|---|---|
| `lancer_tout` | hors ligne : signaux, défauts, quatre méthodes, scores |
| `simulation_anomalies` | en ligne : défauts au hasard, mesure par mesure |
| `surveillance_directe` | en direct : relit un flux enregistré ou lit le port série |
| `analyses_complementaires` | les chiffres derrière les limites (après `lancer_tout`) |
| `figures_synthese` | redessine les figures (après les trois premières) |
| `bash octave/lancer_robustesse.sh matlab robustness` | les 100 tirages hors ligne et 80 en ligne, depuis la racine, avec Octave |

## Côté Arduino

![Simulation du circuit dans Proteus](docs/images/proteus_schematic.jpg)

[`detectionano.ino`](arduino/detectionano/detectionano.ino) envoie une ligne toutes les 2 s, par exemple `27.0,60.0,902` : température, humidité, valeur brute de lumière.

| Élément | État |
|---|---|
| Circuit dans Proteus 8.13 | simulé ; les lignes enregistrées, une fois relues, donnent les alarmes attendues |
| Programme Arduino | compilé pour la carte Uno et exécuté dans un émulateur, jamais sur une carte |
| Surveillance en direct depuis un fichier | testée avec MATLAB R2026b et Octave |
| Surveillance en direct depuis un port série | **pas testée** |

## Organisation

| Dossier | Contenu |
|---|---|
| `matlab/` | les programmes et trois flux d'exemple |
| `arduino/` | le programme Arduino (bibliothèque DHT d'Adafruit) |
| `octave/` | pour tout lancer sans MATLAB, et l'étude de robustesse |
| `results/` | résultats enregistrés : MATLAB R2026b, test et robustesse sous Octave, Proteus, émulateur Arduino |
| `docs/` | méthodes, circuit, images |

## Droits

© 2026, les auteurs du projet. Aucune licence libre n'a été choisie : le code est consultable, et pour le réutiliser il suffit d'ouvrir une *issue*.
