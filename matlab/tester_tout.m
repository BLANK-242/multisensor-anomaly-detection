%% =====================================================================
%  TEST DU PROJET EN UNE COMMANDE
%  Lance les 3 programmes, relit les resultats qu'ils ecrivent, puis affiche
%  OK ou "a verifier" pour chacun. Ecrit resultats_test.txt
%  Intervalles : minimum et maximum sur 100 et 80 autres tirages au hasard.
%  Duree : 1 a 2 minutes. Des figures s'ouvrent et se ferment toutes seules.
% =====================================================================
clear; clc; close all;
if isempty(regexp(fileread('surveillance_directe.m'), 'source\s*=\s*''rejeu''\s*;', 'once'))
    error('Mettre source = ''rejeu'' en haut de surveillance_directe.m, puis relancer tester_tout.');
end

%% 1. Lancer les 3 programmes
prog = {'lancer_tout','simulation_anomalies','surveillance_directe'};
fic  = {'resultats_evaluation.txt','resultats_simulation.txt','resultats_direct.txt'};
panne = cell(1,3);
for p = 1:3, panne{p} = essayer(prog{p}); end
close all; clc;

%% 2. Relire les resultats : {programme, mesure, motif a chercher, minimum, maximum}
F1 = '^%s.* ([\\d.]+)\\s*$';                      % le F1 est le dernier nombre de la ligne
V = {1, 'F1 de M1 (plage)',          sprintf(F1,'M1 plage'),       0.41, 0.43
     1, 'F1 de M2 (residu)',         sprintf(F1,'M2 residu'),      0.01, 0.06
     1, 'F1 de M3 (bloque)',         sprintf(F1,'M3 bloque'),      0.49, 0.50
     1, 'F1 de M4 (Mahalanobis)',    sprintf(F1,'M4 Mahalanobis'), 0.68, 0.70
     1, 'F1 de la fusion',           sprintf(F1,'FUSION'),         0.87, 0.92
     2, 'F1 par mesure',             'F1 ([\d.]+)',                0.09, 0.94
     2, 'Fausses alarmes (%)',       'episodes, ([\d.]+) %',       0.5,  15
     3, 'Mesures en alarme, M1',     'alarme\s*: M1 (\d+)',        16,   16
     3, 'Mesures en alarme, M2',     'alarme\s*:.* M2 (\d+)',      56,   56
     3, 'Mesures en alarme, M3',     'alarme\s*:.* M3 (\d+)',      0,    0
     3, 'Mesures en alarme, M4',     'alarme\s*:.* M4 (\d+)',      63,   63
     3, 'Mesures en alarme, total',  'alarme\s*:.* total (\d+)',   95,   95};

if exist('resultats_test.txt','file'), delete('resultats_test.txt'); end
diary('resultats_test.txt');
fprintf('=== TEST DU PROJET (version %s) ===\n\n', version);
ligne = '%-22s %-26s %8s   %-14s %s\n';
fprintf(ligne, 'Programme','Mesure','Obtenu','Attendu','Verdict');
verdict = {'a verifier','OK'};   bon = 0;
for k = 1:size(V,1)
    x  = lire_nombre(fic{V{k,1}}, V{k,3}, panne{V{k,1}});
    ok = x >= V{k,4} && x <= V{k,5};   bon = bon + ok;
    attendu = sprintf('%g a %g', V{k,4:5});
    if V{k,4} == V{k,5}, attendu = sprintf('%g', V{k,4}); end
    fprintf(ligne, prog{V{k,1}}, V{k,2}, sprintf('%g',x), attendu, verdict{ok+1});
end

%% 3. Les figures sont-elles enregistrees ?
fig = {'p1_signaux_normaux','p1_decomposition_temperature','p2_avant_apres','p3_valeurs_manquantes', ...
       'p3_normalisation','p4_methodes_detection','p5_evaluation','p6_vue_globale', ...
       's1_surveillance_en_ligne','s2_distance_mahalanobis','d1_surveillance_directe'};
n = 0;
for k = 1:numel(fig), n = n + isfile(['figures/' fig{k} '.png']); end
ok = n == numel(fig);   bon = bon + ok;
fprintf(ligne, 'les trois', 'Figures enregistrees', sprintf('%d',n), sprintf('%d',numel(fig)), verdict{ok+1});

%% 4. Conclusion
for p = 1:3
    if ~isempty(panne{p}), fprintf('\nERREUR dans %s :\n%s\n', prog{p}, panne{p}); end
end
fprintf('\n%d verifications OK sur %d. ', bon, size(V,1)+1);
if bon == size(V,1)+1, fprintf('Les 3 programmes fonctionnent sur cet ordinateur.\n');
else, fprintf('Regarder les lignes "a verifier" ci-dessus.\n'); end
fprintf('Non teste ici : Proteus, com0com et le port COM.\n');
diary off;

%% ===================== FONCTIONS LOCALES ============================
function message = essayer(nom)
    % Chaque programme commence par "clear" : lance ici, il n'efface que les variables de cette fonction
    try
        run(nom);   message = '';
    catch e
        diary off;   message = e.message;
    end
end

function x = lire_nombre(fichier, motif, panne)
    % Dernier nombre trouve par le motif ; NaN si le programme s'est arrete ou n'a rien ecrit
    x = NaN;
    if ~isempty(panne) || ~isfile(fichier), return; end
    m = regexp(fileread(fichier), motif, 'tokens', 'lineanchors', 'dotexceptnewline');
    if ~isempty(m), x = str2double(m{end}{1}); end
end
