function exam(root,D,M,R,flVeto)
% Evaluate four benches without fitting weights or consulting target values.
% Row-level CSVs preserve both ungated diagnostic seeds and operational releases.
assert(sum(D.part==1)==36000 && sum(D.part==2)==4800 && sum(D.part==3)==6000);
assert(strcmp(R.binding,bench_binding(D)) && isequal(R.ids,D.uid(D.part==3)) && size(R.full.y,1)==6000);
if nargin<5,flVeto=true;end
path=fullfile(root,'results');if ~flVeto,path=fullfile(path,'initial_exam');if ~exist(path,'dir'),mkdir(path);end;end
out=fopen(fullfile(path,'synthetic_predictions.csv'),'w');
fprintf(out,'bench,id,group,band,logF,trueTheta,start,stop,late,oldClass,oldLogF,newRoot,newCandidate,newClass,reason,seedLogF,issuedLogF,issuedTheta,LAV,sensitivity,slope,derivRatio,rootScore\n');
C=onCleanup(@() fclose(out));test=D.part==3;levels=[0 .005 .01 .02];groups={};
for bench=1:5
    if bench==1
        u=R.full; y=u.y;id=u.id;g=u.g;band=u.band;f=u.logF;lo=u.lo;hi=u.hi;
        old=u.oldF;oc=u.oldClass; late=false(size(g));theta=f;
        el=g==2;ws=g==3;theta(el)=.5*log10(u.partner(el))-f(el);theta(ws)=2*log10(u.partner(ws))-f(ws);
        sig=zeros(size(g));delta=zeros(4,1);
        for j=1:4
            m=g==j;x=bsxfun(@plus,lo(m),(hi(m)-lo(m))*linspace(0,1,50));
            d=abs(response(j,x,theta(m))-y(m,:));delta(j)=max(d(:));
        end
        fid=fopen(fullfile(path,'forward_check.csv'),'w');fprintf(fid,'group,max_abs_log10_archive_difference\n');fprintf(fid,'%d,%.12g\n',[(1:4)' delta]');fclose(fid);
        assert(all(delta<.001));
    else
        k=bench-1;y=bench_noise(D.y(test,:),k);id=D.uid(test);g=D.g(test);band=D.band(test);
        f=D.logF(test);lo=D.lo(test);hi=D.hi(test);theta=D.theta(test);theta(g==5)=NaN;
        late=abs(hi-D.parent(test)-6)<1e-9 & hi-lo<6-1e-9;
        old=R.oldF(:,k);oc=R.oldClass(:,k);sig=levels(k)*ones(size(g));
    end
    rng(2312100+bench,'twister');H=hybrid_window(M,y,lo,hi,sig,[],[],[],flVeto);
    rows=[bench*ones(size(id)) id g band f theta lo hi double(late) oc old H.root H.candidate H.regime H.reason H.seed H.fcd H.theta H.resid H.sense H.slope H.dmedian H.confidence];
    form=[repmat('%.15g,',1,size(rows,2)-1) '%.15g\n'];fprintf(out,form,rows');
    groups{bench}=rows;
    fprintf('Finished synthetic bench %d, rows %d, FCD releases %d.\n',bench,numel(id),sum(isfinite(H.fcd)));
end
clear C
field=fopen(fullfile(path,'field_predictions.csv'),'w');
fprintf(field,'case,n,start,stop,sigma,oldClass,oldF,newRoot,candidate,newClass,reason,newF,combo,slope,derivRatio,LAV,sensitivity,rootScore,publishedF\n');
for j=1:numel(R.field)
    u=R.field(j);assert(u.sigma<=.02);rng(2312200+j,'twister');
    H=hybrid_window(M,u.obs,u.x(1),u.x(end),u.sigma,u.x,u.y,[],flVeto);
    combo=NaN;if ismember(H.regime,[2 3]),combo=10^H.theta;end
    fprintf(field,'%s',u.name);fprintf(field,',%.15g',[numel(u.x) u.x(1) u.x(end) u.sigma u.oldClass 10^u.oldF H.root H.candidate H.regime H.reason 10^H.fcd combo H.slope H.dmedian H.resid H.sense H.confidence u.target]);fprintf(field,'\n');
end
fclose(field);score_tables(path,groups);
x=linspace(-2,2,50);F=[1 64];N=[1/16 256];C=[64 512];
diag=fopen(fullfile(path,'identifiability.csv'),'w');fprintf(diag,'group,F1,F2,partner1,partner2,max_abs_log_pressure_gap\n');
for j=[2 3 5]
    if j==2,p=N;t=.5*log10(p)-log10(F);elseif j==3,p=C;t=2*log10(p)-log10(F);else,p=[NaN NaN];t=[0 0];end
    v1=response(j,x,t(1));v2=response(j,x,t(2));gap=max(abs(v1-v2));
    fprintf(diag,'%d,%.9g,%.9g,%.9g,%.9g,%.15g\n',j,F,p,gap);assert(gap<1e-12);
end
fclose(diag);fprintf('All four exams completed, including five in-range field windows. Storage excluded at %.8f dex.\n',R.excludedStorageSigma);
end
function score_tables(path,allRows)
% Summarize aggregate, stratified and selective metrics from predictions in memory.
f=fopen(fullfile(path,'synthetic_metrics.csv'),'w');
fprintf(f,'bench,subset,n,trueF_n,oldClassCorrect_pct,newClassCorrect_pct,classCoverage_pct,classPrecision_pct,oldMedian,oldP90,old2_pct,old10_pct,seedMedian,seedP90,seed2_pct,seed10_pct,issued_n,issuedCoverage_pct,issuedMedian,issuedP90,issued2_pct,issued10_pct,within2All_pct,combo_n,combo2_pct,falseF_on_FL\n');
for b=1:5
    A=allRows{b};g=A(:,3); labels={'all','bearing','short','late'};
    masks={true(size(g)),g<=4,A(:,8)-A(:,7)<=1+1e-10,logical(A(:,9))};
    for j=1:5,labels{end+1}=sprintf('regime%d',j);masks{end+1}=g==j;end
    for j=1:6,labels{end+1}=sprintf('band%d',j);masks{end+1}=g<=4 & A(:,4)==j;end
    for j=1:numel(labels)
        a=A(masks{j},:);if isempty(a),continue;end
        t=a(:,5);finit=isfinite(t);issued=finit & isfinite(a(:,17));dec=a(:,14)>0;
        combo=ismember(a(:,3),[2 3]) & a(:,3)==a(:,14) & isfinite(a(:,18));
        m1=errstats(a(finit,11)-t(finit));m2=errstats(a(finit,16)-t(finit));m3=errstats(a(issued,17)-t(issued));
        m4=errstats(a(combo,18)-a(combo,6));correct=a(:,14)==a(:,3);
        stat=[size(a,1) sum(finit) 100*mean(a(:,10)==a(:,3)) 100*mean(correct) 100*mean(dec) 100*mean(correct(dec)) m1 m2 sum(issued) 100*sum(issued)/sum(finit) m3 100*sum(abs(a(issued,17)-t(issued))<=log10(2))/sum(finit) sum(combo) m4(3) sum(a(:,3)==5 & isfinite(a(:,17)))];
        fprintf(f,'%d,%s',b,labels{j});fprintf(f,',%.13g',stat);fprintf(f,'\n');
    end
end
fclose(f);
end
function stats=errstats(d)
% Report median, nearest-rank P90 and inclusive factor-of-two and ten shares.
if isempty(d),stats=nan(1,4);return;end
e=sort(abs(d));stats=[median(e),e(ceil(.9*numel(e))),100*mean(e<=log10(2)),100*mean(e<=1)];
end