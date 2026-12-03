function out = fcd_run(dataFile,propertyFile,plotFile)
% FCD_RUN Summarize pressure-transient windows with the fixed research model.
% out = fcd_run('measurements.csv','well.properties','diagnostic.png')
% Supply an empty plot path to draw on screen. No file is written by default.
if nargin < 2, error('FCD:Input','Supply a measurement file and a property file.'); end
if nargin < 3, plotFile=''; end
p=readProperties(propertyFile);
[ts,ps,mode,offset,signP,layout,scope,partner,partnerKind]=conversion(p);
[t,v,u,group]=readMeasurements(dataFile);
if ~strcmp(mode,'dimensionless') && any(t<0), error('FCD:Time','Elapsed time must be nonnegative.'); end
signal=signP*(v-offset);
if any(signal(t>0)<=0),error('FCD:Pressure','Every positive-time row needs positive pressure change. Check signal units, direction and pressure origin.');end
keep=t>0; t=t(keep);signal=signal(keep);u=u(keep);group=group(keep);
if isempty(t),error('FCD:Input','No positive elapsed times available.');end
[t,ord]=sort(t); signal=signal(ord); u=u(ord);group=group(ord);
if any(diff(t)<=0),error('FCD:Time','Elapsed times must be distinct. Combine repeated gauge readings upstream and document how.');end
x=log10(t*ts);y=log10(signal*ps);
labels={'input'}; ix={1:numel(t)};
if strcmp(layout,'full')
    labels{1}='full record';
    if any(group>0)
        ids=unique(group(group>0));
        for i=1:numel(ids), ix{end+1}=find(group==ids(i));labels{end+1}=sprintf('segment %g',ids(i));end
    else
        band=floor((x-x(1))+1e-10); ids=unique(band);
        if numel(ids)>1
            for i=1:numel(ids), ix{end+1}=find(band==ids(i));labels{end+1}=sprintf('time band %d',i);end
        end
    end
end
persistent M
if isempty(M),a=load(fullfile(fileparts(mfilename('fullpath')),'private','models.mat'),'M');M=a.M;end
noise=nan(size(ix));
for i=1:numel(ix),j=ix{i};noise(i)=effectiveNoise(x(j),y(j),u(j));end
screen=noise;
if numel(ix)>1
    % A quiet aggregate must never overrule an explicitly or automatically
    % examined noisy subwindow. Insufficient subwindows keep their own refusal.
    v=noise(isfinite(noise));if ~isempty(v),screen(1)=max(v);end
end
saved=rng;restore=onCleanup(@() rng(saved)); %#ok<NASGU>
for i=1:numel(ix)
   j=ix{i};a=classify(M,x(j),y(j),noise(i),screen(i),scope,partner,partnerKind);
   a.window=labels{i};a.tFirst=t(j(1));a.tLast=t(j(end));a.n=numel(j);
   if i==1, out=a;else,out(i)=a;end %#ok<AGROW>
   fprintf('%s | %s | %s | sigma %.6g | %s\n',a.window,a.verdict,a.regimeName,a.sigma,a.reasonText);
   if ~isempty(a.rootScores),fprintf('  %s. Root scores BL/EL/WBS/PR/FL: %.4f %.4f %.4f %.4f %.4f\n',a.routeText,a.rootScores);end
   if isfinite(a.fcd),fprintf('  FCD %.8g\n',a.fcd);end
   if isfinite(a.combination),fprintf('  %s = %.8g\n',a.combinationName,a.combination);end
end
drawResult(x,y,ix,out,plotFile);
end

function p=readProperties(name)
if isstruct(name),p=name;return;end
f=fopen(name,'rt');if f<0,error('FCD:File','Cannot read property file %s.',name);end
closeFile=onCleanup(@() fclose(f));p=struct; %#ok<NASGU>
while true
    s=fgetl(f);if ~ischar(s),break;end
    s=strtrim(s);if isempty(s)||s(1)=='#',continue;end
    k=find(s=='=',1);if isempty(k),error('FCD:Property','Expected key=value: %s',s);end
    key=strtrim(s(1:k-1));val=strtrim(s(k+1:end));
    if ~isvarname(key)||isfield(p,key),error('FCD:Property','Invalid or duplicate property %s.',key);end
    p.(key)=val;
