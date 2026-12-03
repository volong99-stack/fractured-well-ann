function verify_historical(root,destination)
% Direct forward pass of the historical 2015 sigmoid BPNNs and frozen Phase 1 noise replay.
p=fullfile(root,'history');a=load(fullfile(p,'comparison2015.mat'),'H');H=a.H;
r=forward(H.net7,H.poolX,H.poolY);assert(max(abs(r-[.10028565,.89970915]))<1e-7);
[x,y]=normal(H.fl,-2,7,-2,5);r=forward(H.net7,x,y);assert(all(all(abs(bsxfun(@minus,r,[.29525514,.70235972]))<1e-7)));
el=[.6346 .0573 .4417 .1063 .0934;.6231 .0599 .4355 .1117 .0935;.6335 .0571 .4454 .1048 .0936;.6454 .0531 .4636 .0975 .0934;.6393 .0558 .4488 .1019 .0935];
bl=[.1111 .3282 .0946 .2102 .5629;.0950 .3833 .1534 .1970 .3916;.1154 .3217 .0966 .2102 .5517;.1049 .3545 .1314 .2023 .4431;.1161 .3244 .1073 .2085 .5121];
[x,y]=normal(H.el,-1,6,-5,8);assert(isequal(round(forward(H.net1,x,y)*10000)/10000,el));
[x,y]=normal(H.bl,-1,6,-2,8);assert(isequal(round(forward(H.net1,x,y)*10000)/10000,bl));
addpath(p);noise_replay(p,destination);
actual=fileread(fullfile(destination,'noise_results.log'));lines=regexp(strtrim(fileread(fullfile(p,'expected_overall.txt'))),'\r?\n','split');
for k=1:numel(lines),assert(~isempty(strfind(actual,lines{k})),'Historical noise summary mismatch.');end
end
function [x,y]=normal(s,xt,xc,yt,yc)
x=.1+.8*(log10(s.t1)-xt)/xc;y=.1+.8*(log10(s.stehv1)-yt)/yc;y(y<.1)=.99;y(y>.9)=.01;
end
function z=forward(n,x,y)
v=ones(n.I+1,size(x,2));v(1:2:n.I,:)=x;v(2:2:n.I,:)=y;
h=1./(1+exp(-squeeze(n.Wts(1,1:n.HN,1:n.I+1))*v));
z=(1./(1+exp(-squeeze(n.Wts(2,1:n.O,1:n.HN+1))*[h;ones(1,size(h,2))])))';
end
