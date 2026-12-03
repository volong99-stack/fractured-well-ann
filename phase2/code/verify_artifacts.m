function verify_artifacts(root)
% Independently reconstruct results from saved models, raw measurements and
% prediction rows. Does not call generation, training, routing, fitting or scoring code.
p=fullfile(root,'results');load(fullfile(root,'weights','models.mat'),'M');load(fullfile(root,'data','windows.mat'),'D');load(fullfile(root,'data','reference.mat'),'R');
assert(isequal([sum(D.part==1),sum(D.part==2),sum(D.part==3)],[36000 4800 6000]));
for j=1:5
 for b=1:6,for k=1:3,c=[1200 160 200];assert(sum(D.g==j & D.band==b & D.part==k)==c(k));end;end
end
gap=0;ns=0;
for pv={fullfile(p,'initial_exam'),p}
    q=pv{1};a=dlmread(fullfile(q,'synthetic_predictions.csv'),',',1,0);
    t=readtable(fullfile(q,'synthetic_metrics.csv'));assert(size(a,1)==30000);
    for i=1:height(t)
        b=t.bench(i);w=a(a(:,1)==b,:);sub=t.subset{i};g=w(:,3);
        if strcmp(sub,'bearing'),w=w(g<5,:);
        elseif strcmp(sub,'short'),w=w(w(:,8)-w(:,7)<=1+1e-10,:);
        elseif strcmp(sub,'late'),w=w(w(:,9)==1,:);
        elseif strncmp(sub,'regime',6),w=w(g==str2double(sub(7:end)),:);
        elseif strncmp(sub,'band',4),w=w(g<=4 & w(:,4)==str2double(sub(5:end)),:);end
        tr=isfinite(w(:,5));iss=tr & isfinite(w(:,17));dec=w(:,14)>0;cor=w(:,14)==w(:,3);
        cb=(w(:,3)==2 | w(:,3)==3) & cor & isfinite(w(:,18));
        cc=stats(w(cb,18)-w(cb,6));
        values=[size(w,1) sum(tr) 100*mean(w(:,10)==w(:,3)) 100*mean(cor) 100*mean(dec) 100*sum(cor)/sum(dec) stats(w(tr,11)-w(tr,5)) stats(w(tr,16)-w(tr,5)) sum(iss) 100*sum(iss)/sum(tr) stats(w(iss,17)-w(iss,5)) 100*sum(abs(w(iss,17)-w(iss,5))<=log10(2))/sum(tr) sum(cb) cc(3) sum(w(:,3)==5 & isfinite(w(:,17)))];
        expected=table2array(t(i,3:end));assert(isequal(isnan(values),isnan(expected)));
        ad=abs(values(isfinite(values))-expected(isfinite(values)));gap=max([gap ad]);ns=ns+numel(values);
    end
    assert(all(~isfinite(a(a(:,14)==0 | a(:,14)==5 | a(:,14)==2 | a(:,14)==3,17))));
end
assert(gap<1e-8);netgap=0;checked=0;test=find(D.part==3);
for b=1:5
    v=a(a(:,1)==b,:);
    if b==1,Y=R.full.y;else,Y=D.y(test,:);end
    % Recreate the archived MT19937 draws directly from the public seed rule.
    if b>2,sig=[.005 .01 .02];rng(2312048+b,'twister');Y=Y+sig(b-2)*randn(size(Y));end
    for i=1:233:size(v,1)
        [r,c,f,~]=indnet(M,Y(i,:),linspace(v(i,7),v(i,8),50));
        assert(r==v(i,12) && c==v(i,13));netgap=max(netgap,abs(f-v(i,16)));checked=checked+1;
    end
end
assert(netgap<1e-7);
F=readtable(fullfile(p,'field_predictions.csv'));fitgap=0;why=zeros(1,height(F));
for i=1:height(F)
    u=R.field(i);grid=linspace(u.x(1),u.x(end),50);y=interp1(u.x,u.y,grid);
    [r,c,~,d]=indnet(M,y,grid);assert(r==F.newRoot(i) && c==F.candidate(i));
    if grid(end)-grid(1)<.25,reason=3;
    elseif c==0,reason=1;
    else
        assert(c==1 || c==4);fun=@(v)mean(abs(physical(c,u.x,v)-u.y));
        [par,loss]=fminbnd(fun,-3,log10(500),optimset('TolX',1e-8));fitgap=max(fitgap,abs(loss-F.LAV(i)));
        yp=physical(c,grid,par);[edf,half]=diagnostics(yp,grid);[~,ho]=diagnostics(y,grid);
        fail=loss>max(.025,2.5*u.sigma) || abs(median(edf(6:45))-median(d(6:45)))>max(.10,4*u.sigma/range2(grid)) || any(abs(half-ho)>max(.13,6*u.sigma/range2(grid)));
        assert(fail);reason=5;
    end
    why(i)=reason;assert(reason==F.reason(i) && F.newClass(i)==0 && isnan(F.newF(i)));