end
end

function [ts,ps,mode,off,sgn,layout,scope,partner,pk]=conversion(p)
need(p,{'mode','layout','scope','time_basis'});mode=p.mode;layout=p.layout;scope=p.scope;
if ~any(strcmp(layout,{'full','partial'})),error('FCD:Property','layout must be full or partial.');end
if ~any(strcmp(scope,{'single_vertical','dual_porosity','multiple_fractures','unsupported'})),error('FCD:Property','Unknown well model scope.');end
if ~any(strcmp(p.time_basis,{'elapsed_hours','dimensionless','gas_pseudotime_hours'})),error('FCD:Property','Specify supported time basis and units.');end
off=0;sgn=1;partner=NaN;pk='';
if strcmp(mode,'dimensionless')
   if ~strcmp(p.time_basis,'dimensionless'),error('FCD:Property','Dimensionless input requires dimensionless time.');end
   ts=1;ps=1;
elseif strcmp(mode,'published_scaling')
   need(p,{'tD_per_hour','pD_per_signal','scaling_source','signal_unit'});
   if ~strcmp(p.time_basis,'elapsed_hours')||~any(strcmp(p.signal_unit,{'delta_psi','delta_pseudopressure_psi2_cp'})),error('FCD:Property','Published scaling needs elapsed hours and documented pressure-change units.');end
   ts=num(p,'tD_per_hour');ps=num(p,'pD_per_signal');
elseif any(strcmp(mode,{'oil_delta','oil_buildup','oil_drawdown','gas_delta_m'}))
   keys={'k_md','h_ft','q','B_rb_stb','mu_cp','phi','ct_psi','rw_ft','xf_ft','time_constant'};
   if strcmp(mode,'gas_delta_m'),keys{end+1}='temperature_R';end
   if any(strcmp(mode,{'oil_buildup','oil_drawdown'})),keys{end+1}='pressure_origin_psi';end
   need(p,keys);
   if strcmp(p.time_basis,'dimensionless')||(~strcmp(mode,'gas_delta_m')&&~strcmp(p.time_basis,'elapsed_hours')),error('FCD:Property','Check time basis against fluid mode.');end
   k=num(p,'k_md');h=num(p,'h_ft');q=num(p,'q');mu=num(p,'mu_cp');phi=num(p,'phi');ct=num(p,'ct_psi');num(p,'rw_ft');xf=num(p,'xf_ft');
   if phi>1,error('FCD:Property','phi must be a fraction in (0,1].');end
   ts=num(p,'time_constant')*k/(phi*mu*ct*xf^2);
   if strcmp(mode,'gas_delta_m')
     if ~strcmp(char(p.B_rb_stb),'not_applicable_gas'),error('FCD:Property','Gas pseudopressure requires B_rb_stb=not_applicable_gas.');end
     ps=k*h/(1424*q*num(p,'temperature_R'));
   else
     ps=k*h/(141.2*q*num(p,'B_rb_stb')*mu);
     if any(strcmp(mode,{'oil_buildup','oil_drawdown'})),off=num(p,'pressure_origin_psi');end
     if strcmp(mode,'oil_drawdown'),sgn=-1;end
   end
else,error('FCD:Property','Unknown pressure mode. See README.');end
if strcmp(p.time_basis,'gas_pseudotime_hours')
   % The adopted Phase 2 feature convention has no validated general mapping
   % from a publisher-specific gas pseudotime to elapsed shut-in time.
   scope='unsupported';
end
if isfield(p,'partner_value')||isfield(p,'partner_type')
   need(p,{'partner_type','partner_value','partner_source'});pk=p.partner_type;
   if ~any(strcmp(pk,{'NFD','CDF'})),error('FCD:Property','Specify partner_type=NFD or CDF.');end
   partner=num(p,'partner_value');
