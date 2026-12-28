% Relance les deux chaines avec plusieurs graines de hasard et ecrit un CSV (lance par lancer_robustesse.sh).
% Variables d'environnement : MODE = hors | en ; G1, G2 = premiere et derniere graine ; SORTIE = fichier CSV
pkg load statistics; warning('off','all');
mode = getenv('MODE'); g1 = str2double(getenv('G1')); g2 = str2double(getenv('G2'));
f = fopen(getenv('SORTIE'),'w');
for g = g1:g2
  if strcmp(mode,'hors')
    [res, cou, cm, cou0] = hors_ligne(g);
    for i = 1:5, fprintf(f,'%d,methode,%d,%s\n', g, i, strjoin(arrayfun(@(x) sprintf('%.6g',x), res(i,:), 'UniformOutput',false), ',')); end
    for e = 1:6, fprintf(f,'%d,anomalie,%d,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f\n', g, e, cou(e), cou0(e), cm(e,:)); end
  else
    [al, ca, vrai, evt, mon, tol, al0, ca0] = en_ligne_vec(g);   % al0 : temoin, meme journee SANS panne
    fa = al & ~tol & mon;
    fprintf(f,'%d,global,%d,%d,%d,%d,%d,%d,%d,%d\n', g, sum(al&vrai&mon), sum(fa), sum(~al&vrai&mon), ...
      sum(~tol&mon), sum(diff([0;fa(:)])==1), sum(al0&mon), sum(ca0(mon,2)), sum(ca0(mon,4)));
    for e = 1:size(evt,1)
      ab = evt(e,1):evt(e,2);
      fprintf(f,'%d,evt,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d\n', g, evt(e,3), evt(e,4), numel(ab), any(al(ab)), ...
        any(al(ab) & ~al0(ab)), any(al0(ab)), any(ca(ab,1)), any(ca(ab,2)), any(ca(ab,3)), any(ca(ab,4)));
    end
  end
end
fclose(f);
