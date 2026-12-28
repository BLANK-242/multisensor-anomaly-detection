%% =====================================================================
%  SURVEILLANCE EN DIRECT : Arduino (Proteus) -> port serie -> MATLAB
%  Memes 4 methodes que simulation_anomalies.m, adaptees a 1 mesure / 2 s.
%  Ligne recue : "T,H,N"   T en deg C, H en %, N = valeur brute de A0 (0-1023)
%  N est converti en lux ici, pour garder la meme unite dans tout le projet.
%
%   source = 'serie' : lit le port COM (Proteus + com0com)
%   source = 'rejeu' : relit un fichier texte (tests, ou demo sans Proteus)
%  Fermer la figure arrete la surveillance.
% =====================================================================
clear; clc; close all;
if ~isfolder('figures'), mkdir('figures'); end

%% 1. REGLAGES
source  = 'rejeu';             % 'serie' ou 'rejeu'
port    = 'COM11';             % l'AUTRE port de la paire com0com (Proteus utilise COM10)
fichier = 'flux_demo.txt';     % fichier relu en mode 'rejeu'
attente = 0;                   % pause entre 2 lignes en mode 'rejeu' (0.05 pour voir defiler)

Te    = 2;                     % une ligne toutes les 2 s : delay(2000) dans l'Arduino
Ncal  = 30;                    % calibration : 30 mesures = 1 min
Nmax  = 450;                   % duree maximale : 450 mesures = 15 min
W     = 15;                    % mediane glissante : 15 mesures = 30 s
Wb    = 60;                    % bruit local : 60 mesures = 2 min
kres  = 7;    marge = 1.5;     % memes reglages que simulation_anomalies.m
nom   = {'Temperature (deg C)','Humidite (%)','Lumiere (lux)'};
cap   = {'temperature','humidite','lumiere'};
plage     = [5 40; 10 95; 0 1500];   % memes limites que simulation_anomalies.m
sig_bruit = [0.3 1.0 15];            % bruit normal des capteurs (partie 1)

%% 2. OUVERTURE DU FLUX
if strcmp(source,'serie')
    disp('Ports disponibles :');  disp(serialportlist("available"));
    flux = serialport(port, 9600, 'Timeout', 10);
    configureTerminator(flux, "CR/LF");        % println() termine chaque ligne par CR LF
    flush(flux);  readline(flux);              % la 1re ligne est souvent coupee : on la jette
    journal = fopen(['flux_' datestr(now,'yyyymmdd_HHMMSS') '.txt'], 'w');   % copie pour le rejeu
else
    flux = fopen(fichier, 'r');
    if flux < 0, error('Fichier %s introuvable : lancer creer_flux_demo.m', fichier); end
    journal = -1;
end
if exist('resultats_direct.txt','file'), delete('resultats_direct.txt'); end
diary('resultats_direct.txt');
fprintf('=== SURVEILLANCE EN DIRECT (source : %s) ===\n', source);

%% 3. PHASE 1 : CALIBRATION (ne pas toucher aux capteurs pendant 1 min)
fprintf('Calibration : %d mesures (%d s)\n', Ncal, Ncal*Te);
Xcal = zeros(0,3);  Ncalb = [];  vides = 0;  essais = 0;
while size(Xcal,1) < Ncal && vides < 3 && essais < 3*Ncal
    ligne  = ligne_suivante(flux, source, journal);
    essais = essais + 1;
    if isempty(ligne), vides = vides + 1; else, vides = 0; end
    v = lire_ligne(ligne);
    if any(isnan(v)), continue; end            % ligne invalide : on ne l'apprend pas
    Xcal(end+1,:) = [v(1) v(2) adc_vers_lux(v(3))];   Ncalb(end+1) = v(3); %#ok<SAGROW>
end
if size(Xcal,1) < Ncal
    diary off;
    error(['Calibration impossible : %d lignes valides sur %d.\n' ...
           'Verifier : simulation Proteus en marche, bon port, 9600 bauds des 2 cotes\n' ...
           'du COMPIM, TXD relie a TXD, DHT22 branche sur la broche 2.'], size(Xcal,1), Ncal);
