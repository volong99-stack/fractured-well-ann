function totals=audit_field(root,destination)
% Recount filed predictions and reconstruct noise and both axes from native observations.
% This routine does not call the estimator, its noise routine or any network.
checkPixelReadings(root);
for stages={'development','prospective'}
 stage=stages{1}; map=readtable(fullfile(root,'corpus',[stage '_index.csv']));
 Y=readtable(fullfile(root,'results',stage,[stage '_predictions.csv']));
 assert(isequal(map.record,Y.record)&&isequal(map.well,Y.well));
 for i=1:height(Y)
  id=map.record{i};dirpath=fullfile(root,'corpus',map.folder{i});
  D=readtable(fullfile(dirpath,[id '.csv']));ns=D.Properties.VariableNames;
  if ismember('time',ns),t=D.time;v=D.pressure;else,t=D.shut_in_h;v=D.signal;end
  use=t>0 & v>0;t=t(use);v=v(use);w=D.reading_floor_dex(use);
  x=log10(t);p=log10(v);er=zeros(length(x)-2,1);
  for j=2:numel(x)-1
   delta=[x(j+1)-x(j),x(j)-x(j-1)];weights=delta/sum(delta);
   er(j-1)=(p(j)-weights*[p(j-1);p(j+1)])/norm([1 weights]);
  end
  sigma=max([norm(er)/sqrt(numel(er)),1.4826*median(abs(er-median(er))),norm(w)/sqrt(numel(w))]);assert(abs(sigma-Y.sigma(i))<1e-9);
  pr=fileread(fullfile(dirpath,[id '.properties']));
  if ~isempty(strfind(pr,'mode=published_scaling')),scale=value(pr,'tD_per_hour');
  else,scale=value(pr,'time_constant')*value(pr,'k_md')/(value(pr,'phi')*value(pr,'mu_cp')*value(pr,'ct_psi')*value(pr,'xf_ft')^2);end
  assert(max(abs([log10(t(1)*scale)-Y.logStart(i),log10(t(end)*scale)-Y.logStop(i)]))<1e-9);
 end
 if strcmp(stage,'development')
  nat=strcmp(map.part,'development'); design=strcmp(map.part,'design_seen'); active=nat & Y.sigma<=.02 & Y.reason~=9;
  assert(numel(unique(Y.well(design)))==3 && nnz(design)==5 && ~any(Y.issued(design)));
  assert(nnz(nat)==5 && nnz(active)==2 && ~any(Y.issued(active)));
 else
  assert(numel(unique(map.well))==height(map));
  eligible=Y.sigma<=.02 & Y.reason~=9;
  selected=eligible & Y.issued>0;
  correct=selected & Y.issued==map.source_class;
  numeric=selected & isfinite(Y.fcd) & isfinite(map.source_fcd);
  within=numeric & abs(log10(Y.fcd./map.source_fcd))<=log10(2);
  high=selected & Y.rootScore>=.95;
  totals=[height(Y),nnz(eligible),nnz(selected),nnz(correct),nnz(numeric),nnz(within),nnz(correct & within),nnz(high),nnz(high&correct),nnz(high&within)];
  assert(isequal(totals,[7,6,1,0,1,1,0,1,0,1]));
  f=fopen(fullfile(destination,'field_counts.csv'),'w');assert(f>=0);fprintf(f,'nominated,eligible,issued,regimeCorrect,fcdGradableIssued,fcdWithin2,jointCorrect,topIssued,topRegimeCorrect,topFcdWithin2\n');fprintf(f,'%d,%d,%d,%d,%d,%d,%d,%d,%d,%d\n',totals);fclose(f);
 end
end
G=readtable(fullfile(root,'results','development','grid_by_well.csv'));
policies=unique([G.lossFloor G.shapeMultiplier G.minSpan G.noiseCeiling],'rows'); assert(size(policies,1)==16 && height(G)==80 && ~any(G.heldoutIssued));
assert(ceil(log(.05)/log(.9))==29);disp('Independent source-series and filed-result checks passed.');
end
function a=value(s,k)
t=regexp(s,['(?m)^' k '=([^\r\n]+)'],'tokens','once');a=str2double(t{1});
end

function checkPixelReadings(root)
% Recover source time, pressure and reading allowance from every nondesign pixel record.
f=fopen(fullfile(root,'corpus','sources','digitization.csv'),'rt');assert(f>=0);
guard=onCleanup(@() fclose(f));fgetl(f);expectedRows=0; %#ok<NASGU>
while true
 line=fgetl(f);if ~ischar(line),break;end
 a=strsplit(line,',');id=a{1};mode=a{3};cal=cellfun(@str2double,a(4:end));
 path=fullfile(root,'corpus','development',[id '.csv']);if ~exist(path,'file'),path=fullfile(root,'corpus','prospective',[id '.csv']);end
 d=readtable(path);x=d.x_px;y=d.y_px;origin=cal(3)+cal(8)*(x-cal(1));
 if strncmp(mode,'loglog',6)
  m=regexp(mode,'at_([0-9.]+)hr','tokens','once');t0=str2double(m{1});
  pressure=cal(4)*10.^((origin-y)/cal(6));unc=repmat(cal(7)/cal(6),size(x));
 else
  t0=1;absP=cal(4)+(origin-y)*cal(5)/cal(6);
  m=regexp(mode,'_([0-9.]+)$','tokens','once');baseline=str2double(m{1});
  if strncmp(mode,'absolute_liquid_falloff',23),pressure=baseline-absP;else,pressure=absP-baseline;end
  unc=log10(1+cal(7)*cal(5)./(cal(6)*pressure));
 end
 time=t0*10.^((x-cal(1))/cal(2));
 assert(all(abs(log10(d.time./time))<1e-9)&&all(abs(log10(d.pressure./pressure))<1e-9),'Source scale mismatch: %s',id);
 assert(all(abs(unc-d.reading_floor_dex)<1e-9),'Reading allowance mismatch: %s',id);
 expectedRows=expectedRows+height(d);
end
assert(expectedRows==276);fprintf('Checked %d plotted native time/pressure readings against the axis calibrations.\n',expectedRows);
end
