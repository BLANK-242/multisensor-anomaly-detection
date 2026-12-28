"""Transforme les scripts du projet en fonctions, pour les relancer avec plusieurs graines.

Le code de calcul n'est pas recopie a la main : il est extrait des fichiers .m, puis seules
la graine, les figures et l'ecriture dans des fichiers sont retirees.
Usage : python fabriquer_robustesse.py <dossier .m MATLAB> <dossier de sortie>
"""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from preparer_octave import separer  # noqa: E402

src, out = Path(sys.argv[1]), Path(sys.argv[2])
out.mkdir(parents=True, exist_ok=True)


def lire(nom: str) -> tuple[str, dict[str, str]]:
    return separer((src / nom).read_text(encoding="utf-8").replace("\r\n", "\n"))


def entre(texte: str, debut: str, fin: str) -> str:
    i = texte.index(debut)
    return texte[i: texte.index(fin, i)]


def une_fois(texte: str, ancien: str, nouveau: str) -> str:
    assert texte.count(ancien) == 1, (texte.count(ancien), ancien)
    return texte.replace(ancien, nouveau)


# ---------------------------------------------------------------- pipeline hors ligne
p1, f1 = lire("partie1_generation_signaux.m")
p2, _ = lire("partie2_injection_anomalies.m")
p3, _ = lire("partie3_pretraitement.m")
p4, _ = lire("partie4_detection.m")
p5, f5 = lire("partie5_evaluation.m")
detection = entre(p4, "%% 4.1", "%% 4.6")
corps = "\n".join([
    "rng(graine);",
    entre(p1, "%% 1.1", "%% 1.3"),
    entre(p2, "%% 2.1", "%% 2.2"),
    entre(p3, "%% 3.1", "%% 3.3"),
    detection,
    "D = [Dm det];  res = zeros(5,7);",
    "for i = 1:5, res(i,:) = metriques(vrai, D(:,i)); end",
    "cou = zeros(6,1); for e = 1:6, cou(e) = 100*mean(det(E{e,3})); end",
    "cm = zeros(6,4); for e = 1:6, cm(e,:) = 100*mean(Dm(E{e,3},:),1); end",
])
# temoin : meme signal SANS anomalie (X0), meme detecteur
temoin = "\n".join([
    "X = X0;  manquant = isnan(X);  Xc = X;  Xn = (Xc - mu_ref)./sd_ref;",
    detection,
    "cou0 = zeros(6,1); for e = 1:6, cou0(e) = 100*mean(det(E{e,3})); end",
])
muet = lambda c: re.sub(r"(?m)^\s*fprintf\([^;]*?\);[^\n]*$", "", re.sub(r"\.\.\.\s*\n\s*", "", c))
# les boucles 'for ... end' qui ne contenaient que des fprintf restent valides (vides)
(out / "hors_ligne.m").write_text(
    "function [res, cou, cm, cou0] = hors_ligne(graine)\n" + muet(corps) + "\n" + muet(temoin) + "\nend\n",
    encoding="utf-8", newline="\n")

# ---------------------------------------------------------------- simulation en ligne
s, fs = lire("simulation_anomalies.m")
calcul = entre(s, "%% 1. PARAMETRES", "types = {'pic'")
calcul = une_fois(calcul, "[flux, vrai, evt] = emuler_capteurs(N, Ncal, Te);",
                  "[flux, vrai, evt, flux_sain] = emuler_capteurs(N, Ncal, Te);  if sans_panne, flux = flux_sain; end")
emu = fs["emuler_capteurs"]
emu = une_fois(emu, "function [flux, vrai, evt] = emuler_capteurs(N, Ncal, Te)",
               "function [flux, vrai, evt, flux_sain] = emuler_capteurs(N, Ncal, Te)")
emu = une_fois(emu, "    Xm  = [T_m H_m L_m];\n", "    Xm  = [T_m H_m L_m];   X_sain = Xm;\n")
emu = emu.rstrip()
assert emu.endswith("end")
emu = emu[:-3] + ("    flux_sain = cell(N,1);\n    for k = 1:N, flux_sain{k} = sprintf('%.1f,%.1f,%d', "
                  "X_sain(k,1), X_sain(k,2), round(X_sain(k,3))); end\nend\n")
(out / "en_ligne.m").write_text(
    "function [alarme, cause, vrai, evt, mon, tol] = en_ligne(graine, sans_panne)\nrng(graine);\n"
    + calcul + "\nend\n", encoding="utf-8", newline="\n")
for nom, code in {**f1, **f5, **fs, "emuler_capteurs": emu}.items():
    (out / f"{nom}.m").write_text(code, encoding="utf-8", newline="\n")
print("ecrit :", ", ".join(sorted(p.name for p in out.glob("*.m"))))
