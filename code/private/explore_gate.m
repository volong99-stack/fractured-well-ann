function H=explore_gate(M,y,lo,hi,sigma,xnative,ynative,partner,flVeto,lossFloor,shape,minWidth,noiseLimit)
% Classify rows and fit only quantities supported by regime, physics and noise.
% Optional independent partner converts an accepted combination into conditional
% FCD. Field arrays use original observations for fitting. Empty means no partner.
if nargin<8 || isempty(partner),partner=nan(size(lo));end
if nargin<9,flVeto=true;end
[X,d,s,e]=window_features(y,lo,hi);[route,raw,seeds,prob]=net_outputs(M,X);
N=numel(lo);H=struct('root',raw,'candidate',route,'regime',zeros(N,1),'reason',ones(N,1),...
    'seed',seeds(:,1),'theta',nan(N,1),'fcd',nan(N,1),'resid',nan(N,1),'sense',nan(N,1),...
    'slope',s,'dmedian',median(d(:,6:45),2),'confidence',max(prob,[],2),'conditional',nan(N,1));
H.reason(~isfinite(sigma)|sigma>noiseLimit)=2;
H.reason(hi-lo<minWidth-1e-10 | hi-lo>6+1e-10 | lo< -6-1e-10 | hi>5+1e-10)=3;
valid=isfinite(sigma)&sigma<=noiseLimit & hi-lo>=minWidth-1e-10 & hi-lo<=6+1e-10 & lo>=-6-1e-10 & hi<=5+1e-10;
if isempty(xnative),xnative=bsxfun(@plus,lo,(hi-lo)*linspace(0,1,50));ynative=y;end
for g=1:5
    ids=find(valid & route==g);if isempty(ids),continue;end
    Xn=xnative(ids,:);Yn=ynative(ids,:);sig=sigma(ids);L=lo(ids);U=hi(ids);
    % Check pressure slope and the interior Bourdet response before release.
    md=H.dmedian(ids);sl=s(ids); allow=shape*max(.075,3*sig./max(.25,U-L));
    physical=isfinite(md) & md>-.05;
    if g==1,physical=physical & abs(sl-.25)<=allow & abs(md-.25)<=max(.10,1.5*allow) & all(abs(e(ids,:)-.25)<=repmat(2*allow,1,2),2);end
    if g==2,physical=physical & abs(sl-2)<=max(.18,2*allow);end
    if g==3,physical=physical & sl>=.25-allow & sl<=1+allow;end
    if g==4,physical=physical & sl>=-.02 & sl<=.60;end
    if g==5,physical=physical & abs(sl-.5)<=max(.10,allow);end
    H.reason(ids)=4;
    ids=ids(physical);if isempty(ids),continue;end
    Xn=Xn(physical,:);Yn=Yn(physical,:);sig=sig(physical);L=L(physical);U=U(physical);
    if g==5
        best=zeros(size(ids));loss=mean(abs(response(5,Xn,best)-Yn),2);sense=nan(size(ids));bound=false(size(ids));
    else
        head=1;if g==2,head=2;elseif g==3,head=3;end
        [best,loss,sense,bound]=ga_lav(g,Xn,Yn,seeds(ids,head));
    end
    H.resid(ids)=loss;H.sense(ids)=sense;
    xg=bsxfun(@plus,L,(U-L)*linspace(0,1,50));yp=response(g,xg,best);
    [~,dd,~,ep]=window_features(yp,L,U);
    dome=abs(median(dd(:,6:45),2)-H.dmedian(ids));
    criteria=loss<=max(lossFloor,2.5*sig) & dome<=shape*max(.10,4*sig./(U-L)) & ...
        all(abs(ep-e(ids,:))<=repmat(shape*max(.13,6*sig./(U-L)),1,2),2);
    H.reason(ids)=5;H.reason(ids(criteria & bound))=6;
    weak=sense<max(.004,1.5*sig);if g==5,weak(:)=false;end
    H.reason(ids(criteria & ~bound & weak))=7;
    take=criteria & ~bound & ~weak;
    % If FL explains these observations under the SAME existing residual and
    % derivative tolerances, the curve cannot justify a conductivity estimate.
    % This invariant is independent of neural confidence and the published target.
    if flVeto && g~=5 && any(take)
        flgrid=response(5,xg,zeros(size(ids)));
        [~,fd,~,fe]=window_features(flgrid,L,U);
        ok=abs(s(ids)-.5)<=max(.10,shape*max(.075,3*sig./(U-L))) & H.dmedian(ids)>-.05;
        ok=ok & mean(abs(response(5,Xn,zeros(size(ids)))-Yn),2)<=max(lossFloor,2.5*sig);
        ok=ok & abs(median(fd(:,6:45),2)-H.dmedian(ids))<=shape*max(.10,4*sig./(U-L));
        ok=ok & all(abs(fe-e(ids,:))<=repmat(shape*max(.13,6*sig./(U-L)),1,2),2);
        H.reason(ids(take & ok))=8;take=take & ~ok;
    end
    rr=ids(take);
    H.regime(rr)=g;H.reason(rr)=0;
    if g==5,continue;end
    H.theta(rr)=best(take);
    if g==1 || g==4,H.fcd(rr)=best(take);end
    known=isfinite(partner(rr)) & partner(rr)>0;rp=rr(known);
    if g==2,H.conditional(rp)=.5*log10(partner(rp))-H.theta(rp);end
    if g==3,H.conditional(rp)=2*log10(partner(rp))-H.theta(rp);end
end
end