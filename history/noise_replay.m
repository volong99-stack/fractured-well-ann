function noise_replay(out,destination)
% Historical noise ladder with the portable held-out numerical fixture.
dataset=fullfile(out,'fcd_dataset.mat');weights=fullfile(out,'fcd_regressor.mat');
before={hashfile(dataset),hashfile(weights)};
D=load(dataset,'rowID','regime','split','s','pressure','timeByRegime','axesSpec','logFCD','logLimits','names');
N=load(weights,'I','HN','O','Wts','totalLayers','logLimits','trainingIDs','validationIDs');
assert(isequal(N.totalLayers,[100 50 1]) && isequal(N.logLimits,D.logLimits));
idx=find(D.split==3); ids=D.rowID(idx); g=double(D.regime(idx));
assert(numel(unique(ids))==6000 && all(accumarray(g,1)==1500));
assert(isempty(intersect(ids,[N.trainingIDs;N.validationIDs])));
truth=D.logFCD(idx); P=D.pressure(idx,:); refInputs=D.s(idx,:);
T=D.timeByRegime(g,:); ax=D.axesSpec(g,:);
assert(isequal(size(P),[6000 50]) && all(isfinite(P(:))) && all(P(:)>0));
groupNames=[{'Overall'},D.names(1:4)];
clear D
clean=make_inputs(P,T,ax);
assert(isequal(clean,refInputs),'Clean reconstruction differs from stored network inputs');
ref=dlmread(fullfile(out,'heldout_predictions.csv'),',',1,0);
assert(isequal(ids,ref(:,1)) && isequal(g,ref(:,2)));
assert(max(abs(truth-ref(:,6)))<1e-11);
baseEstimate=infer(N,clean);
maxBaselineGap=max(abs(baseEstimate-ref(:,7)));
assert(maxBaselineGap<1e-10,'Frozen regressor failed the Phase 1 prediction replay');
% Interval-equivalent dP/dln(t) on the original sample grid, with measured P1 as anchor.
dt=diff(log(T),1,2); derivative=diff(P,1,2)./dt;
assert(all(dt(:)>0) && all(isfinite(derivative(:))) && all(derivative(:)>0));
reconstructed=integrate(P(:,1),derivative,dt);
maxRoundTrip=max(max(abs(reconstructed-P)./P));
reconstructedInputs=make_inputs(reconstructed,T,ax);
maxInputGap=max(abs(reconstructedInputs(:)-clean(:)));
maxDerivativeZeroGap=max(abs(infer(N,reconstructedInputs)-baseEstimate));
assert(maxRoundTrip<1e-12 && maxInputGap<1e-12 && maxDerivativeZeroGap<1e-10);
% Seed blocks keep the original P1/P2 realizations fixed on all existing rungs.
rngSeeds=[610051:610055;610101:610105;610201:610205;610501:610505];
dSeeds=612201:612205; sigma=[.005 .01 .02 .05];
condition={'Clean 0','Pressure 0.005','Pressure 0.01','Pressure 0.02','Pressure 0.05',...
           'Drift +5% only','Derivative 0.02','Pressure 0.02 and drift +5%'};
nCond=numel(condition);
scores=cell(nCond,1); seeds=cell(nCond,1); diagnostics=cell(nCond,1);
scores{1}=metrics(baseEstimate,truth,g); seeds{1}=0;
scores{6}=metrics(infer(N,make_inputs(1.05*P,T,ax)),truth,g); seeds{6}=0;
logP=log10(P); bilinear=g==1; storage=g==3; family=bilinear|storage;
% Analytic inverse of the pure bilinear kernel at FCD=1; fit only the amplitude.
logUnit=log10(pi/(sqrt(2)*gamma(1.25)))+.25*log10(T(bilinear,:));
cleanType=2*mean(logUnit-logP(bilinear,:),2);
typeCleanGap=max(abs(cleanType-truth(bilinear)));
assert(typeCleanGap<1e-4);
comparison=zeros(4,4,5);
for level=1:numel(sigma)
    c=level+1; seeds{c}=rngSeeds(level,:);
    for j=1:5
        rng(rngSeeds(level,j),'twister');
        e=sigma(level)*randn(size(P));
        noisy=10.^(logP+e);
        estimate=infer(N,make_inputs(noisy,T,ax));
        scores{c}(:,:,j)=metrics(estimate,truth,g);
        diagnostics{c}(j,:)=[mean(e(:)),std(e(:),0)];
        if sigma(level)==.01
            matched=2*mean(logUnit-log10(noisy(bilinear,:)),2);
            comparison(1,:,j)=factors(estimate(bilinear),truth(bilinear));
            comparison(2,:,j)=factors(matched,truth(bilinear));
            comparison(3,:,j)=factors(estimate(storage),truth(storage));
            comparison(4,:,j)=factors(estimate(family),truth(family));
        end
        if sigma(level)==.02
            scores{8}(:,:,j)=metrics(infer(N,make_inputs(1.05*noisy,T,ax)),truth,g);
        end
    end