end
if all(Ncalb >= 1022) || all(Ncalb <= 1)
    fprintf('ATTENTION : A0 reste a %d. Verifier le pont diviseur (R2 doit aller a la MASSE).\n', Ncalb(end));
end

mu = mean(Xcal,1);
sd = max(std(Xcal,0,1), sig_bruit);            % Proteus : signal constant, donc ecart-type nul
Zc = (Xcal - mu)./sd;
S  = cov(Zc);   S = S + diag(1 - diag(S));     % diagonale a 1 : S reste inversible
dc = sqrt(sum((Zc/S).*Zc, 2));
tmp = sort(dc);
seuil = max(tmp(ceil(0.997*Ncal)), 3.73);      % 3.73 = seuil theorique a 99,7 % (khi2, 3 capteurs)

rc  = Xcal - movmedian(Xcal,[W 0]);
sig = max(1.4826*median(abs(rc - median(rc,1)),1), sig_bruit);

% M3 : "bloque" = constant beaucoup plus longtemps que pendant la calibration.
% Un capteur qui n'a pas bouge du tout (cas de Proteus) ne peut pas etre juge.
serie  = plus_longue_serie(Xcal);
n_fige = max(10, 3*serie);
n_fige(serie >= Ncal) = Inf;

fprintf('Reference : T = %.1f deg C | H = %.1f %% | L = %.0f lux\n', mu);
fprintf('Seuils M2 (minimum) : %.2f deg C | %.1f %% | %.0f lux\n', kres*0.5*sig);
fprintf('Seuil M4 : %.2f\n', marge*seuil);
for c = 1:3
    if isinf(n_fige(c)), fprintf('M3 desactivee pour %s : valeur constante pendant la calibration\n', cap{c});
    else, fprintf('M3 active pour %s : bloque apres %d valeurs identiques\n', cap{c}, n_fige(c)); end
end

%% 4. PHASE 2 : SURVEILLANCE
X = nan(Nmax,3);   X(1:Ncal,:) = Xcal;
R = zeros(Nmax,3); R(1:Ncal,:) = rc;
depasse = false(Nmax,1);   alarme = false(Nmax,1);   cause = false(Nmax,4);
egal = ones(1,3);          % nombre de valeurs identiques de suite, par capteur
t = (1:Nmax)'*Te;          % temps (s)
fig = figure('Name','Surveillance en direct','Position',[80 80 1000 700]);
if isprop(fig,'Theme'), fig.Theme = 'light'; end     % MATLAB recent en mode sombre : figure claire quand meme
for c = 1:3
    subplot(3,1,c); hold on; grid on; ylabel(nom{c});
    h(c) = plot(t(1:Ncal), X(1:Ncal,c), 'Color',[0.2 0.4 0.8], 'LineWidth',1.2); %#ok<SAGROW>
    a(c) = plot(NaN, NaN, 'ro', 'MarkerSize',4);                                 %#ok<SAGROW>
    if c == 1, title('Surveillance en direct (cercles rouges = alarmes)'); end
end
xlabel('Temps (s)');

