function M=train_models(root,D)
% Train independent classifier and parameter networks from scratch on fit rows.
% Validation selects epochs; no exam rows or archived weights enter this function.
use=D.part~=3; [x,~,~,~]=window_features(D.obs(use,:),D.lo(use),D.hi(use));
fit=D.part(use)==1;g=D.g(use);f=D.logF(use);th=D.theta(use);
M.mean=mean(x(fit,:),1);M.sd=max(std(x(fit,:),0,1),.025);
x=bsxfun(@rdivide,bsxfun(@minus,x,M.mean),M.sd);
M.pairs=nchoosek(1:5,2); I=size(x,2);
T=zeros(size(x,1),15); mask=ones(size(T));
for j=1:5,T(:,j)=g==j;end
for j=1:10
    pair=M.pairs(j,:);T(:,5+j)=g==pair(1);mask(:,5+j)=ismember(g,pair);
end
[M.classifier,loss1]=learn(x,T,mask,fit,1,2312041,110);
T=[f th th];mask=[g~=5 g==2 g==3]; T(~mask)=0;
for j=1:3
    a=fit & mask(:,j);M.ymean(j)=mean(T(a,j));M.ysd(j)=std(T(a,j));
    T(:,j)=(T(:,j)-M.ymean(j))/M.ysd(j);
end
[M.regressor,loss2]=learn(x,T,mask,fit,2,2312042,100);
M.inputs=I;M.version=version;
save(fullfile(root,'weights','models.mat'),'M','-v7');
fout=fopen(fullfile(root,'results','training.csv'),'w');fprintf(fout,'network,epoch,validation_loss,selected\n');
for j=1:2
    if j==1,loss=loss1;best=M.classifier.epoch;else,loss=loss2;best=M.regressor.epoch;end
    for k=1:numel(loss),fprintf(fout,'%d,%d,%.12g,%d\n',j,k,loss(k),k==best);end
end
fclose(fout);
end
function [best,history]=learn(X,T,K,fit,kind,seed,epochs)
% Fit a tanh-hidden MLP with Adam, using masked output targets where necessary.
rng(seed,'twister');[N,I]=size(X);O=size(T,2);H=56;
A=randn(H,I+1)*sqrt(2/(I+H));A(:,end)=0;B=randn(O,H+1)*sqrt(2/(H+O));B(:,end)=0;
ma=0*A;va=ma;mb=0*B;vb=mb;X=[X ones(N,1)]';T=T';K=K';
tr=find(fit);vaRows=find(~fit);step=0;record=inf;history=zeros(epochs,1);
for e=1:epochs
    shuffled=tr(randperm(numel(tr)));lr=.0025;
    if e>55,lr=.0009;end;if e>85,lr=.00035;end
    for start=1:240:numel(shuffled)
        ix=shuffled(start:min(start+239,numel(tr)));V=X(:,ix);
        h=tanh(A*V); hb=[h;ones(1,numel(ix))];z=B*hb;
        [~,err]=criterion(z,T(:,ix),K(:,ix),kind);
        gb=err*hb';ga=((B(:,1:H)'*err).*(1-h.^2))*V';
        step=step+1;[A,ma,va]=adam(A,ma,va,ga,lr,step);[B,mb,vb]=adam(B,mb,vb,gb,lr,step);
    end
    h=tanh(A*X(:,vaRows));z=B*[h;ones(1,numel(vaRows))];
    history(e)=criterion(z,T(:,vaRows),K(:,vaRows),kind);
    if history(e)<record
        record=history(e);best=struct('A',A,'B',B,'epoch',e,'seed',seed);
    end
    if mod(e,25)==0,fprintf('Network %d epoch %d, validation %.7f\n',kind,e,history(e));end
end
end
function [loss,d]=criterion(z,t,k,kind)
% Return average loss and output gradient for softmax/pair logits or regression.
n=size(z,2);
if kind==1
    a=exp(bsxfun(@minus,z(1:5,:),max(z(1:5,:),[],1)));p=bsxfun(@rdivide,a,sum(a,1));
    q=1./(1+exp(-z(6:end,:)));b=t(6:end,:);m=k(6:end,:);
    ll=sum(sum(t(1:5,:).*log(max(p,realmin))));
    pp=sum(sum(m.*(b.*log(max(q,realmin))+(1-b).*log(max(1-q,realmin)))));
    loss=-(ll+.25*pp)/n;d=[p-t(1:5,:);.25*m.*(q-b)]/n;
else
    e=(z-t).*k;loss=sum(e(:).^2)/n;d=2*e/n;
end
end
function [w,m,v]=adam(w,m,v,g,lr,t)
% Apply one bias-corrected Adam update to a weight matrix.
m=.9*m+.1*g;v=.999*v+.001*g.^2;w=w-lr*(m/(1-.9^t))./(sqrt(v/(1-.999^t))+1e-8);
end