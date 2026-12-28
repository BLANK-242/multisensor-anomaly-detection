%% =====================================================================
%  FLUX DE DEMONSTRATION pour surveillance_directe.m (mode 'rejeu')
%  Fabrique 2 fichiers texte au format de l'Arduino : "T,H,N", 1 ligne / 2 s
%   - flux_demo.txt       : valeurs constantes comme dans Proteus, plus 5 anomalies
%   - flux_demo_bruit.txt : valeurs bruitees comme une vraie carte, plus un capteur bloque
%  Ce sont des flux EMULES : ils ne viennent ni de Proteus ni d'une vraie carte.
% =====================================================================
clear; clc;

%% 1. Flux de type Proteus (aucun hasard : memes lignes a chaque fois)
n = 300;                                   % 300 lignes = 10 min
T = 27.0*ones(n,1);  H = 60.0*ones(n,1);  E = 200*ones(n,1);     % E en lux
E(61:90)   = 600;                          % 1. saut de lumiere (120 a 180 s)
T(121:130) = 45;                           % 2. temperature hors plage (240 a 260 s)
T(151:155) = NaN;  H(151:155) = NaN;       % 3. DHT22 muet : l'Arduino envoie "nan"
H(211:250) = 60 + 0.5*(1:40)';             % 5. derive lente de l'humidite (+0,5 % par mesure)
ecrire_flux('flux_demo.txt', T, H, E, 181); % 4. ligne 181 coupee en route

%% 2. Flux bruite de type "vraie carte"
rng(3);
n = 300;
T = 24 + 0.3*randn(n,1);   H = 50 + 1.0*randn(n,1);   E = 200 + 4*randn(n,1);
T(121) = T(121) + 8;                       % 1. pic de temperature
H(171:230) = H(171);                       % 2. humidite bloquee pendant 2 min
ecrire_flux('flux_demo_bruit.txt', T, H, E, 0);
fprintf('Fichiers crees : flux_demo.txt et flux_demo_bruit.txt\n');

%% ===================== FONCTION LOCALE ==============================
function ecrire_flux(fichier, T, H, E, coupee)
    % Ecrit le texte exactement comme l'Arduino : 1 decimale, N entier, "nan" si le DHT22 est muet
    R = 127410*E.^(-0.8582);               % LDR du schema Proteus (ohm)
    N = round(1023*10000./(R + 10000));    % pont diviseur avec R2 = 10 kohm a la masse
    f = fopen(fichier, 'w');
    for k = 1:numel(T)
        s = sprintf('%.1f,%.1f,%d', T(k), H(k), N(k));
        s = strrep(s, 'NaN', 'nan');
        if k == coupee, s = s(1:6); end
        fprintf(f, '%s\n', s);
    end
    fclose(f);
end