end
seeds{8}=rngSeeds(3,:); seeds{7}=dSeeds;
for j=1:5
    rng(dSeeds(j),'twister');
    e=.02*randn(size(derivative));
    noisyDerivative=derivative.*10.^e;
    noisy=integrate(P(:,1),noisyDerivative,dt);
    scores{7}(:,:,j)=metrics(infer(N,make_inputs(noisy,T,ax)),truth,g);
    diagnostics{7}(j,:)=[mean(e(:)),std(e(:),0)];
end
for c=[2 3 4 5 7]
    goal=.02;
    if c<=5, goal=sigma(c-1); end
    assert(all(abs(diagnostics{c}(:,1))<.015*goal));
    assert(all(abs(diagnostics{c}(:,2)/goal-1)<.015));
end
after={hashfile(dataset),hashfile(weights)};
assert(isequal(after,before),'Phase 1 source hash changed during noise test');
logPath=fullfile(destination,'noise_results.log');
f=fopen(logPath,'wt'); assert(f>=0); cleanup=onCleanup(@() fclose(f));
fprintf(f,'Frozen Phase 1 regressor | MATLAB %s\n',version);
fprintf(f,'6000 identical held-out row IDs (1500/regime). Input = 50 fixed times interleaved with 50 normalized pressures. Training and validation ID overlap = 0.\n');
fprintf(f,'Source | SHA-256 before | SHA-256 after\n');
fprintf(f,'dataset | %s | %s\nweights | %s | %s\n',before{1},after{1},before{2},after{2});
fprintf(f,'Clean inputs match stored values exactly. Maximum reloaded clean log10 prediction difference from Phase 1 CSV = %.3g.\n',maxBaselineGap);
fprintf(f,'Random pressure arm: log10(P*)=log10(P)+sigma*Z independently per raw pressure value. Four levels, five independent draws each, MT19937 (twister).\n');
fprintf(f,'Drift only: P*=1.05*P everywhere. The paired drift plus noise arm also applies that factor to the same five pressure draws at sigma 0.02.\n');
fprintf(f,'Derivative arm: positive interval D=delta(P)/delta(ln t), D*=D*10^(0.02*Z), and P* reconstructed by summing D* times interval width with original first pressure fixed. This yields 49 independent errors and 50 resulting pressures per curve.\n');
fprintf(f,'Derivative zero-noise check: max relative pressure error %.3g; max normalized input difference %.3g; max log10 prediction difference %.3g.\n',maxRoundTrip,maxInputGap,maxDerivativeZeroGap);
fprintf(f,'Seeds: pressure .005 = %s; pressure .01 = %s; pressure .02 and paired drift = %s; pressure .05 = %s; derivative .02 = %s.\n',...
    mat2str(rngSeeds(1,:)),mat2str(rngSeeds(2,:)),mat2str(rngSeeds(3,:)),mat2str(rngSeeds(4,:)),mat2str(dSeeds));
fprintf(f,'Baseline and drift alone each have one deterministic score. Other entries are means +/- sample standard deviation (n-1) of five separately computed metrics; percent SDs are percentage points. The five scores reuse the same 6000 cases.\n');
fprintf(f,'Error = abs(log10(estimate/true FCD)), P90 nearest rank, factor thresholds inclusive. Percent columns use 0 to 100. Phase 1 output decoding is unclipped.\n\n');
fprintf(f,'BEGIN SUMMARY TABLE\n');
fprintf(f,'Condition | Regime | N | Median (dex) | P90 (dex) | Within 2x (%%) | Within 10x (%%)\n');
for c=1:nCond
    mu=mean(scores{c},3); sd=std(scores{c},0,3); k=size(scores{c},3);
    for r=1:5
        n=1500; if r==1, n=6000; end
        fprintf(f,'%s | %s | %d',condition{c},groupNames{r},n);
        for m=1:4
            if m<=2, fmt='%.6f'; else, fmt='%.4f'; end
            fprintf(f,[' | ' fmt],mu(r,m));
            if k>1, fprintf(f,[' +/- ' fmt],sd(r,m)); end
        end
        fprintf(f,'\n');
    end
