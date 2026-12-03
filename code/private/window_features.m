function [X,d,slope,ends]=window_features(y,lo,hi)
% Build row-wise inputs from 50 observed-span log-pressure samples and endpoints.
% Return features X, the signed Bourdet derivative divided by pressure d,
% the full-window least-squares log-log slope and two half-window slopes.
n=size(y,2); assert(n==50 && all(hi>lo));
u=linspace(0,1,n); p=10.^y;
% Use separated neighbors to avoid a point derivative of amplified gauge noise.
% At the two edges use one-sided differences. Interior weights use log distances.
left=max(1,(1:n)-5); right=min(n,(1:n)+5); a=(1:n)-left; b=right-(1:n);
h=(hi-lo)*log(10)/(n-1);
p1=bsxfun(@rdivide,p-p(:,left),max(1,a));
p2=bsxfun(@rdivide,p(:,right)-p,max(1,b));
d=bsxfun(@rdivide,bsxfun(@times,p1,b./(a+b))+bsxfun(@times,p2,a./(a+b)),h)./p;
d(:,1)=p2(:,1)./h./p(:,1);d(:,end)=p1(:,end)./h./p(:,end);
slope=ols(y,u,hi-lo);
ends=[ols(y(:,1:25),u(1:25),hi-lo) ols(y(:,26:50),u(26:50),hi-lo)];
% Robust summaries supplement the paired raw channels; no per-curve amplitude scaling.
X=[y asinh(d) lo hi slope ends median(d(:,6:45),2) mean(y,2)];
assert(all(isfinite(X(:))));
end
function s=ols(y,u,span)
% Calculate pressure exponent on uniformly spaced log-time coordinates.
v=u-mean(u);s=(y*v')/sum(v.^2)./span;
end