%% =====================================================================
%  PARTIE 5 - EVALUATION
%  On compare ce que le programme a detecte (det) avec la verite (vrai).
%   TP : anomalie detectee      FN : anomalie ratee
%   FP : fausse alarme          TN : normal bien classe normal
%  Lit donnees1..4.mat
% =====================================================================
clear; clc; close all;
if ~isfolder('figures'), mkdir('figures'); end
load('donnees1.mat');  load('donnees2.mat');  load('donnees4.mat');
if exist('resultats_evaluation.txt','file'), delete('resultats_evaluation.txt'); end
diary('resultats_evaluation.txt');         % (diary ajoute a la suite : on repart d'un fichier vide)

%% 5.1 Resultats par anomalie
meth = {'M1 plage','M2 residu','M3 bloque','M4 Mahalanobis'};
fprintf('=== PARTIE 5 : EVALUATION ===\n\n');
fprintf('%-34s %-10s %-s\n','Anomalie','Couverture','Methodes qui detectent');
cou = zeros(6,1);
for e = 1:6
    ii = E{e,3};
    cou(e) = 100*mean(det(ii));
    qui = meth(any(Dm(ii,:),1));
    if isempty(qui), qui = {'aucune'}; end
    fprintf('%-34s %7.0f %%   %s\n', E{e,1}, cou(e), strjoin(qui,', '));
end

%% 5.2 Resultats par methode et pour la fusion
D   = [Dm det];
nomD = [meth {'FUSION'}];
res = zeros(5,7);
for i = 1:5
    res(i,:) = metriques(vrai, D(:,i));
end
fprintf('\n%-16s %6s %6s %6s %6s %9s %7s %6s\n','Methode','TP','FP','FN','TN','Precision','Rappel','F1');
for i = 1:5
    fprintf('%-16s %6d %6d %6d %6d %9.2f %7.2f %6.2f\n', nomD{i}, res(i,1:4), res(i,5:7));
end

%% 5.3 Matrice de confusion (fusion)
fprintf('\nMatrice de confusion (FUSION) :\n');
fprintf('                 Detecte non   Detecte oui\n');
fprintf('Reel normal      %10d    %10d\n', res(5,4), res(5,2));
fprintf('Reel anomalie    %10d    %10d\n', res(5,3), res(5,1));
diary off;

%% 5.4 Figures
figure('Name','Partie 5 - Evaluation','Position',[50 50 1100 450]);
subplot(1,2,1);
bar(cou); ylim([0 105]); grid on;
set(gca,'XTick',1:6,'XTickLabel',{'Pics','Manq.','Bloque','Derive','Saut','Nuit'});
ylabel('% de l''anomalie detectee'); title('Detection par type d''anomalie');
subplot(1,2,2);
bar(res(:,7)); ylim([0 1]); grid on;
set(gca,'XTick',1:5,'XTickLabel',{'M1','M2','M3','M4','Fusion'});
ylabel('F1-score'); title('Comparaison des methodes');
saveas(gcf, 'figures/p5_evaluation.png');

%% ===================== FONCTION LOCALE ==============================
function m = metriques(vrai, det)
    TP = sum(vrai & det);   FP = sum(~vrai & det);
    FN = sum(vrai & ~det);  TN = sum(~vrai & ~det);
    prec = TP/max(TP+FP,1);
    rec  = TP/max(TP+FN,1);
    f1   = 2*prec*rec/max(prec+rec, eps);
    m = [TP FP FN TN prec rec f1];
end
