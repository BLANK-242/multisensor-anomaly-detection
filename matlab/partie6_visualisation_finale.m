%% =====================================================================
%  PARTIE 6 - VISUALISATION FINALE
%  Vue globale : signal, anomalies reelles (orange) et alarmes (rouge)
%  Lit donnees1..4.mat
% =====================================================================
clear; clc; close all;
if ~isfolder('figures'), mkdir('figures'); end
load('donnees1.mat');  load('donnees2.mat');  load('donnees3.mat');  load('donnees4.mat');

figure('Name','Partie 6 - Vue globale','Position',[50 50 1000 700]);
for c = 1:3
    subplot(3,1,c); hold on;
    h1 = plot(t, X(:,c), 'Color',[0.2 0.4 0.8]);
    h2 = plot(t(vrai), Xc(vrai,c), '.', 'Color',[1 0.6 0], 'MarkerSize',10);
    h3 = plot(t(det),  Xc(det,c),  'ro', 'MarkerSize',4);
    ylabel(nom{c}); grid on;
    if c == 1
        legend([h1 h2 h3], {'Signal','Anomalie reelle','Detectee'}, ...
            'Location','northoutside','Orientation','horizontal');
    end
end
xlabel('Temps (heures)');
saveas(gcf, 'figures/p6_vue_globale.png');
fprintf('Figure enregistree dans figures/p6_vue_globale.png\n');