end
fprintf(f,'END SUMMARY TABLE\n\n');
field_report(f,scores,sigma,comparison,typeCleanGap);
fprintf(f,'\nBEGIN REALIZATIONS\n');
fprintf(f,'Condition | Seed | Regime | Median | P90 | Within2Pct | Within10Pct\n');
for c=1:nCond
    for j=1:size(scores{c},3)
        for r=1:5
            fprintf(f,'%s | %d | %s | %.12g | %.12g | %.12g | %.12g\n',condition{c},seeds{c}(j),groupNames{r},scores{c}(r,:,j));
        end
    end
end
fprintf(f,'END REALIZATIONS\n\nGaussian error diagnostics: condition | seed | raw log10 error mean | raw log10 error sample SD\n');
for c=[2 3 4 5 7]
    for j=1:5
        fprintf(f,'%s | %d | %.9g | %.9g\n',condition{c},seeds{c}(j),diagnostics{c}(j,:));
    end
end
fprintf(f,'Noise run complete. Both Phase 1 hashes verified before and after.\n');
fprintf('NOISE TEST COMPLETE. Baseline replay and derivative zero-noise checks passed. Scored %d condition/regime cells.\n',nCond*5);
end

function inputs=make_inputs(p,time,ax)
assert(all(isfinite(p(:))) && all(p(:)>0));
x=.1+bsxfun(@rdivide,.8*bsxfun(@minus,log10(time),log10(time(:,1))),ax(:,2)-ax(:,1));
y=.1+bsxfun(@rdivide,.8*bsxfun(@minus,log10(p),log10(10.^ax(:,3))),ax(:,4));
% In the original script these are two successive tests, not an if/else pair.
y(y<.1)=.99;
y(y>.9)=.01;
inputs=zeros(size(p,1),2*size(p,2));
inputs(:,1:2:end)=x; inputs(:,2:2:end)=y;
end

function p=integrate(anchor,d,widths)
p=[anchor,bsxfun(@plus,anchor,cumsum(d.*widths,2))];
end

