"""Fabrique une copie Octave des scripts MATLAB, sans jamais modifier les originaux.

Pourquoi : dans un script MATLAB, les fonctions locales se mettent A LA FIN du fichier.
Octave les refuse a cet endroit. Ce programme les sort donc dans des fichiers separes,
charge le paquet 'statistics' (fillmissing) et cache les fenetres des figures.
AUCUN calcul n'est modifie : ce sont les memes lignes que dans les fichiers MATLAB.

Usage : python preparer_octave.py <dossier des .m MATLAB> <dossier de sortie>
"""
import re
import shutil
import sys
from pathlib import Path

PRELUDE = (
    "pkg load statistics\n"
    "warning('off','all');\n"
    "set(0,'defaultfigurevisible','off');\n"
    # fltk ne sait pas enregistrer une figure cachee ; gnuplot, fourni avec Octave, sait le faire.
    # La 1re figure charge fltk et annule le choix : on en ouvre une avant de choisir.
    "close(figure());\n"
    "if any(strcmp(available_graphics_toolkits(),'gnuplot')), graphics_toolkit('gnuplot'); end\n"
)


def separer(texte: str) -> tuple[str, dict[str, str]]:
    """Separe le corps du script et ses fonctions locales (a partir du 1er 'function')."""
    m = re.search(r"^function\b", texte, flags=re.M)
    if not m:
        return texte, {}
    corps, reste = texte[: m.start()], texte[m.start():]
    fonctions = {}
    for bloc in re.split(r"(?m)^(?=function\b)", reste):
        if not bloc.strip():
            continue
        entete = bloc.splitlines()[0]
        nom = re.match(r"function\s+(?:[^=]*=\s*)?(\w+)", entete).group(1)
        fonctions[nom] = bloc.rstrip() + "\n"
    return corps, fonctions


def main() -> None:
    source, sortie = Path(sys.argv[1]), Path(sys.argv[2])
    sortie.mkdir(parents=True, exist_ok=True)
    toutes: dict[str, str] = {}
    for f in sorted(source.glob("*.m")):
        texte = f.read_text(encoding="utf-8").replace("\r\n", "\n")
        if re.match(r"(?:\s*%[^\n]*\n|\s*\n)*\s*function\b", texte):   # fichier de fonction : copie simple
            (sortie / f.name).write_text(texte, encoding="utf-8", newline="\n")
            print(f"{f.name}: fichier de fonction, copie telle quelle")
            continue
        corps, fonctions = separer(texte)
        for nom, code in fonctions.items():
            if nom in toutes and toutes[nom] != code:
                raise SystemExit(f"fonction {nom} definie differemment dans deux fichiers")
            toutes[nom] = code
        corps = re.sub(r"\bclc;\s*", "", corps)                 # pas de console a effacer
        corps = re.sub(r"pause\(1\);", "", corps)               # pas d'attente inutile
        (sortie / f.name).write_text(PRELUDE + corps, encoding="utf-8", newline="\n")
        print(f"{f.name}: script" + (f" + fonctions {', '.join(fonctions)}" if fonctions else ""))
    for f in sorted(source.glob("flux_*.txt")):                 # flux relus par surveillance_directe
        shutil.copy(f, sortie / f.name)
    for nom, code in toutes.items():
        (sortie / f"{nom}.m").write_text(code, encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
