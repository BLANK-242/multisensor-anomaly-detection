%% =====================================================================
%  FIGURES DE SYNTHESE
%  Redessine en grand les resultats deja sauvegardes (aucun nouveau calcul de detection).
%  A lancer apres : lancer_tout, simulation_anomalies, surveillance_directe
% =====================================================================
clear; clc; close all;
if ~isfolder('figures'), mkdir('figures'); end
bleu = [0.2 0.4 0.8];  orange = [1 0.6 0];  rouge = [0.85 0.2 0.2];  fond = [1 0.9 0.74];
nom  = {'T (°C)','H (%)','L (lux)'};

load('donnees1.mat','t','X0','plage');  load('donnees2.mat');
load('donnees3.mat','Xc');  load('donnees4.mat');
hautT = [34 78 900];  basT = [16 42 -20];

%% Figure 0 : bandeau (temperature et anomalies)
nouvelle_figure(13, 2.6);  hold on;
plot(t, X(:,1), 'Color',bleu, 'LineWidth',2);
k = E{5,3};           plot(t(k), X(k,1), 'Color',orange, 'LineWidth',3);
for i = E{1,3}, plot(t(i-1:i+1), X(i-1:i+1,1), 'Color',orange, 'LineWidth',3); end
xlim([0 72]);  ylim([17 35]);  axis off;  set(gca,'Position',[0 0.02 1 0.96]);
enregistrer('figures/fs0_titre.png');

%% Figure 1 : les 3 signaux et les 6 anomalies injectees
nouvelle_figure(5.9, 3.7);   grad = {[20 30], [50 70], [0 400 800]};
for c = 1:3
    ax(c) = subplot(3,1,c); hold on;                                             %#ok<SAGROW>
    for e = 1:6
        if E{e,2} ~= c, continue; end
        ii = E{e,3};
        if e == 1, zones = [ii(:)-8, ii(:)+8]; else, zones = [ii(1) ii(end)]; end
        for z = 1:size(zones,1)
            x = t(min(max(zones(z,:),1),numel(t)));
            patch([x(1) x(2) x(2) x(1)], [basT(c) basT(c) hautT(c) hautT(c)], fond, 'EdgeColor','none');
            text(mean(x), hautT(c), sprintf(' %d', e), 'FontSize',12, 'FontWeight','bold', ...
                'HorizontalAlignment','center', 'VerticalAlignment','bottom', 'Color',[0.75 0.4 0]);
        end
    end
    plot(t, X(:,c), 'Color',bleu, 'LineWidth',1);
    habiller(nom{c}, [0 72], [basT(c) hautT(c)]);   set(gca, 'YTick',grad{c}, 'XTick',0:12:72);
end
xlabel('Temps (h)');   placer(ax, 0.155, 0.283, 0.20);
enregistrer('figures/fs1_anomalies.png');

%% Figure 2 : le principe des 4 methodes (ensemble, puis un panneau par methode)
D = struct('t',t, 'Xc',Xc, 'plage',plage, 'r',r, 'sig',sig, 'ecart',ecart, 'd',d, 'seuil',seuil);
nouvelle_figure(6.8, 4.4);
for k = 1:4
    subplot(2,2,k);  dessiner_methode(k, D);
    if k > 2, xlabel('Temps (h)'); end
end
enregistrer('figures/fs2_methodes.png');
for k = 1:4
    nouvelle_figure(4.0, 2.0);  dessiner_methode(k, D);  title('');  xlabel('Temps (h)');
    set(gca, 'Position',[0.17 0.27 0.80 0.68]);
    enregistrer(sprintf('figures/fs2_M%d.png', k));
end

%% Figure 3 : pourquoi M2 donne de fausses alarmes sur la lumiere
nouvelle_figure(4.0, 2.3);  hold on;
j = 1:1440;   k = j(abs(r(j,3)) > 5*sig(3));
plot(t(j), r(j,3), 'Color',bleu);
plot([0 24],  5*sig(3)*[1 1], '--', 'Color',rouge, 'LineWidth',1.5);
plot([0 24], -5*sig(3)*[1 1], '--', 'Color',rouge, 'LineWidth',1.5);
plot(t(k), r(k,3), 'o', 'Color',rouge, 'MarkerSize',5, 'LineWidth',1.2);
etiquette(0.6, 56, 'seuil', rouge);
habiller('résidu (lux)', [0 24], [-65 65]);  xlabel('Temps (h), premier jour');
set(gca, 'XTick',0:6:24, 'YTick',-50:25:50, 'Position',[0.17 0.24 0.80 0.72]);
enregistrer('figures/fs3_fausses_alarmes_M2.png');

