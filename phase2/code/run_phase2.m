function run_phase2(releaseRoot,output)
% Portable Phase 2 reference generator, trainer, examination and independent audit.
% Comparison targets are bound to the regenerated exam by a SHA-256 over its rows.
stage=fullfile(output,'phase2');mkdir(stage);mkdir(fullfile(stage,'results'));mkdir(fullfile(stage,'weights'));mkdir(fullfile(stage,'data'));
copyfile(fullfile(releaseRoot,'phase2','data','reference.mat'),fullfile(stage,'data','reference.mat'));
D=make_windows(stage);M=train_models(stage,D);
frozen=load(fullfile(releaseRoot,'code','private','models.mat'),'M');
for model={'classifier','regressor'}
 for param={'A','B'}
  x=M.(model{1}).(param{1});y=frozen.M.(model{1}).(param{1});
  assert(isequal(size(x),size(y)) && max(abs(x(:)-y(:)))<1e-7,'Rebuilt network weights differ from the shipped model.');
 end
end
a=load(fullfile(stage,'data','reference.mat'),'R');assert(strcmp(bench_binding(D),a.R.binding));
exam(stage,D,M,a.R,false);exam(stage,D,M,a.R,true);control_challenge(stage,D,M);verify_artifacts(stage);
for folder={'','initial_exam'}
 for file={'synthetic_metrics.csv','field_predictions.csv'}
  rel=fullfile(folder{1},file{1});A=readtable(fullfile(stage,'results',rel));B=readtable(fullfile(releaseRoot,'phase2','expected',rel));
  assert(height(A)==height(B)&&width(A)==width(B));names=A.Properties.VariableNames;
  for i=1:numel(names)
   x=A.(names{i});y=B.(names{i});
   if isnumeric(x),assert(isequal(isnan(x),isnan(y)));k=isfinite(x);assert(all(abs(x(k)-y(k))<2e-5*max(1,abs(y(k)))),'Phase 2 mismatch: %s %s',file{1},names{i});else,assert(isequal(x,y));end
  end
 end
end
end
