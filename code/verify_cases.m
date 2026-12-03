function verify_cases(root,dest)
% Replay two end-user examples and independent, preexisting Phase 2 references.
if nargin<1,root=fileparts(fileparts(mfilename('fullpath')));end
if nargin<2,dest=tempname;end
if ~exist(dest,'dir'),mkdir(dest);end
a=fcd_run(fullfile(root,'examples','well_a.csv'),fullfile(root,'examples','well_a.properties'),fullfile(dest,'well_a.png'));
c=fcd_run(fullfile(root,'examples','well_c.csv'),fullfile(root,'examples','well_c.properties'),fullfile(dest,'well_c.png'));
assert(isequal([a(2:4).reason],[2 1 5]) && a(1).reason==2 && a(2).sigma>.02);
assert(isequal([c([1 end]).reason],[5 3]));
expectedFile=fullfile(root,'examples','expected','cases.csv');
if exist(expectedFile,'file')
 T=readtable(expectedFile);ordered=[a(:);c(:)];assert(height(T)==numel(ordered));
 for j=1:height(T)
  v=ordered(j);assert(strcmp(v.window,T.window{j})&&v.n==T.n(j)&&v.reason==T.reason(j)&&v.regime==T.issued(j)&&v.candidate==T.candidate(j)&&v.root==T.root(j));
  assert(abs(v.sigma-T.sigma(j))<1e-9&&abs(v.screenSigma-T.screenSigma(j))<1e-9);
  assert((isnan(v.rootScore)&&isnan(T.rootScore(j)))||abs(v.rootScore-T.rootScore(j))<1e-7);
 end
end
arch=readtable(fullfile(root,'corpus','design','archived_expected.csv'));
names={'cinco_well_a_bilinear','cinco_well_a_transition','cinco_well_c','cinco_well_c_late_semilog','lee_gringarten'};
for i=1:numel(names)
 n=names{i};r=fcd_run(fullfile(root,'corpus','design',[n '.csv']),fullfile(root,'corpus','design',[n '.properties']),fullfile(dest,[n '.png']));
 assert(r.regime==arch.newClass(i)&&r.root==arch.newRoot(i)&&r.candidate==arch.candidate(i)&&r.reason==arch.reason(i));
 assert(abs(r.sigma-arch.sigma(i))<1e-9 && abs(r.rootScore-arch.rootScore(i))<1e-7);
end
% A physical-input file with incomplete oil properties must identify every omission.
v=struct('mode','oil_delta','layout','partial','scope','single_vertical','time_basis','elapsed_hours');
try,fcd_run(fullfile(root,'examples','template.csv'),v,fullfile(dest,'missing.png'));error('Missing input was accepted.');
catch e
 assert(strcmp(e.identifier,'FCD:MissingProperties')); keys={'k_md','h_ft','q','B_rb_stb','mu_cp','phi','ct_psi','rw_ft','xf_ft','time_constant'};
 for j=1:numel(keys),assert(~isempty(strfind(e.message,keys{j})));end
end
fprintf('PASS: full A/C, five frozen field windows, noise refusal, all missing-field names.\n');
end
