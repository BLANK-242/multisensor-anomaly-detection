% Compare la version vectorisee a la boucle d'origine, mesure par mesure
pkg load statistics; warning('off','all'); g = str2double(getenv('G1'));
[a, c, v, e] = en_ligne(g, false); [a2, c2, v2, e2, m, t, a0] = en_ligne_vec(g);
if exist('OCTAVE_VERSION','builtin'), fflush(stdout); end
printf('graine %d : alarmes identiques=%d, causes identiques=%d, pannes identiques=%d (%d alarmes)\n', ...
  g, isequal(a,a2), isequal(logical(c),c2), isequal(e,e2)&&isequal(v,v2), sum(a2));
