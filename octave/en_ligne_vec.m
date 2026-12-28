function [al, ca, vrai, evt, mon, tol, al0, ca0] = en_ligne_vec(graine)
  % Version vectorisee de simulation_anomalies.m, pour relancer beaucoup de graines.
  % Meme calcul que la boucle d'origine (verifie mesure par mesure par verifier_vec.m).
  % al0/ca0 : temoin, c'est-a-dire la meme journee avec les memes bruits mais SANS panne.
  rng(graine);
  Te = 60; spj = 86400/Te; Ncal = 2*spj; N = 5*spj; W = 15; kres = 7; marge = 1.5;
  plage = [5 40; 10 95; 0 1500];
  [flux, vrai, evt, flux_sain] = emuler_capteurs(N, Ncal, Te);
  [al, ca] = detecter(flux); [al0, ca0] = detecter(flux_sain);
  mon = false(N,1); mon(Ncal+1:N) = true;
  tol = movmax(double(vrai),[W 0]) > 0;

  function [al, ca] = detecter(fl)
    V = cell2mat(cellfun(@lire_ligne, fl, 'UniformOutput', false));
    V(1:Ncal,:) = fillmissing(V(1:Ncal,:),'linear');
    Xc = V(1:Ncal,:); mu = mean(Xc,1); sd = std(Xc,0,1); Zc = (Xc-mu)./sd; S = cov(Zc);
    tmp = sort(sqrt(sum((Zc/S).*Zc,2))); seuil = tmp(ceil(0.997*Ncal));
    rc = Xc - movmedian(Xc,[W 0]); sig = 1.4826*median(abs(rc - median(rc,1)),1);
    manq = any(isnan(V),2); q = (1:N)'; q(manq) = 0; X = V(cummax(q),:);      % garde la derniere mesure
    r = X - movmedian(X,[W 0]); R = r; R(manq,:) = 0;
    sl = 1.4826*movmedian(abs(R),[59 0]); sl = [zeros(1,3); sl(1:end-1,:)];    % 60 residus precedents
    m1 = manq | any(X < plage(:,1)',2) | any(X > plage(:,2)',2);
    m2 = ~manq & any(abs(r) > kres*max(sl,0.5*sig),2);
    m3 = any(movmax(X,[9 0]) - movmin(X,[9 0]) == 0,2);
    z = (X-mu)./sd; dep = sqrt(sum((z/S).*z,2)) > marge*seuil; dep(1:Ncal) = false;
    m4 = dep & [false;dep(1:end-1)] & [false;false;dep(1:end-2)];
    ca = [m1 m2 m3 m4]; ca(1:Ncal,:) = false; al = any(ca,2);
  end
end