end
end
function need(p,keys)
missing={};
for i=1:numel(keys)
 if ~isfield(p,keys{i})||isempty(p.(keys{i})),missing{end+1}=keys{i};end %#ok<AGROW>
end
if ~isempty(missing),error('FCD:MissingProperties','Missing required properties: %s.',strjoin(missing,', '));end
end
function v=num(p,key)
v=p.(key);if ischar(v),v=str2double(v);end
if ~isscalar(v)||~isfinite(v)||v<=0,error('FCD:Property','%s must be a finite positive number.',key);end
end
function [t,p,u,g]=readMeasurements(path)
f=fopen(path,'rt');if f<0,error('FCD:File','Cannot read %s.',path);end
c=onCleanup(@() fclose(f)); %#ok<NASGU>
head=fgetl(f);if ~ischar(head),error('FCD:Input','Missing column header.');end
if ~isempty(strfind(head,',')),pat=',';elseif ~isempty(strfind(head,sprintf('\t'))),pat='\t';else,pat='\s+';end
names=strtrim(regexp(strtrim(head),pat,'split')); ti=find(ismember(names,{'time','shut_in_h','tD'}));pi=find(ismember(names,{'pressure','signal','pD'})); ui=find(strcmp(names,'reading_floor_dex'));gi=find(strcmp(names,'window_id'));
if numel(ti)~=1||numel(pi)~=1||numel(ui)>1||numel(gi)>1,error('FCD:Input','Use exactly one time and pressure column; see template.');end
rows=zeros(0,4);i=1;
while true
 s=fgetl(f);if ~ischar(s),break;end
 i=i+1;if isempty(strtrim(s))||strncmp(strtrim(s),'#',1),continue;end
 z=regexp(strtrim(s),pat,'split');if numel(z)~=numel(names),error('FCD:Input','Column count mismatch at line %d.',i);end
 a=[str2double(z{ti}) str2double(z{pi}) 0 0];
 if ~isempty(ui)&&~isempty(strtrim(z{ui})),a(3)=str2double(z{ui});end
 if ~isempty(gi),a(4)=str2double(z{gi});end
 if any(~isfinite(a))||a(1)<0||a(3)<0||a(4)<0||fix(a(4))~=a(4),error('FCD:Input','Invalid numeric field at line %d.',i);end
 rows(end+1,:)=a; %#ok<AGROW>
end
t=rows(:,1);p=rows(:,2);u=rows(:,3);g=rows(:,4);
end
function v=effectiveNoise(x,y,f)
if numel(x)<3,v=NaN;return;end
w=(x(2:end-1)-x(1:end-2))./(x(3:end)-x(1:end-2));
e=(y(2:end-1)-(1-w).*y(1:end-2)-w.*y(3:end))./sqrt(1+(1-w).^2+w.^2);
v=max([sqrt(mean(e.^2)) 1.4826*median(abs(e-median(e))) sqrt(mean(f.^2))]);
end
function a=classify(M,x,y,noise,screen,scope,partner,pk)
names={'bilinear flow','early linear model','wellbore storage','pseudo-radial flow','formation-linear flow'};
reasons={'passed the pressure, derivative, support and identifiability checks','network cascade has no decisive route','effective noise exceeds 0.02 dex or cannot be estimated','window outside the supported span or time range','observed slope is inconsistent with the candidate','pressure residual or derivative shape fails the fit gate','fit ends at the parameter bound','parameter response is too weak','formation-linear behavior also explains these data'};
a=struct('window','','tFirst',NaN,'tLast',NaN,'n',0,'sigma',noise,'screenSigma',screen,'logStart',x(1),'logStop',x(end),'verdict','abstained','regimeName','unresolved','root',0,'candidate',0,'regime',0,'reason',2,'reasonText',reasons{3},'routeText','unscored','rootScores',[],'pairLabels',[],'pairScores',[],'rootScore',NaN,'fcd',NaN,'combination',NaN,'combinationName','','parameterStatus','withheld','residualDex',NaN,'slope',NaN,'derivativeRatio',NaN);
if numel(x)<3,a.reasonText='fewer than three distinct positive observations; noise cannot be estimated';return;end
if ~isfinite(screen)||screen>.02
 if screen>noise,a.reasonText='a constituent segment exceeds the 0.02 dex noise ceiling';end;return
