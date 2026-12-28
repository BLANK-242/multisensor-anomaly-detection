%% =====================================================================
%  PARTIE 4 - DETECTION DES ANOMALIES (4 methodes + fusion)
%   M1 : plage normale          -> valeurs hors limites ou manquantes
%   M2 : residu glissant        -> pics et sauts brusques
%   M3 : capteur bloque         -> variance glissante quasi nulle
%   M4 : distance de Mahalanobis-> incoherence entre les 3 capteurs
%  Lit donnees1..3.mat, sauvegarde donnees4.mat
% =====================================================================
clear; clc; close all;
if ~isfolder('figures'), mkdir('figures'); end
load('donnees1.mat');  load('donnees2.mat');  load('donnees3.mat');

%% 4.1 M1 : plage normale
hors = Xc < plage(:,1)' | Xc > plage(:,2)';
D1 = any(hors | manquant, 2);

%% 4.2 M2 : residu par rapport a la mediane glissante
r   = Xc - movmedian(Xc, 31);                          % ecart a la tendance (31 min)
sig = 1.4826*median(abs(r - median(r,1)), 1);          % ecart-type robuste (MAD)
k   = 5;                                               % seuil : 5 sigma
D2  = any(abs(r) > k*sig, 2);

%% 4.3 M3 : capteur bloque
ecart = movstd(Xc, 15);                                % variation sur 15 min
D3 = any(ecart < 0.1*sig_bruit, 2);

%% 4.4 M4 : distance de Mahalanobis
S     = cov(Xrefn);                                    % comment les capteurs varient ensemble
d_ref = sqrt(sum((Xrefn/S).*Xrefn, 2));
d     = sqrt(sum((Xn/S).*Xn, 2));
tmp   = sort(d_ref);
seuil = tmp(ceil(0.995*N));                            % 99,5e percentile de la reference
D4 = d > seuil;

%% 4.5 Fusion : alarme si au moins une methode detecte
Dm  = [D1 D2 D3 D4];
det = any(Dm, 2);
fprintf('=== PARTIE 4 : DETECTION ===\n');
nomM = {'M1 plage','M2 residu','M3 bloque','M4 Mahalanobis'};
for m = 1:4
    fprintf('%-16s : %5d mesures signalees\n', nomM{m}, sum(Dm(:,m)));
end
fprintf('%-16s : %5d mesures signalees (sur %d)\n', 'FUSION', sum(det), N);
fprintf('Seuil Mahalanobis : %.2f\n', seuil);

%% 4.6 Figure : le principe de chaque methode
figure('Name','Partie 4 - Methodes de detection','Position',[50 50 1200 750]);

subplot(2,2,1); hold on;                               % M1 sur la temperature
plot(t, Xc(:,1), 'Color',[0.2 0.4 0.8]);
plot([t(1) t(end)], [plage(1,1) plage(1,1)], 'g--');
plot([t(1) t(end)], [plage(1,2) plage(1,2)], 'g--');
plot(t(hors(:,1)), Xc(hors(:,1),1), 'ro', 'MarkerSize',4);
title('M1 : plage normale (temperature)'); ylabel(nom{1}); grid on;

subplot(2,2,2); hold on;                               % M2 sur la temperature
plot(t, abs(r(:,1)), 'Color',[0.2 0.4 0.8]);
plot([t(1) t(end)], k*sig(1)*[1 1], 'r--');
title('M2 : residu |mesure - mediane| (temperature)'); ylabel('Residu'); grid on;

subplot(2,2,3); hold on;                               % M3 sur la lumiere
plot(t, ecart(:,3), 'Color',[0.2 0.4 0.8]);
plot([t(1) t(end)], 0.1*sig_bruit(3)*[1 1], 'r--');
title('M3 : variation sur 15 min (lumiere)'); ylabel('Ecart-type'); xlabel('Temps (h)'); grid on;

subplot(2,2,4); hold on;                               % M4
plot(t, d, 'Color',[0.2 0.4 0.8]);
plot([t(1) t(end)], seuil*[1 1], 'r--');
title('M4 : distance de Mahalanobis'); ylabel('Distance'); xlabel('Temps (h)'); grid on;
saveas(gcf, 'figures/p4_methodes_detection.png');

%% 4.7 Sauvegarde
save('donnees4.mat','Dm','det','d','seuil','r','sig','ecart');
fprintf('\nDonnees sauvegardees dans donnees4.mat\n');
