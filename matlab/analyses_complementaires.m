%% =====================================================================
%  ANALYSES COMPLEMENTAIRES
%  Chiffres qui expliquent les faiblesses observees (voir docs/methods.md)
%  et table de conversion A0 -> lux. A lancer apres lancer_tout.
%  Lit donnees1..4.mat, ecrit resultats_complements.txt
% =====================================================================
clear; clc; close all;
load('donnees1.mat');  load('donnees2.mat');  load('donnees3.mat');  load('donnees4.mat');
if exist('resultats_complements.txt','file'), delete('resultats_complements.txt'); end
diary('resultats_complements.txt');
cap = {'T','H','L'};

%% 1. M2 : quel capteur donne les fausses alarmes ?
fprintf('=== M2 : ECART A LA MEDIANE GLISSANTE ===\n');
fprintf('%-8s %12s %12s %12s %14s %14s\n','Capteur','bruit vrai','bruit estime','seuil 5s','seuil/vrai','fausses al.');
for c = 1:3
    fa = sum(abs(r(:,c)) > 5*sig(c) & ~vrai);
    fprintf('%-8s %12.2f %12.3f %12.2f %14.2f %14d\n', cap{c}, sig_bruit(c), sig(c), 5*sig(c), 5*sig(c)/sig_bruit(c), fa);
end
jour = X0(:,3) > 100;                              % milieu de journee : le bruit n'est pas coupe a 0
fprintf('Fausses alarmes sur L : %d avec L > 100 lux, %d sinon\n', ...
    sum(abs(r(:,3)) > 5*sig(3) & ~vrai & jour), sum(abs(r(:,3)) > 5*sig(3) & ~vrai & ~jour));
for e = 1:6
    ii = E{e,3};
    fprintf('Anomalie %d : M2 signale %d mesure(s) sur %d, dont %d sur le capteur en panne\n', ...
        e, sum(Dm(ii,2)), numel(ii), sum(abs(r(ii,E{e,2})) > 5*sig(E{e,2})));
end

%% 2. Anomalie 6 : pourquoi personne ne la voit
ii = E{6,3};
z  = (X(ii,3) - mu_ref(3))/sd_ref(3);
fprintf('\n=== ANOMALIE 6 : LUMIERE LA NUIT ===\n');
fprintf('Heure : %.1f h a %.1f h\n', mod(t(ii(1)),24), mod(t(ii(end)),24));
fprintf('Lumiere : %.0f a %.0f lux (plage normale %d a %d)\n', min(X(ii,3)), max(X(ii,3)), plage(3,1), plage(3,2));
fprintf('z-score de la lumiere : %.2f a %.2f\n', min(z), max(z));
fprintf('Distance de Mahalanobis : %.2f a %.2f (seuil %.2f)\n', min(d(ii)), max(d(ii)), seuil);
fprintf('Residu M2 maximal : %.1f lux (seuil %.1f)\n', max(abs(r(ii,3))), 5*sig(3));
fprintf('Ecart-type M3 minimal : %.1f lux (seuil %.1f)\n', min(ecart(ii,3)), 0.1*sig_bruit(3));

%% 3. Derive et capteur bloque : quand arrive l'alarme ?
ii = E{4,3};  k = find(d(ii) > seuil);
fprintf('\n=== ANOMALIE 4 : DERIVE DE L''HUMIDITE ===\n');
fprintf('M4 : premiere alarme apres %d min, alarme continue apres %d min (derive de %.1f %%)\n', ...
    k(1)-1, find(d(ii) <= seuil, 1, 'last'), 25*find(d(ii) <= seuil, 1, 'last')/300);
ii = E{3,3};  k = find(Dm(ii,3));
fprintf('=== ANOMALIE 3 : LUMIERE BLOQUEE ===\nM3 : premiere alarme apres %d min, derniere %d min avant la fin\n', k(1)-1, numel(ii)-k(end));

%% 4. Conversion A0 -> lux (schema Proteus : LDR vers 5 V, R2 = 10 kohm vers la masse)
E_lux = [1 2 10 20 50 100 200 500 800 1000];
Rldr  = 127410*E_lux.^(-0.8582);
N0    = 1023*10000./(10000 + Rldr);
lux   = @(N) ((10000*(1023-N)./N)/127410).^(-1/0.8582);
fprintf('\n=== A0 -> LUX ===\n');
fprintf('%8s %12s %8s %22s\n','E (lux)','R_LDR (ohm)','N','1 pas de N vaut (lux)');
for k = 1:numel(E_lux)
    n = round(N0(k));
    fprintf('%8d %12.0f %8d %22.2f\n', E_lux(k), Rldr(k), n, (lux(n+1)-lux(n-1))/2);
end
fprintf('Pas de tension du CAN 10 bits : 5 V / 1023 = %.2f mV\n', 5000/1023);
fprintf('N = 901 donne %.0f lux, N = 972 donne %.0f lux\n', lux(901), lux(972));

%% 5. Fusion : le OU du projet, compare a un vote "au moins 2 methodes sur 4"
%  Simple comparaison pour expliquer le choix du OU : le projet garde le OU.
regle = {'au moins 1 (OU, projet)','au moins 2 sur 4'};
fprintf('\n=== REGLE DE FUSION ===\n');
fprintf('%-24s %6s %6s %6s %6s %9s %7s %6s\n','Regle','TP','FP','FN','TN','Precision','Rappel','F1');
for m = 1:2
    a  = sum(Dm,2) >= m;                           % alarme si au moins m methodes detectent
    TP = sum(vrai & a);  FP = sum(~vrai & a);  FN = sum(vrai & ~a);  TN = sum(~vrai & ~a);
    P  = TP/max(TP+FP,1);  Ra = TP/max(TP+FN,1);
    fprintf('%-24s %6d %6d %6d %6d %9.2f %7.2f %6.2f\n', regle{m}, TP, FP, FN, TN, P, Ra, 2*P*Ra/max(P+Ra,eps));
end
for e = 1:6
    fprintf('Anomalie %d : %3.0f %% avec le OU, %3.0f %% avec 2 sur 4\n', ...
        e, 100*mean(sum(Dm(E{e,3},:),2) >= 1), 100*mean(sum(Dm(E{e,3},:),2) >= 2));
end
diary off;
