%% =====================================================================
%  DETECTION D'ANOMALIES - SIMULATION "CAS REEL"
%  Capteurs : temperature, humidite, lumiere
%
%  Principe : le detecteur ne connait PAS les anomalies.
%   - Un emulateur produit un flux de lignes texte "T,H,L" comme un Arduino
%     branche sur le port serie (bruit, quantification, meteo, pannes aleatoires).
%   - Phase 1 : calibration sur des jours normaux (comportement de reference).
%   - Phase 2 : surveillance en ligne, mesure par mesure, sans regarder l'avenir.
%   - La verite (journal des pannes) n'est lue qu'a la fin, comme un
%     etiquetage manuel apres l'experience.
% =====================================================================
clear; clc; close all;
if ~isfolder('figures'), mkdir('figures'); end
rng(7);

%% 1. PARAMETRES DU SYSTEME
Te    = 60;                    % periode d'echantillonnage (s)
spj   = 86400/Te;              % echantillons par jour
J_cal = 2;                     % jours de calibration (comportement normal)
J_mon = 3;                     % jours de surveillance
Ncal  = J_cal*spj;
N     = (J_cal+J_mon)*spj;
nom   = {'Temperature (°C)','Humidite (%)','Lumiere (lux)'};
plage = [5 40; 10 95; 0 1500]; % limites de fonctionnement (fiches techniques)

%% 2. FLUX DE CAPTEURS (a remplacer par readline(s) avec le vrai Arduino)
[flux, vrai, evt] = emuler_capteurs(N, Ncal, Te);   % vrai/evt : verite CACHEE

%% 3. PHASE 1 : CALIBRATION (jours normaux)
W = 15;                        % fenetre de la mediane glissante (causale)
Xcal = nan(Ncal,3);
for k = 1:Ncal
    Xcal(k,:) = lire_ligne(flux{k});
end
Xcal = fillmissing(Xcal,'linear');

mu  = mean(Xcal,1);   sd = std(Xcal,0,1);
Zc  = (Xcal - mu)./sd;
S   = cov(Zc);
dc  = sqrt(sum((Zc/S).*Zc, 2));
tmp = sort(dc);
seuil = tmp(ceil(0.997*Ncal));                  % seuil Mahalanobis (99,7 %)

rc  = Xcal - movmedian(Xcal,[W 0]);             % residus causaux
sig = 1.4826*median(abs(rc - median(rc,1)),1);  % ecart-type robuste
kres  = 7;                                      % seuil residu : 7 sigma (adaptatif)
marge = 1.5;                                    % marge de securite sur le seuil Mahalanobis

%% 4. PHASE 2 : SURVEILLANCE EN LIGNE
Xall    = nan(N,3);   Xall(1:Ncal,:) = Xcal;
d       = nan(N,1);   d(1:Ncal) = dc;
R       = zeros(N,3);  R(1:Ncal,:) = rc;       % historique des residus
depasse = false(N,1);
alarme  = false(N,1);
cause   = zeros(N,4);                           % M1..M4