function logEstimate=infer(n,s)
a=squeeze(n.Wts(1,1:n.HN,1:n.I+1));
b=reshape(n.Wts(2,1,1:n.HN+1),1,[]);
h=1./(1+exp(-(a*[s';ones(1,size(s,1))])));
scaled=(1./(1+exp(-(b(1:end-1)*h+b(end)))))';
logEstimate=n.logLimits(1)+(scaled-.1)*diff(n.logLimits)/.8;
assert(all(isfinite(logEstimate)));
end

function tab=metrics(est,truth,g)
err=abs(est-truth);
tab=zeros(5,4);
for k=0:4
    if k==0, e=err; else, e=err(g==k); end
    e=sort(e); n=numel(e);
    tab(k+1,:)=[median(e),e(ceil(.9*n)),100*sum(e<=log10(2))/n,100*sum(e<=1)/n];
end
end

function row=factors(estimate,truth)
e=sort(abs(estimate-truth)); n=numel(e);
row=[10^median(e),10^e(ceil(.9*n)),100*mean(e<=log10(2)),100*mean(e<=log10(3))];
end

function field_report(f,scores,sigma,cmp,cleanGap)
fprintf(f,'BEGIN FIELD COMPARISON\n');
fprintf(f,'Realistic benchmark: sigma = 0.01. Across 6000 held-out curves, %.2f%% +/- %.2f percentage points were within 2x (clean %.2f%%), %.2f%% within 10x, and median factor error was %.2fx. These compare synthetic truth against frozen predictions.\n',...
    mean(scores{3}(1,3,:)),std(scores{3}(1,3,:)),scores{1}(1,3),mean(scores{3}(1,4,:)),10^mean(scores{3}(1,1,:)));
scenarios={'Clean modern quartz buildup (high quality)','Typical good field test (realistic benchmark)',...
           'Older gauge or thermally disturbed early-time test (severe but usable)','Severely disturbed trace, generally rejected or heavily smoothed (beyond-acceptable stress)'};
fprintf(f,'Pressure noise sigma | Upward 1-SD pressure change | Illustrative field situation | Overall within 2x\n');
for i=1:4
    z=scores{i+1};
    fprintf(f,'%.3f | %.2f%% | %s | %.2f%% +/- %.2f pp\n',sigma(i),100*(10^sigma(i)-1),scenarios{i},mean(z(1,3,:)),std(z(1,3,:)));
end
fprintf(f,'The rungs describe effective pressure-signal scatter. The 0.5-2%% and ~5%% scenario anchors correspond exactly to log10 sigmas 0.00217-0.00860 and 0.02119. The rounded headline rung represents about 2%%. These are design assumptions for comparison, not measurements of Long''s wells or universal acceptance limits.\n');
fprintf(f,'Weatherford specifies 0.006 psi resolution and 0.02%% full-scale accuracy for a 15000-psi quartz tool. A roughly 0.01-psi increment is 0.001-0.01%% of a 1000-100 psi pressure change. That is consistent with a sub-1%% instrument floor in a stable test. Full-scale accuracy (up to 3 psi for this model) is an error bound, distinct from point-to-point noise. Weatherford: https://www.weatherford.com/drilling-and-evaluation/wireline-products/production-analysis/quartz-pressure-tool/\n');
fprintf(f,'Earth tides can cause slow sub-psi excursions (0.001-0.3 psi in examples). Temperature and fluid-density transients can mask the early pressure response, especially on poorer gauges. These disturbances are correlated in time. The ladder uses independent scatter and the bias arm only a fixed offset. Arditty, Stanford SGP-TR-34: https://geothermal.stanford.edu/sites/g/files/sbiybj20571/files/media/file/sgp-tr-034.pdf | Hakim et al., SPE-182329: https://doi.org/10.2118/182329-MS | SPE-77701: https://doi.org/10.2118/77701-MS\n');
fprintf(f,'Conventional matching on the identical five sigma=0.01 draws (factor statistics are per-draw, then averaged):\n');
fprintf(f,'Method and regime | N per draw | Median error factor | P90 error factor | Within 2x (%%) | Within 3x (%%)\n');
labels={'Frozen ANN, pure bilinear','Analytic amplitude match, pure bilinear','Frozen ANN, bilinear with storage','Frozen ANN, two bilinear regimes pooled'};
for i=1:4
    n=1500; if i==4, n=3000; end
    fprintf(f,'%s | %d',labels{i},n);
    for j=1:4
        fprintf(f,' | %.4f +/- %.4f',mean(cmp(i,j,:)),std(cmp(i,j,:)));
    end
    fprintf(f,'\n');
end
fprintf(f,'The matcher vertically aligns the analytic quarter-slope pressure curve in log space over the same 50 raw samples. It receives the true regime and the fixed physical scales. Only the amplitude is fitted. Its clean maximum log10 FCD error was %.3g. The mixed-regime ANN receives the original 100 normalized inputs. This is a controlled comparison with an ideal type curve. It measures neither manual-interpreter accuracy nor field performance. Cinco-Ley and Samaniego, 1981: https://doi.org/10.2118/7490-PA\n',cleanGap);
fprintf(f,'The requested 2-3x range is a field rule of thumb for manual bilinear matching. The literature reviewed supports uncertainty and non-uniqueness but does not establish that range as a universal dimensionless FCD accuracy at this noise. Archer et al. report a mean dimensional conductivity of 6920 md-ft vs 4500 md-ft for their reference well using regression with eye checks, under a different noise law. That study supplies context, not an equivalent manual benchmark. https://doi.org/10.2118/77533-MS\n');
fprintf(f,'Information limits persist on perfectly clean curves. Early Linear identifies sqrt(NFD)/FCD. Bilinear with storage identifies CDF^2/FCD. In both, the Phase 1 matched pairs differ 64-fold in FCD and generate effectively identical inputs. Formation Linear is exactly insensitive to FCD and was excluded from scoring. Pure bilinear is identifiable with known scales. Without a regime label, some pure bilinear and pseudo-radial normalized curves nearly coincide. See the independent identifiability demonstration in the Phase 2 reproduction.\n');
fprintf(f,'END FIELD COMPARISON\n');
end

function h=hashfile(path)
md=java.security.MessageDigest.getInstance('SHA-256');
f=fopen(path,'rb'); assert(f>=0); closeFile=onCleanup(@() fclose(f));
while true
    buf=fread(f,1048576,'*uint8');
    if isempty(buf), break; end
    md.update(typecast(buf,'int8'));
end
h=lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end