%% Figure 4 : pourquoi l'anomalie 6 passe inapercue
nouvelle_figure(4.0, 2.3);
j = 4021:4260;  ii = E{6,3};
subplot(2,1,1); hold on;
patch(t(ii([1 end end 1])), [-20 -20 900 900], fond, 'EdgeColor','none');
plot(t(j), X(j,3), 'Color',bleu, 'LineWidth',1.2);
habiller('L (lux)', t(j([1 end]))', [-20 900]);
set(gca, 'XTick',67:71, 'XTickLabel',{}, 'YTick',[0 400 800], 'Position',[0.17 0.64 0.80 0.32]);
subplot(2,1,2); hold on;
patch(t(ii([1 end end 1])), [0 0 4 4], fond, 'EdgeColor','none');
plot(t(j), d(j), 'Color',bleu);
plot(t(j([1 end])), seuil*[1 1], '--', 'Color',rouge, 'LineWidth',1.5);
etiquette(67.05, 3.6, 'seuil', rouge);
habiller('d', t(j([1 end]))', [0 4]);  xlabel('Temps (h)');
set(gca, 'XTick',67:71, 'YTick',0:2:4, 'Position',[0.17 0.24 0.80 0.32]);
enregistrer('figures/fs4_anomalie6.png');

%% Figure 5 : simulation en ligne (signaux, puis pannes et alarmes sur 3 lignes)
if exist('donnees_simulation.mat','file')
    s = load('donnees_simulation.mat');
    nouvelle_figure(5.2, 3.9);
    lim = [14 34; 25 80; 0 1100];   grad = {[20 30], [40 60 80], [0 500 1000]};
    for c = 1:3
        axes('Position',[0.225 0.82-0.18*(c-1) 0.745 0.145]);  hold on;
        plot(s.t, s.Xall(:,c), 'Color',bleu);
        for e = find(s.evt(:,4) == c)'                       % panne : seulement sur le capteur touche
            k = s.evt(e,1):s.evt(e,2);
            plot(s.t(k), s.Xall(k,c), '.', 'Color',orange, 'MarkerSize',9);
        end
        plot(s.t(s.Ncal)*[1 1], lim(c,:), 'k--');
        habiller(nom{c}, [0 120], lim(c,:));  set(gca, 'YTick',grad{c}, 'XTick',0:24:120, 'XTickLabel',{});
        if c == 1
            text(24, 35, 'calibration', 'FontSize',11, 'HorizontalAlignment','center', 'VerticalAlignment','top');
            text(72, 35, 'surveillance', 'FontSize',11, 'HorizontalAlignment','center', 'VerticalAlignment','top');
        end
    end
    tol = movmax(double(s.vrai),[15 0]) > 0;                 % meme tolerance que simulation_anomalies.m
    ligne = {s.vrai, s.alarme & tol, s.alarme & ~tol};  coul = {orange, rouge, [0.35 0.38 0.44]};
    axes('Position',[0.225 0.155 0.745 0.215]);  hold on;
    for m = 1:3
        for x = s.t(ligne{m})', plot([x x], 3-m+[0.18 0.82], 'Color',coul{m}, 'LineWidth',1.2); end
    end
    plot(s.t(s.Ncal)*[1 1], [0 3], 'k--');
    habiller('', [0 120], [0 3]);  xlabel('Temps (h)');
    set(gca, 'XTick',0:24:120, 'YTick',[0.5 1.5 2.5], 'YTickLabel',{'fausse alarme','alarme juste','panne réelle'}, ...
        'FontSize',11, 'YGrid','off');
    enregistrer('figures/fs5_en_ligne.png');
end

%% Figure 6 : surveillance en direct (bandes rouges = alarme)
if exist('donnees_direct.mat','file')
    s = load('donnees_direct.mat');   j = (1:s.n)';
    al  = s.alarme(j);
    deb = find(diff([false; al]) == 1);   fin = find(diff([al; false]) == -1);
    nouvelle_figure(5.2, 3.3);
    for c = 1:3
        ax(c) = subplot(3,1,c);  hold on;                                        %#ok<SAGROW>
        v = s.X(j,c);  m = max(max(v)-min(v), 1);  lim = [min(v)-0.2*m, max(v)+0.2*m];
        h3 = [];
        for z = 1:numel(deb)
            x  = [s.t(deb(z))-1, s.t(fin(z))+1];
            h3 = patch(x([1 2 2 1]), lim([1 1 2 2]), [1 0.80 0.80], 'EdgeColor','none');
        end
        h1 = plot(s.t(j), v, 'Color',bleu, 'LineWidth',2);
        plot(s.t(s.Ncal)*[1 1], lim, 'k--');
        habiller(nom{c}, [0 s.t(s.n)], lim);
        if max(v) > min(v), set(gca, 'YTick',round([min(v) max(v)])); end
        if c == 1 && ~isempty(h3), lg = legend([h1 h3], {'Signal','Alarme'}, 'Orientation','horizontal');
        elseif c == 1, lg = legend(h1, {'Signal'}); end
    end
    xlabel('Temps (s)');  placer(ax, 0.18, 0.25, 0.21);  set(lg, 'Position',[0.30 0.905 0.50 0.07], 'FontSize',11, 'Box','off');
    enregistrer('figures/fs6_direct.png');
end
fprintf('Figures enregistrees dans figures/fs*.png\n');

%% ===================== FONCTIONS LOCALES ============================
function dessiner_methode(k, D)
    bleu = [0.2 0.4 0.8];  rouge = [0.85 0.2 0.2];  vert = [0.1 0.55 0.2];  hold on;
    switch k
        case 1
            plot(D.t, D.Xc(:,1), 'Color',bleu);
            for b = D.plage(1,:), plot([0 72], [b b], '--', 'Color',vert, 'LineWidth',1.5); end
            i = find(D.Xc(:,1) < D.plage(1,1) | D.Xc(:,1) > D.plage(1,2));
            plot(D.t(i), D.Xc(i,1), 'o', 'Color',rouge, 'MarkerSize',4);
            etiquette(12, 32.8, 'limites normales', vert);
            habiller('T (°C)', [0 72], [14 35]);  title('M1 : plage normale');
        case 2
            plot(D.t, abs(D.r(:,1)), 'Color',bleu);
            plot([0 72], 5*D.sig(1)*[1 1], '--', 'Color',rouge, 'LineWidth',1.5);
            etiquette(12, 2.7, 'seuil', rouge);
            habiller('|résidu| (°C)', [0 72], [0 12]);  title('M2 : écart à la médiane glissante');
        case 3
            plot(D.t, D.ecart(:,3), 'Color',bleu);
            plot([0 72], 1.5*[1 1], '--', 'Color',rouge, 'LineWidth',1.5);
            etiquette(42.5, 35, sprintf('axe coupé\nà 40 lux'), [0.35 0.38 0.44]);  etiquette(1, 35, 'seuil : 1,5 lux', rouge);
            habiller('écart-type (lux)', [0 72], [0 40]);  title('M3 : variation sur 15 min');
        case 4
            plot(D.t, D.d, 'Color',bleu);
            plot([0 72], D.seuil*[1 1], '--', 'Color',rouge, 'LineWidth',1.5);
            etiquette(12, 6, 'seuil', rouge);
            habiller('distance d', [0 72], [0 28]);  title('M4 : distance de Mahalanobis');
    end
    set(gca, 'XTick',0:12:72);
end

function etiquette(x, y, texte, couleur)
    text(x, y, texte, 'FontSize',10, 'Color',couleur, 'VerticalAlignment','middle', 'BackgroundColor','w', 'Margin',1);
end

function placer(ax, bas, pas, haut)
    % 3 axes empiles : graduations de temps seulement en bas
    for c = 1:3, set(ax(c), 'Position',[0.145 bas+pas*(3-c) 0.82 haut]); end
    set(ax(1:2), 'XTickLabel',{});
end

function nouvelle_figure(l, h)
    f = figure('Position',[50 50 100*l 100*h], 'PaperUnits','inches', 'PaperPosition',[0 0 l h], 'Color','w');
    if isprop(f,'Theme'), f.Theme = 'light'; end      % MATLAB recent en mode sombre : figure claire quand meme
end

function habiller(y, limx, limy)
    ylabel(y);  xlim(limx);  ylim(limy);  grid on;  box off;
    set(gca, 'FontSize',12, 'Layer','top', 'TickDir','out');
end

function enregistrer(fichier)
    print(gcf, fichier, '-dpng', '-r300');
end
