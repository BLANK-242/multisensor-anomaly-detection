%% =====================================================================
%  PARTIE 2 - INJECTION DES ANOMALIES
%  Objectif : modifier le signal normal a des positions connues pour
%  creer 6 types d'anomalies. On compare AVANT (normal) et APRES.
%  Lit donnees1.mat, sauvegarde donnees2.mat
% =====================================================================
clear; clc; close all;
if ~isfolder('figures'), mkdir('figures'); end
load('donnees1.mat');

%% 2.1 Injection
X    = X0;                                 % copie du signal normal
vrai = false(N,1);                         % vrai(k)=true : la mesure k est une anomalie
E    = cell(6,3);                          % {nom, capteur, indices}

idx = [500 1800 3200];                     % 1. pics de temperature : +10 deg C
X(idx,1) = X(idx,1) + 10;                  vrai(idx) = true;
E(1,:) = {'1. Pics de temperature', 1, idx};

idx = 1000:1010;                           % 2. valeurs manquantes d'humidite
X(idx,2) = NaN;                            vrai(idx) = true;
E(2,:) = {'2. Valeurs manquantes (humidite)', 2, idx};

idx = 2100:2400;                           % 3. capteur de lumiere bloque
X(idx,3) = X(2100,3);                      vrai(idx) = true;
E(3,:) = {'3. Capteur de lumiere bloque', 3, idx};

idx = 3300:3600;                           % 4. derive de l'humidite : 0 a +25 %
X(idx,2) = X(idx,2) + linspace(0,25,numel(idx))';  vrai(idx) = true;
E(4,:) = {'4. Derive de l''humidite', 2, idx};

idx = 3800:4000;                           % 5. saut de niveau : +6 deg C
X(idx,1) = X(idx,1) + 6;                   vrai(idx) = true;
E(5,:) = {'5. Saut de niveau (temperature)', 1, idx};

idx = 4100:4150;                           % 6. lumiere forte la nuit : +600 lux
X(idx,3) = X(idx,3) + 600;                 vrai(idx) = true;
E(6,:) = {'6. Lumiere anormale la nuit', 3, idx};

%% 2.2 Tableau recapitulatif
fprintf('=== PARTIE 2 : ANOMALIES INJECTEES ===\n');
fprintf('%-34s %-22s %-12s\n','Anomalie','Capteur','Mesures');
for e = 1:6
    ii = E{e,3};
    if all(diff(ii) == 1), pos = sprintf('%d a %d', ii(1), ii(end));
    else, pos = strjoin(arrayfun(@num2str, ii, 'UniformOutput', false), ', '); end
    fprintf('%-34s %-22s %s\n', E{e,1}, nom{E{e,2}}, pos);
end
fprintf('\nTotal de mesures anormales : %d sur %d (%.1f %%)\n', sum(vrai), N, 100*mean(vrai));

%% 2.3 Figure : AVANT (bleu) / APRES (rouge) pour chaque anomalie
figure('Name','Partie 2 - Avant / Apres','Position',[50 50 1300 750]);
for e = 1:6
    subplot(2,3,e); hold on;
    c = E{e,2};  ii = E{e,3};
    a = max(1, ii(1)-150);  b = min(N, ii(end)+150);
    h1 = plot(t(a:b), X0(a:b,c), 'Color',[0.2 0.4 0.8], 'LineWidth',1.2);
    h2 = plot(t(a:b), X(a:b,c),  'Color',[0.85 0.2 0.2], 'LineWidth',1.2);
    title(E{e,1}, 'FontSize',9);  ylabel(nom{c});  xlabel('Temps (h)');  grid on;
    if e == 1, legend([h1 h2], {'AVANT (normal)','APRES (anomalie)'}, 'Location','best'); end
end
saveas(gcf, 'figures/p2_avant_apres.png');

%% 2.4 Sauvegarde
save('donnees2.mat','X','vrai','E');
fprintf('\nDonnees sauvegardees dans donnees2.mat\n');