end
assert(fitgap<1e-4 && R.excludedStorageSigma>.02);
testR=readtable(fullfile(p,'control_challenge.csv'));assert(all(testR.n==1200));
f=fopen(fullfile(p,'verification.md'),'w');
fprintf(f,'# Independent verification\n\nPASS. MATLAB %s. Checked all 90 split-by-class-by-band counts. The saved dataset has 36,000 training, 4,800 validation and 6,000 exam parents.\n\n',version);
fprintf(f,'Reaggregated every displayed synthetic metric for both gate versions from 60,000 prediction rows (%d metric cells, including missing cells). Largest finite difference %.5g. Percent units are percentage points. Missing-value patterns matched exactly.\n\n',ns,gap);
fprintf(f,'Reconstructed both network passes, raw Bourdet features and threshold routing independently on %d saved cases spanning all five synthetic conditions. Maximum seed difference %.5g log10 FCD. Root and routed labels matched on every sampled case.\n\n',checked,netgap);
fprintf(f,'Reconstructed all five field routing decisions and vetoes from native observations. Independent scalar Stehfest/closed-form fitting (fminbnd, no GA or lookup table) agreed in minimum mean absolute residual to %.5g dex. Field reason codes: %s. The C last-six span failed the 0.25-decade support rule. No field FCD was issued. Storage remained above the 0.02 noise ceiling.\n\n',fitgap,mat2str(why));
fprintf(f,'Confirmed output suppression for every predicted FL, EL, storage or unresolved synthetic row. Ground-truth FL misclassification is separately counted in both metric tables. The additional noise challenge has %d fixed parents per realization. Independent verification concerns replay, not external predictive validity.\n',testR.n(1));fclose(f);
end
function z=stats(x)
% Recompute inclusive factor metrics and the empirical nearest-rank quantile.
if isempty(x),z=nan(1,4);return;end
x=sort(abs(x));n=numel(x);z=[median(x) x(ceil(.9*n)) 100*sum(x<=log10(2))/n 100*sum(x<=1)/n];
end
function [r,c,f,d]=indnet(M,y,x)
% Reconstruct scalar curve features and both model forwards without project inference.
[d,h]=diagnostics(y,x);co=polyfit(x,y,1);v=[y asinh(d) x(1) x(end) co(1) h median(d(6:45)) mean(y)];
v=[(v-M.mean)./M.sd 1]';h=tanh(M.classifier.A*v);z=M.classifier.B*[h;1];
p=exp(z(1:5)-max(z(1:5)));p=p/sum(p);[m,r]=max(p);c=0;
if m>.8 && sum(p>=.2)==1,c=r;
elseif sum(p>=.2)==2
    a=find(p>.2)';if numel(a)==2,j=find(M.pairs(:,1)==a(1)&M.pairs(:,2)==a(2));q=1/(1+exp(-z(5+j)));if q>.8,c=a(1);elseif q<.2,c=a(2);end;end
end
h=tanh(M.regressor.A*v);f=M.regressor.B(1,:)*[h;1]*M.ysd(1)+M.ymean(1);
end
function [d,s]=diagnostics(y,x)
% Evaluate Bourdet's weighted divided differences directly at each grid node.
p=10.^y;t=x*log(10);d=zeros(1,50);
for k=1:50
    a=max(1,k-5);b=min(50,k+5);
    if k==a || k==b,w=(p(b)-p(a))/(t(b)-t(a));
    else
        l=t(k)-t(a);r=t(b)-t(k);w=((p(k)-p(a))*r/l+(p(b)-p(k))*l/r)/(l+r);
    end
    d(k)=w/p(k);
end
a=polyfit(x(1:25),y(1:25),1);b=polyfit(x(26:50),y(26:50),1);s=[a(1) b(1)];
end
function y=physical(g,x,v)
% Independent physical field-fit evaluator for the two routed field families.
f=10^v;t=10.^x;if g==1,y=log10(pi*t.^.25/(sqrt(2*f)*gamma(1.25)));return;end
s=zeros(size(t));for i=1:18
    w=0;for j=ceil(i/2):min(i,9),w=w+j^9*factorial(2*j)/(factorial(9-j)*factorial(j)*factorial(j-1)*factorial(i-j)*factorial(2*j-i));end
    z=i*log(2)./t;a=2*sqrt(2)*(z/f^2).^.25;geom=expm1(-1001*a)./expm1(-a);
    s=s+(-1)^(9+i)*w*pi*(2*geom-1)./(2*z*f.*(z/f^2).^.25);
end;y=log10(s.*log(2)./t);
end
function h=range2(x)
% Return the physical width in decades.
h=x(end)-x(1);
end