for i = Ncal+1:N
    v    = lire_ligne(flux{i});                 % [T H L], NaN si ligne invalide
    manq = any(isnan(v));
    if manq, vf = Xall(i-1,:); else, vf = v; end
    Xall(i,:) = vf;

    a1 = manq || any(vf < plage(:,1)') || any(vf > plage(:,2)');      % plage / manquant
    med = median(Xall(i-W:i,:),1);
    sl  = 1.4826*median(abs(R(i-60:i-1,:)),1);                        % bruit local (1 h)
    r_  = vf - med;
    if manq, R(i,:) = 0; else, R(i,:) = r_; end
    a2  = ~manq && any(abs(r_) > kres*max(sl,0.5*sig));               % residu adaptatif
    w  = Xall(i-9:i,:);
    a3 = any(max(w,[],1) - min(w,[],1) == 0);                         % capteur fige
    z  = (vf - mu)./sd;
    d(i) = sqrt(z/S*z');
    depasse(i) = d(i) > marge*seuil;
    a4 = all(depasse(i-2:i));                                         % Mahalanobis (3 de suite)

    cause(i,:) = [a1 a2 a3 a4];
    alarme(i)  = a1 || a2 || a3 || a4;
end

%% 5. BILAN (la verite n'est utilisee qu'ici)
mon  = false(N,1);  mon(Ncal+1:N) = true;
tol  = movmax(double(vrai),[W 0]) > 0;          % tolerance apres la fin d'une panne
fa   = alarme & ~tol & mon;
nnor = sum(~tol & mon);
nepi = sum(diff([0; fa(:)]) == 1);

types = {'pic','coupure','bloque','derive','saut','ligne corrompue'};
caps  = {'-','T','H','L'};
meth  = {'M1','M2','M3','M4'};
if exist('resultats_simulation.txt','file'), delete('resultats_simulation.txt'); end
diary('resultats_simulation.txt');
fprintf('\n=== EVENEMENTS (pannes aleatoires du simulateur) ===\n');
fprintf('%-3s %-16s %-4s %-9s %-10s %-9s %-11s %-s\n', ...
        'N°','Type','Capt','Debut(h)','Duree(min)','Detectee','Delai(min)','Methodes');
nd = 0;
for e = 1:size(evt,1)
    a = evt(e,1); b = evt(e,2);
    idx = find(alarme(a:b),1);
    if isempty(idx), rep = 'non'; dl = NaN; qui = 'aucune';
    else, rep = 'oui'; dl = (idx-1)*Te/60; nd = nd+1;
        qui = strjoin(meth(any(cause(a:b,:),1)),'+');    % quelles methodes ont donne l'alarme
    end
    fprintf('%-3d %-16s %-4s %-9.1f %-10.0f %-9s %-11.1f %-s\n', e, types{evt(e,3)}, ...
        caps{evt(e,4)+1}, (a-1)*Te/3600, (b-a+1)*Te/60, rep, dl, qui);
end
fprintf('\nPannes detectees      : %d / %d\n', nd, size(evt,1));
fprintf('Fausses alarmes       : %d episodes, %.2f %% des mesures normales\n', nepi, 100*sum(fa)/nnor);

TP = sum(alarme & vrai & mon);  FN = sum(~alarme & vrai & mon);
FP = sum(fa);                   TN = nnor - FP;
prec = TP/max(TP+FP,1);  rec = TP/max(TP+FN,1);  f1 = 2*prec*rec/max(prec+rec,eps);
fprintf('Par mesure : TP %d | FP %d | FN %d | TN %d\n', TP, FP, FN, TN);
fprintf('Par mesure : precision %.2f | rappel %.2f | F1 %.2f\n', prec, rec, f1);
diary off;

%% 6. VISUALISATION
t = (0:N-1)'*Te/3600;
figure('Name','Surveillance en ligne','Position',[100 100 1000 700]);
for c = 1:3
    subplot(3,1,c); hold on;
    h1 = plot(t, Xall(:,c), 'Color',[0.2 0.4 0.8]);
    h2 = plot(t(vrai), Xall(vrai,c), '.', 'Color',[1 0.6 0], 'MarkerSize',10);
    h3 = plot(t(alarme), Xall(alarme,c), 'ro', 'MarkerSize',4);
    plot([t(Ncal) t(Ncal)], ylim, 'k--');
    ylabel(nom{c}); grid on;
    if c == 1
        legend([h1 h2 h3], {'Signal','Panne reelle (cachee)','Alarme'}, ...
            'Location','northoutside','Orientation','horizontal');
    end
end
xlabel('Temps (heures)  -  tirets : fin de la calibration');
saveas(gcf, 'figures/s1_surveillance_en_ligne.png');

figure('Name','Distance de Mahalanobis');
plot(t, d); hold on;
plot([t(1) t(end)], marge*[seuil seuil], 'r--');
xlabel('Temps (heures)'); ylabel('Distance de Mahalanobis'); grid on;
saveas(gcf, 'figures/s2_distance_mahalanobis.png');
save('donnees_simulation.mat','t','Xall','vrai','alarme','cause','evt','d','seuil','marge','Ncal','N');

%% ===================== FONCTIONS LOCALES ============================
function v = lire_ligne(s)
    % Analyse une ligne "T,H,L" ; renvoie NaN si la ligne est invalide
    v = sscanf(s, '%f,%f,%f')';
    if numel(v) ~= 3, v = [NaN NaN NaN]; end
end

function x = ar1(N, phi, s)
    % Variation lente aleatoire (AR1) d'ecart-type stationnaire s
    e = randn(N,1)*s*sqrt(1-phi^2);
    x = filter(1, [1 -phi], e);
end

function [flux, vrai, evt] = emuler_capteurs(N, Ncal, Te)
    % Emule un Arduino : lignes texte "T,H,L" avec bruit, quantification,
    % meteo variable et pannes aleatoires (apres la calibration).
    spj = 86400/Te;
    t   = (0:N-1)'*Te/3600;

    % --- Environnement reel (varie d'un jour a l'autre)
    phi   = exp(-Te/(12*3600));
    T_env = 23 + 4*sin(2*pi*(t-9)/24) + ar1(N,phi,1.0);
    H_env = 55 - 1.5*(T_env-23) + ar1(N,phi,3.0);
    nuage = min(1, max(0.2, 1 - abs(ar1(N,exp(-Te/(2*3600)),0.3))));
    L_env = max(0, 800*sin(2*pi*(t-6)/24)) .* nuage;

    % --- Capteurs : bruit + quantification
    T_m = round((T_env + 0.3*randn(N,1))*10)/10;                  % DHT22, pas 0,1 °C
    H_m = round((H_env + 1.0*randn(N,1))*10)/10;                  % pas 0,1 %
    L_m = max(0, round(L_env + 2 + 0.015*L_env.*randn(N,1) + 1.5*randn(N,1)));
    Xm  = [T_m H_m L_m];

    % --- Pannes aleatoires (type, capteur, duree, amplitude tires au sort)
    ech_pic   = [6 20 400];
    ech_der   = [5 15 300];
    ech_saut  = [4 12 250];
    vrai      = false(N,1);
    corrompu  = false(N,1);
    evt       = zeros(0,4);                  % [debut fin type capteur]
    i = Ncal + 1;
    while true
        i = i + max(1, ceil(-log(rand)*spj*5/24));   % ~1 panne toutes les 5 h
        if i > N-10, break; end
        typ = randi(6);  c = randi(3);  sg = 2*(rand>0.5)-1;
        if c == 3 && Xm(i,3) < 600, sg = 1; end      % sinon la lumiere est coupee a 0 : panne invisible
        switch typ
            case 1                                            % pic parasite
                idx = i;
                Xm(i,c) = Xm(i,c) + sg*ech_pic(c)*(0.5+rand);
            case 2                                            % coupure capteur
                idx = i:min(N, i+randi([3 20])-1);
                Xm(idx,c) = NaN;
            case 3                                            % capteur fige
                idx = i:min(N, i+randi([20 120])-1);
                Xm(idx,c) = Xm(i,c);
            case 4                                            % derive progressive
                idx = i:min(N, i+randi([60 300])-1);
                Xm(idx,c) = Xm(idx,c) + linspace(0, sg*ech_der(c)*(0.5+rand), numel(idx))';
            case 5                                            % saut de niveau
                idx = i:min(N, i+randi([30 200])-1);
                Xm(idx,c) = Xm(idx,c) + sg*ech_saut(c)*(0.5+rand);
            case 6                                            % ligne corrompue
                idx = i:min(N, i+randi([1 3])-1);
                corrompu(idx) = true;  c = 0;
        end
        vrai(idx) = true;
        evt(end+1,:) = [idx(1) idx(end) typ c]; %#ok<AGROW>
        i = idx(end);
    end
    Xm(Xm(:,3) < 0, 3) = 0;                  % la lumiere ne peut pas etre negative

    % --- Flux texte, comme sur le port serie
    junk = {'T=2#,5;;x','23.4,5',',,','@@@@','23.4,55.0'};
    flux = cell(N,1);
    for k = 1:N
        if corrompu(k)
            flux{k} = junk{randi(numel(junk))};
        else
            flux{k} = sprintf('%.1f,%.1f,%d', Xm(k,1), Xm(k,2), round(Xm(k,3)));
        end
    end
end
