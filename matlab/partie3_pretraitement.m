%% =====================================================================
%  PARTIE 3 - PRETRAITEMENT
%  Objectif : preparer les donnees avant la detection
%   - remplacer les valeurs manquantes (interpolation lineaire)
%   - normaliser (z-score) avec la moyenne et l'ecart-type de la REFERENCE
%  Lit donnees1.mat et donnees2.mat, sauvegarde donnees3.mat
% =====================================================================
clear; clc; close all;
if ~isfolder('figures'), mkdir('figures'); end
load('donnees1.mat');  load('donnees2.mat');

%% 3.1 Valeurs manquantes
manquant = isnan(X);                       % on memorise ou etaient les trous
Xc = fillmissing(X, 'linear');             % interpolation entre les voisins
fprintf('=== PARTIE 3 : PRETRAITEMENT ===\n');
fprintf('Valeurs manquantes avant : %d | apres remplissage : %d\n', sum(manquant(:)), sum(isnan(Xc(:))));

%% 3.2 Normalisation (z-score) avec les parametres de la reference
mu_ref = mean(Xref,1);
sd_ref = std(Xref,0,1);
Xn    = (Xc   - mu_ref)./sd_ref;
Xrefn = (Xref - mu_ref)./sd_ref;
fprintf('\nApres normalisation (reference) : moyenne ~ 0 et ecart-type ~ 1\n');
fprintf('Moyennes : %s\n', mat2str(mean(Xrefn,1),3));
fprintf('Ecarts-types : %s\n', mat2str(std(Xrefn,0,1),3));

%% 3.3 Figure 1 : remplissage des valeurs manquantes (humidite)
figure('Name','Partie 3 - Valeurs manquantes','Position',[50 50 900 400]);
w = 950:1060;
hold on;
plot(t(w), Xc(w,2), 'r.-');                % apres remplissage
plot(t(w), X(w,2),  'b.-');                % avant (avec trou)
legend('APRES (interpolation)','AVANT (trou = NaN)');
xlabel('Temps (h)'); ylabel(nom{2}); grid on;
title('Remplacement des valeurs manquantes');
saveas(gcf, 'figures/p3_valeurs_manquantes.png');

%% 3.4 Figure 2 : normalisation
figure('Name','Partie 3 - Normalisation','Position',[50 50 1100 700]);
for c = 1:3
    subplot(3,2,2*c-1); plot(t, Xc(:,c), 'Color',[0.2 0.4 0.8]); grid on;
    ylabel(nom{c}); if c == 1, title('AVANT normalisation (unites differentes)'); end
    subplot(3,2,2*c);   plot(t, Xn(:,c), 'Color',[0.85 0.4 0.1]); grid on;
    ylabel('z-score');  if c == 1, title('APRES normalisation (meme echelle)'); end
end
xlabel('Temps (heures)');
saveas(gcf, 'figures/p3_normalisation.png');

%% 3.5 Sauvegarde
save('donnees3.mat','manquant','Xc','Xn','Xrefn','mu_ref','sd_ref');
fprintf('\nDonnees sauvegardees dans donnees3.mat\n');
