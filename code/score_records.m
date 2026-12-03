function score_records(root,stage,dest)
% Call the same public file-plus-properties entry point for each registered record.
if ~exist(dest,'dir'),mkdir(dest);end
T=readtable(fullfile(root,'corpus',[stage '_index.csv']),'ReadVariableNames',true);
fid=fopen(fullfile(dest,[stage '_predictions.csv']),'w');assert(fid>=0);
closeFile=onCleanup(@() fclose(fid)); %#ok<NASGU>
fprintf(fid,'record,well,part,n,sigma,screenSigma,root,candidate,issued,reason,rootScore,fcd,combination,logStart,logStop,residualDex,slope,derivativeRatio,gateOutcome\n');
for i=1:height(T)
 n=T.record{i};d=fullfile(root,'corpus',T.folder{i});z=fcd_run(fullfile(d,[n '.csv']),fullfile(d,[n '.properties']),fullfile(dest,[n '.png']));
 a=z(1);
 fprintf(fid,'%s,%s,%s,%d,%.15g,%.15g,%d,%d,%d,%d,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%s\n',n,T.well{i},T.part{i},a.n,a.sigma,a.screenSigma,a.root,a.candidate,a.regime,a.reason,a.rootScore,a.fcd,a.combination,a.logStart,a.logStop,a.residualDex,a.slope,a.derivativeRatio,a.verdict);
end
end
