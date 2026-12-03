function outputFolder=verify_release
% Verify this exact release and regenerate the published results in a temporary tree.
root=fileparts(mfilename('fullpath'));savedPath=path;oldRng=rng;reset=onCleanup(@() restoreState(savedPath,oldRng)); %#ok<NASGU>
checkManifest(root);outputFolder=tempname;mkdir(outputFolder);
fprintf('Verification outputs: %s\n',outputFolder);
addpath(fullfile(root,'code'));addpath(fullfile(root,'phase2','code'));
verify_cases(root,fullfile(outputFolder,'examples'));
for ss={'development','prospective'}
 s=ss{1};dest=fullfile(outputFolder,s);
 score_records(root,s,dest);
 checkPredictionRows(fullfile(root,'results',s,[s '_predictions.csv']),fullfile(dest,[s '_predictions.csv']));
end
audit_field(root,outputFolder);
development_grid(root,outputFolder);
assert(strcmpi(digest(fullfile(outputFolder,'grid_by_well.csv')),digest(fullfile(root,'results','development','grid_by_well.csv')))||sameGrid(root,outputFolder));
verify_historical(root,outputFolder);
run_phase2(root,outputFolder);
fprintf('PASS. 7 nominated / 6 eligible / 1 issued; regime 0/1, FCD 1/1, jointly correct 0/1.\n');
fprintf('The synthetic, historical and field checks are complete. Outputs: %s\n',outputFolder);
end
function restoreState(p,r)
path(p);rng(r);
end
function ok=sameGrid(root,d)
a=readtable(fullfile(root,'results','development','grid_by_well.csv'));b=readtable(fullfile(d,'grid_by_well.csv'));ok=isequaln(a,b);
end
function checkPredictionRows(a,b)
A=readtable(a);B=readtable(b);assert(isequal(A.record,B.record)&&isequal(A.well,B.well)&&isequal(A.issued,B.issued)&&isequal(A.reason,B.reason)&&isequal(A.gateOutcome,B.gateOutcome));
for fields={'n','sigma','screenSigma','root','candidate','rootScore','fcd','combination','logStart','logStop','residualDex','slope','derivativeRatio'}
 n=fields{1};x=A.(n);y=B.(n);assert(isequal(isnan(x),isnan(y)));idx=isfinite(x);assert(all(abs(x(idx)-y(idx))<2e-6*max(1,abs(x(idx)))));
end
end
function checkManifest(root)
file=fullfile(root,'SHA256SUMS.txt');txt=regexp(strtrim(fileread(file)),'\r?\n','split');listed=cell(numel(txt),1);
for i=1:numel(txt)
 t=regexp(txt{i},'^([0-9a-f]{64})  (.+)$','tokens','once');assert(~isempty(t));listed{i}=t{2};f=fullfile(root,strrep(t{2},'/',filesep));
 assert(exist(f,'file')==2 && strcmp(digest(f),t{1}),'Hash mismatch: %s',t{2});
end
actual=walk(root,'');assert(isequal(sort(actual(:)),sort([listed;{'SHA256SUMS.txt'}])),'Checkout file inventory differs from the manifest.');
end
function entries=walk(root,part)
entries={};a=dir(fullfile(root,part));for j=1:numel(a)
 n=a(j).name;if any(strcmp(n,{'.','..','.git'})),continue;end
 if isempty(part),rel=n;else,rel=[part '/' n];end
 if a(j).isdir,entries=[entries;walk(root,rel)];else,entries{end+1,1}=rel;end %#ok<AGROW>
end
end
function h=digest(p)
f=fopen(p,'rb');assert(f>=0);guard=onCleanup(@() fclose(f));md=java.security.MessageDigest.getInstance('SHA-256'); %#ok<NASGU>
while true,v=fread(f,1048576,'*uint8');if isempty(v),break;end;md.update(typecast(v,'int8'));end
h=lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end
