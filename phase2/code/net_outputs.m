function [call,raw,seed,probs]=net_outputs(M,X)
% Apply fresh weights to a feature matrix. Return thresholded cascade labels,
% root winners, three parameter seeds and the five root likelihood scores.
V=bsxfun(@rdivide,bsxfun(@minus,X,M.mean),M.sd);V=[V ones(size(V,1),1)]';
z=pass(M.classifier,V); a=exp(bsxfun(@minus,z(:,1:5),max(z(:,1:5),[],2)));
probs=bsxfun(@rdivide,a,sum(a,2));[strength,raw]=max(probs,[],2);
call=zeros(size(raw));direct=strength>.8 & sum(probs>=.2,2)==1;call(direct)=raw(direct);
% A two-class specialist may decide only when the root has exactly its two candidates.
for j=1:10
    p=M.pairs(j,:);a=sum(probs>=.2,2)==2 & probs(:,p(1))>.2 & probs(:,p(2))>.2;
    h=1./(1+exp(-z(:,5+j)));
    call(a & h>.8)=p(1);call(a & h<.2)=p(2);
end
seed=bsxfun(@plus,bsxfun(@times,pass(M.regressor,V),M.ysd),M.ymean);
end
function z=pass(net,V)
% Return untransformed output logits from one saved feedforward network.
h=tanh(net.A*V);z=(net.B*[h;ones(1,size(h,2))])';
end