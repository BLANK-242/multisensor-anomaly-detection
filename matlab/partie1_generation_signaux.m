%% =====================================================================
%  PARTIE 1 - GENERATION DES SIGNAUX NORMAUX
%  Objectif : fabriquer les signaux des 3 capteurs dans le cas NORMAL
%  (aucune anomalie). Resultat sauvegarde dans donnees1.mat
% =====================================================================
clear; clc; close all;
rng(42);                                   % hasard fixe : memes resultats a chaque fois
if ~isfolder('figures'), mkdir('figures'); end

%% 1.1 Parametres du systeme
N   = 3*24*60;                             % 3 jours, 1 mesure par minute
t   = (0:N-1)'/60;                         % temps en heures
nom = {'Temperature (deg C)','Humidite (%)','Lumiere (lux)'};
plage     = [16 30; 35 75; 0 1000];        % plages normales [min max]
sig_bruit = [0.3 1.0 15];                  % bruit de chaque capteur

%% 1.2 Generation des signaux
Xref = simuler_normal(N);                  % REFERENCE : sert a apprendre le normal
X0   = simuler_normal(N);                  % TEST sans anomalie (= "AVANT")

%% 1.3 Resultats du cas normal
fprintf('=== PARTIE 1 : RESULTATS DU CAS NORMAL ===\n');
fprintf('%-22s %8s %8s %8s %8s %12s\n','Capteur','Moyenne','Ecart-t.','Min','Max','Dans plage');
for c = 1:3
    dans = 100*mean(X0(:,c) >= plage(c,1) & X0(:,c) <= plage(c,2));
    fprintf('%-22s %8.2f %8.2f %8.2f %8.2f %10.1f %%\n', nom{c}, ...
        mean(X0(:,c)), std(X0(:,c)), min(X0(:,c)), max(X0(:,c)), dans);
end
C = corrcoef(X0);
fprintf('\nCorrelation Temperature-Humidite : %.2f\n', C(1,2));
fprintf('Correlation Temperature-Lumiere  : %.2f\n', C(1,3));

%% 1.4 Figure 1 : les 3 signaux normaux
figure('Name','Partie 1 - Signaux normaux','Position',[50 50 1000 700]);
for c = 1:3
    subplot(3,1,c); hold on;
    plot(t, X0(:,c), 'Color',[0.2 0.4 0.8]);
    plot([t(1) t(end)], [plage(c,1) plage(c,1)], 'g--');
    plot([t(1) t(end)], [plage(c,2) plage(c,2)], 'g--');
    ylabel(nom{c}); grid on;
    if c == 1, title('Signaux NORMAUX (tirets verts = plage normale)'); end
end
xlabel('Temps (heures)');
saveas(gcf, 'figures/p1_signaux_normaux.png');

%% 1.5 Figure 2 : decomposition de la temperature (illustration sur 24 h)
j = 1:24*60;
cycle = 23 + 4*sin(2*pi*(t(j)-9)/24);      % partie deterministe (cycle jour/nuit)
bruit = 0.3*randn(numel(j),1);             % partie aleatoire (bruit du capteur)
figure('Name','Partie 1 - Decomposition','Position',[50 50 1000 600]);
subplot(3,1,1); plot(t(j), cycle,         'b'); ylabel('Cycle');   grid on;
title('Temperature = cycle jour/nuit + bruit');
subplot(3,1,2); plot(t(j), bruit,         'r'); ylabel('Bruit');   grid on;
subplot(3,1,3); plot(t(j), cycle + bruit, 'k'); ylabel('Somme');   grid on;
xlabel('Temps (heures)');
saveas(gcf, 'figures/p1_decomposition_temperature.png');

%% 1.6 Sauvegarde pour la partie suivante
save('donnees1.mat','N','t','nom','plage','sig_bruit','Xref','X0');
fprintf('\nDonnees sauvegardees dans donnees1.mat\n');

%% ===================== FONCTION LOCALE ==============================
function X = simuler_normal(N)
    t = (0:N-1)'/60;
    T = 23 + 4*sin(2*pi*(t-9)/24) + 0.3*randn(N,1);      % cycle de 24 h + bruit
    H = 55 - 1.5*(T-23) + 1.0*randn(N,1);                % baisse quand T monte
    L = max(0, 800*sin(2*pi*(t-6)/24)) + 15*randn(N,1);  % jour de 6 h a 18 h
    L = max(0, L);                                       % lumiere jamais negative
    X = [T H L];
end
