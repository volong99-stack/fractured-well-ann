function development_grid(root,dest)
% Fixed sensitivity study only. No threshold selection or field tuning is authorized by this sample.
if ~exist(dest,'dir'),mkdir(dest);end
S=readtable(fullfile(root,'results','development','development_predictions.csv'));
L=load(fullfile(root,'code','private','models.mat'),'M');M=L.M;
f=fopen(fullfile(dest,'grid_by_well.csv'),'w');assert(f>=0);guard=onCleanup(@() fclose(f)); %#ok<NASGU>
fprintf(f,'lossFloor,shapeMultiplier,minSpan,noiseCeiling,well,eligible,heldoutIssued,reason,FCD,rootScore,sourceRegime,sourceFCD\n');
idx=find(strcmp(S.part,'development'));
for lf=[.025 .035],for shape=[1 1.25],for width=[.25 .5],for ceiling=[.01 .02]
 for ii=1:numel(idx)
   i=idx(ii);n=S.record{i};r=S.reason(i);eligible=ismember(n,{'nru905','nru2703','gas_case2'})&&S.sigma(i)<=.02;issued=0;fcd=NaN;truth=NaN;
   if strcmp(n,'gas_case2'),truth=11.9;end
   if eligible
     t=readtable(fullfile(root,'corpus','development',[n '.csv']));
     p=fileread(fullfile(root,'corpus','development',[n '.properties']));
     sc=property(p,'k_md')*property(p,'h_ft');
     if strcmp(n,'gas_case2'),sc=sc/(1424*property(p,'q')*property(p,'temperature_R'));else,sc=sc/(141.2*property(p,'q')*property(p,'B_rb_stb')*property(p,'mu_cp'));end
     x=log10(t.time/t.time(1))+S.logStart(i);y=log10(t.pressure*sc);
     xx=linspace(x(1),x(end),50);
     rng(2312201,'twister');H=explore_gate(M,interp1(x,y,xx),x(1),x(end),S.sigma(i),x',y',[],true,lf,shape,width,ceiling);
     r=H.reason;issued=H.regime;fcd=10^H.fcd;
   end
   fprintf(f,'%.3f,%.2f,%.2f,%.2f,%s,%d,%d,%d,%.10g,%.12g,0,%.10g\n',lf,shape,width,ceiling,S.well{i},eligible,issued,r,fcd,S.rootScore(i),truth);
 end
end;end;end;end
end
function x=property(s,k)
v=regexp(s,['(?m)^' k '=([^\r\n]+)'],'tokens','once');x=str2double(v{1});assert(isfinite(x));
end