vides = 0;  n = Ncal;
for i = Ncal+1:Nmax
    if ~ishandle(fig), fprintf('Figure fermee : arret.\n'); break; end
    [ligne, fini] = ligne_suivante(flux, source, journal);
    if fini, break; end
    if isempty(ligne), vides = vides + 1; else, vides = 0; end
    if vides == 3, fprintf('Plus rien sur le port serie : arret.\n'); break; end
    n = i;

    v = lire_ligne(ligne);   v(3) = adc_vers_lux(v(3));
    manq = isnan(v);
    vf = v;   vf(manq) = X(i-1,manq);                            % capteur muet : derniere valeur
    X(i,:) = vf;

    m1 = manq | vf < plage(:,1)' | vf > plage(:,2)';             % M1 : plage / manquant
    r_ = vf - median(X(i-W:i,:),1);
    sl = 1.4826*median(abs(R(max(1,i-Wb):i-1,:)),1);
    r_(manq) = 0;   R(i,:) = r_;
    m2 = abs(r_) > kres*max(sl, 0.5*sig);                        % M2 : pic ou saut
    egal = (egal + 1).*(vf == X(i-1,:) & ~manq) + ~(vf == X(i-1,:) & ~manq);
    m3 = egal >= n_fige;                                         % M3 : capteur bloque
    z  = (vf - mu)./sd;
    depasse(i) = sqrt(z/S*z') > marge*seuil;
    m4 = all(depasse(i-2:i));                                    % M4 : Mahalanobis (3 de suite)

    cause(i,:) = [any(m1) any(m2) any(m3) m4];
    alarme(i)  = any(cause(i,:));
    if any(cause(i,:) ~= cause(i-1,:))                           % on affiche les changements
        if alarme(i)
            M = {'M1','M2','M3','M4'};   qui = cap(m1 | m2 | m3);
            if isempty(qui), qui = {'ensemble des capteurs'}; end
            fprintf('[%4d s] ALARME %-11s T=%5.1f  H=%5.1f  L=%5.0f lux  (%s)\n', ...
                t(i), strjoin(M(cause(i,:)),'+'), vf, strjoin(qui,', '));
        else
            fprintf('[%4d s] retour a la normale\n', t(i));
        end
    end

    if strcmp(source,'serie') || attente > 0 || mod(i,50) == 0   % mise a jour de la figure
        k = find(alarme(1:i));
        for c = 1:3
            set(h(c), 'XData',t(1:i), 'YData',X(1:i,c));
            if ~isempty(k), set(a(c), 'XData',t(k), 'YData',X(k,c)); end
        end
        drawnow;
    end
    if strcmp(source,'rejeu') && attente > 0, pause(attente); end
end

%% 5. BILAN
fprintf('\nMesures surveillees : %d (%d s)\n', n-Ncal, (n-Ncal)*Te);
fprintf('Mesures en alarme   : M1 %d | M2 %d | M3 %d | M4 %d | total %d\n', sum(cause,1), sum(alarme));
if ishandle(fig)
    k = find(alarme(1:n));
    for c = 1:3
        set(h(c), 'XData',t(1:n), 'YData',X(1:n,c));
        if ~isempty(k), set(a(c), 'XData',t(k), 'YData',X(k,c)); end
        subplot(3,1,c); plot([Ncal Ncal]*Te, ylim, 'k--');
    end
    xlabel('Temps (s)  -  tirets : fin de la calibration');
    saveas(fig, 'figures/d1_surveillance_directe.png');
end
diary off;
save('donnees_direct.mat','t','X','cause','alarme','n','Ncal','plage');
if strcmp(source,'serie'), fclose(journal); clear flux; else, fclose(flux); end   % libere le port

%% ===================== FONCTIONS LOCALES ============================
function [ligne, fini] = ligne_suivante(flux, source, journal)
    % Renvoie la ligne suivante ; '' si rien n'est arrive avant la fin du delai
    fini = false;
    if strcmp(source,'serie')
        ligne = char(readline(flux));
        if ~isempty(ligne), fprintf(journal, '%s\n', ligne); end
    else
        ligne = fgetl(flux);
        if ~ischar(ligne), ligne = ''; fini = true; end
    end
end

function v = lire_ligne(s)
    % Analyse une ligne "T,H,L" ; renvoie NaN si la ligne est invalide
    v = sscanf(s, '%f,%f,%f')';
    if numel(v) ~= 3, v = [NaN NaN NaN]; end
end

function E = adc_vers_lux(N)
    % Pont diviseur : 5 V - LDR - A0 - R2 (10 kohm) - masse
    % LDR du schema Proteus : R = 127410 * E^(-0.8582)   (R en ohm, E en lux)
    absent = isnan(N);
    N = min(max(N,1), 1022);                 % evite R nulle ou infinie
    R = 10000*(1023 - N)./N;                 % resistance de la LDR
    E = (R/127410).^(-1/0.8582);             % eclairement
    E(absent) = NaN;                         % max(NaN,1) vaut 1 : on remet le trou
end

function s = plus_longue_serie(X)
    % Plus longue suite de valeurs identiques, pour chaque colonne
    s = ones(1, size(X,2));   n = s;
    for k = 2:size(X,1)
        n = (n + 1).*(X(k,:) == X(k-1,:)) + (X(k,:) ~= X(k-1,:));
        s = max(s, n);
    end
end
