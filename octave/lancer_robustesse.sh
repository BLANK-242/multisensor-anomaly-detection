#!/usr/bin/env bash
# Relance les deux simulations avec plusieurs graines de hasard, puis resume les scores.
# A lancer depuis le dossier qui contient matlab/ et octave/ (sous Windows : avec Git Bash) :
#   bash octave/lancer_robustesse.sh matlab robustesse          100 tirages hors ligne et 80 en ligne
#   bash octave/lancer_robustesse.sh matlab essai 4 8           essai rapide : 4 tirages et 8 tirages
# Il faut Python 3 et Octave avec le paquet statistics. Si octave-cli n'est pas trouve, donner son chemin :
#   OCTAVE="/chemin/vers/octave-cli" bash octave/lancer_robustesse.sh matlab robustesse
set -eu
if [ $# -lt 2 ]; then echo "Usage : $0 <dossier des .m> <dossier de sortie> [tirages hors ligne] [tirages en ligne]"; exit 1; fi
SOURCE=$1; SORTIE_DIR=$2; NH=${3:-100}; NE=${4:-80}
OCTAVE=${OCTAVE:-octave-cli}; PYTHON=${PYTHON:-python}
ICI=$(cd "$(dirname "$0")" && pwd)
LOTS=4                                              # calculs en ligne lances en parallele (9 au maximum)
if [ -e "$SORTIE_DIR" ]; then echo "Le dossier $SORTIE_DIR existe deja : choisir un autre nom."; exit 1; fi

"$PYTHON" "$ICI/fabriquer_robustesse.py" "$SOURCE" "$SORTIE_DIR"
cp "$ICI/robustesse.m" "$ICI/en_ligne_vec.m" "$SORTIE_DIR/"
cd "$SORTIE_DIR"

pids=()
MODE=hors G1=1 G2=$NH SORTIE=hors.csv "$OCTAVE" robustesse.m > hors.log 2>&1 &  pids+=($!)
for k in $(seq 0 $((LOTS-1))); do                   # graines 1 a NE, partagees en LOTS paquets
  a=$((k*NE/LOTS+1)); b=$(((k+1)*NE/LOTS))
  [ "$b" -lt "$a" ] && continue
  MODE=en G1=$a G2=$b SORTIE=en_$k.csv "$OCTAVE" robustesse.m > en_$k.log 2>&1 &  pids+=($!)
done
echec=0; for p in "${pids[@]}"; do wait "$p" || echec=1; done
if [ $echec -ne 0 ]; then echo "Un calcul a echoue :"; tail -n 3 ./*.log; exit 1; fi
"$PYTHON" "$ICI/resumer_robustesse.py" . | tee synthese.txt
