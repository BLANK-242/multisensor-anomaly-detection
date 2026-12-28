import sys,csv,statistics as st
from collections import defaultdict
from pathlib import Path
r=Path(sys.argv[1])
def q(v,p):
    v=sorted(v); k=(len(v)-1)*p; i=int(k); return v[i]+(v[min(i+1,len(v)-1)]-v[i])*(k-i)
def res(v): return f"moy {st.mean(v):.3f} | med {q(v,.5):.3f} | 5-95% [{q(v,.05):.3f} ; {q(v,.95):.3f}] | min {min(v):.3f} max {max(v):.3f}"
M=defaultdict(lambda:defaultdict(list)); A=defaultdict(list); A0=defaultdict(list); Am=defaultdict(list)
for l in csv.reader(open(r/'hors.csv')):
    if l[1]=='methode':
        x=list(map(float,l[3:])); 
        for n,v in zip(['TP','FP','FN','TN','P','R','F1'],x): M[int(l[2])][n].append(v)
    else:
        A[int(l[2])].append(float(l[3])); A0[int(l[2])].append(float(l[4])); Am[int(l[2])].append(list(map(float,l[5:])))
print('HORS LIGNE',len(M[1]['F1']),'graines')
for i,n in enumerate(['M1','M2','M3','M4','FUSION'],1):
    for k in ['P','R','F1','FP']: print(f'{n:7s}{k:3s}',res(M[i][k]))
print('ANOMALIES : couverture fusion (temoin sans anomalie) ; par methode')
for e in range(1,7): print(e,f'{st.mean(A[e]):6.1f} % [{q(A[e],.05):.1f};{q(A[e],.95):.1f}] temoin {st.mean(A0[e]):.1f} %  M1..M4:',[round(st.mean(c),1) for c in zip(*Am[e])])
G=[];E=[]
for f in sorted(r.glob('en_?.csv')):
    for l in csv.reader(open(f)):
        if l[1]=='global':
            G.append(list(map(int,l[0:1]+l[2:10]))); l=l[10:]        # ancien format : 1er evt colle a la ligne
        if len(l)>2: E.append(list(map(int,l[0:1]+l[2:])))
print('\nEN LIGNE',len(G),'graines',len(E),'pannes')
P=[g[1]/max(1,g[1]+g[2]) for g in G]; R=[g[1]/max(1,g[1]+g[3]) for g in G]; F=[2*a*b/max(1e-9,a+b) for a,b in zip(P,R)]
fa=[100*g[2]/g[4] for g in G]
print('precision',res(P)); print('rappel',res(R)); print('F1',res(F)); print('FA %',res(fa)); print('episodes',res([g[5] for g in G]))
print('temoin sans panne: alarmes %',res([100*g[6]/4320 for g in G]),'| M2',st.mean([g[7] for g in G]),'M4',st.mean([g[8] for g in G]))
T={1:'pic',2:'coupure',3:'bloque',4:'derive',5:'saut',6:'ligne corr.'}
print('type: n, detectees (toute alarme), attribuables a la panne, alarme deja la sans panne ; M1..M4')
def lg(n,L):
    k=len(L); print(f'{n:14s} n={k:3d} det {100*sum(x[4] for x in L)/k:5.1f}%  attrib {100*sum(x[5] for x in L)/k:5.1f}%  temoin {100*sum(x[6] for x in L)/k:5.1f}%  M1..M4', [round(100*sum(x[7+j] for x in L)/k) for j in range(4)])
for t in T:
    lg(T[t],[x for x in E if x[1]==t])
for t in T:
    if t==6: continue
    for c in (1,2,3):
        L=[x for x in E if x[1]==t and x[2]==c]
        if L: lg(T[t]+' '+'?THL'[c],L)
lg('TOTAL',E)