end
if ~strcmp(scope,'single_vertical'),a.reason=9;a.reasonText='documented reservoir geometry or time convention is outside the trained model';return;end
xx=linspace(x(1),x(end),50); yy=interp1(x,y,xx,'linear');
[X,~,~,~]=window_features(yy,x(1),x(end));[cand,root,~,prob]=net_outputs(M,X);
v=[(X-M.mean)./M.sd 1]'; h=tanh(M.classifier.A*v); z=M.classifier.B*[h;1];
a.rootScores=prob;a.rootScore=max(prob);a.root=root;a.candidate=cand;a.pairLabels=M.pairs;a.pairScores=1./(1+exp(-z(6:15)))';
if sum(prob>=.2)==2, ids=find(prob>=.2);pair=find(M.pairs(:,1)==ids(1)&M.pairs(:,2)==ids(2),1);a.routeText=sprintf('Root winner %s; specialist %s / %s gave %.4f for its first class',names{root},names{ids(1)},names{ids(2)},a.pairScores(pair));
elseif cand>0,a.routeText=sprintf('Direct root route to %s',names{cand});
else,a.routeText=sprintf('Root winner %s did not clear the routing threshold',names{root});end
% One deterministic GA stream per window, independent of row, file and user RNG.
rng(2312201,'twister'); H=hybrid_window(M,yy,x(1),x(end),screen,x',y',[],true);
a.regime=H.regime;a.reason=H.reason;a.reasonText=reasons{H.reason+1};a.residualDex=H.resid;a.slope=H.slope;a.derivativeRatio=H.dmedian;
if H.regime==0,return;end
a.verdict='issued';a.regimeName=names{H.regime};
if isfinite(H.fcd),a.fcd=10^H.fcd;a.parameterStatus='direct FCD';end
if H.regime==2||H.regime==3
 a.combination=10^H.theta;
 if H.regime==2,a.combinationName='sqrt(NFD)/FCD';relevant=strcmp(pk,'NFD');else,a.combinationName='CDF^2/FCD';relevant=strcmp(pk,'CDF');end
 a.parameterStatus='identifiable combination only';
 if relevant && isfinite(partner)
    if H.regime==2,a.fcd=sqrt(partner)/a.combination;else,a.fcd=partner^2/a.combination;end
    a.parameterStatus='conditional FCD from independently supplied partner';
 end
elseif H.regime==5,a.parameterStatus='FCD is unidentifiable in formation-linear flow';end
end
function drawResult(x,y,idx,out,path)
if isempty(path),f=figure('Name','Fractured-well pressure interpretation');else,f=figure('Visible','off','Color','w');end
ax=axes('Parent',f);plot(ax,x,y,'ko','MarkerSize',4);hold(ax,'on');colors=lines(5);leg={'observations'};
for i=1:numel(out)
 if numel(out)>1 && i==1,continue;end
 z=idx{i};c=[.53 .53 .53];if out(i).regime,c=colors(out(i).regime,:);end
 plot(ax,x(z),y(z),'-','Color',c,'LineWidth',2);leg{end+1}=sprintf('%s: %s',out(i).window,out(i).regimeName); %#ok<AGROW>
end
xlabel(ax,'log_{10} dimensionless time');ylabel(ax,'log_{10} dimensionless pressure change');
title(ax,sprintf('%s | effective noise %.4g dex',out(1).verdict,out(1).sigma),'Interpreter','none');
legend(ax,leg,'Location','best','Interpreter','none');grid(ax,'on');
if ~isempty(path),print(f,path,'-dpng','-r120');close(f);end
end
