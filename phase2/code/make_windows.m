function D=make_windows(root)
% Generate disjoint fresh parent parameters for train, validation, and exam.
% Save true log pressures, actual training inputs, positions, labels and seeds.
D.seeds=[2312031 2312032 2312033]; counts=[1200 160 200]; edges=log10([.001 .01 .1 1 10 100 500]);
N=sum(counts)*6*5; D.y=zeros(N,50);D.obs=D.y;
for fld={'lo','hi','parent','g','band','part','logF','partner','theta','sigma','uid'}
    D.(fld{1})=nan(N,1);
end
k=0;
for part=1:3
    rng(D.seeds(part),'twister'); n=counts(part);
    for g=1:5
        for band=1:6
            ii=k+(1:n); k=k+n; f=edges(band)+rand(n,1)*diff(edges(band:band+1));
            par=nan(n,1); th=f;
            if g==2,par=max(realmin,500*rand(n,1));th=.5*log10(par)-f;end
            if g==3,par=max(realmin,10000*rand(n,1));th=2*log10(par)-f;end
            if g==5,th=zeros(n,1);f(:)=NaN;end
            % Six-decade charts move across a common support for every class.
            % Some keep their original chart; FL always uses a continuously shifted
            % parent because all FL curves have the same dimensionless response.
            parent=-6+5*rand(n,1); keep=rand(n,1)<.20 & g~=5;
            orig=-1;if g==4,orig=-3;end;parent(keep)=orig;
            z=rand(n,1);span=.25+5.75*rand(n,1);short=z<.35;
            span(short)=.25+.75*rand(sum(short),1);span(z>.90)=6;
            offset=(6-span).*rand(n,1);late=z>=.35 & z<.55;offset(late)=6-span(late);
            lo=parent+offset;hi=lo+span;
            x=bsxfun(@plus,lo,span*linspace(0,1,50)); y=response(g,x,th);
            sigma=zeros(n,1);
            if part<3, use=rand(n,1)<.55;sigma(use)=.02*rand(sum(use),1);end
            D.y(ii,:)=y;D.obs(ii,:)=y+bsxfun(@times,sigma,randn(n,50));
            D.lo(ii)=lo;D.hi(ii)=hi;D.parent(ii)=parent;D.g(ii)=g;D.band(ii)=band;
            D.part(ii)=part;D.logF(ii)=f;D.partner(ii)=par;D.theta(ii)=th;
            D.sigma(ii)=sigma;D.uid(ii)=ii;
        end
    end
end
assert(k==N && numel(unique(D.logF(isfinite(D.logF))))==sum(isfinite(D.logF)));
% A control curve has no latent FCD. Its actual window nevertheless stays distinct.
keys=[D.lo D.hi D.y];[~,~,u]=unique(keys,'rows');
assert(all(accumarray(u,D.part,[],@min)==accumarray(u,D.part,[],@max)));
save(fullfile(root,'data','windows.mat'),'D','-v7');
fprintf('Fresh parent rows train %d, validation %d, exam %d. Zero exact cross-split windows.\n',sum(D.part==1),sum(D.part==2),sum(D.part==3));
end