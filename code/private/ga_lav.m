function [best,loss,sense,bound]=ga_lav(g,x,y,seed)
% Estimate one identifiable log parameter per row by a seeded real-coded GA.
% x and y contain native log-time and log-pressure observations. Each row
% has its own population and objective; uncertainty gates use the fit sensitivity.
limits=[-3 log10(500);-6 6;-4 12;-3 log10(500)];lo=limits(g,1);hi=limits(g,2);
N=size(y,1);P=14; range=hi-lo;
pop=bsxfun(@plus,zeros(N,1),linspace(lo,hi,P));pop(:,2)=min(hi,max(lo,seed));
for it=1:8
    scores=zeros(N,P);
    for j=1:P,scores(:,j)=objective(g,x,y,pop(:,j));end
    [~,rank]=sort(scores,2); row=(1:N)'; elite=zeros(N,4);
    for j=1:4,elite(:,j)=pop(row+(rank(:,j)-1)*N);end
    next=pop;next(:,1:4)=elite;
    for j=5:P
        a=elite(row+(randi(4,N,1)-1)*N);b=elite(row+(randi(4,N,1)-1)*N);
        w=rand(N,1); mutation=(rand(N,1)<.55).*randn(N,1)*range*(.16/it);
        next(:,j)=min(hi,max(lo,w.*a+(1-w).*b+mutation));
    end
    if it<8,pop=next;end
end
best=elite(:,1);loss=objective(g,x,y,best);
% The GA supplies a basin. A bounded golden-section pass resolves the LAV minimum.
a=max(lo,best-range/8);b=min(hi,best+range/8);r=(sqrt(5)-1)/2;
for j=1:27
    l=b-r*(b-a);h=a+r*(b-a);left=objective(g,x,y,l)<=objective(g,x,y,h);
    b(left)=h(left);a(~left)=l(~left);
end
mid=(a+b)/2;v=objective(g,x,y,mid);win=v<loss;best(win)=mid(win);loss(win)=v(win);
bound=(best-lo<.0001)|(hi-best<.0001);
base=response(g,x,best);down=response(g,x,max(lo,best-log10(2)));up=response(g,x,min(hi,best+log10(2)));
sense=max(mean(abs(up-base),2),mean(abs(down-base),2));
end
function e=objective(g,x,y,theta)
% Return mean absolute log-pressure error, weighting native observations equally.
e=mean(abs(response(g,x,theta)-y),2);
end