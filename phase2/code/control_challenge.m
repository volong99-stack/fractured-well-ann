function control_challenge(root,D,M)
% Challenge the independent FL veto with new noise draws on the same 1200
% controls. Keep parent counts fixed; write old and amended false FCD counts.
ix=D.part==3 & D.g==5;clean=D.y(ix,:);lo=D.lo(ix);hi=D.hi(ix);levels=[.005 .01 .02];
f=fopen(fullfile(root,'results','control_challenge.csv'),'w');
fprintf(f,'sigma,noiseSeed,n,firstFalseF,amendedFalseF,amendedFLcalls,amendedAbstentions\n');
for j=1:3
    seed=2312300+j;rng(seed,'twister');y=clean+levels(j)*randn(size(clean));s=levels(j)*ones(size(lo));
    rng(2312400+j,'twister');a=hybrid_window(M,y,lo,hi,s,[],[],[],false);
    rng(2312400+j,'twister');b=hybrid_window(M,y,lo,hi,s,[],[],[],true);
    fprintf(f,'%.3f,%d,%d,%d,%d,%d,%d\n',levels(j),seed,numel(lo),sum(isfinite(a.fcd)),sum(isfinite(b.fcd)),sum(b.regime==5),sum(b.regime==0));
end
fclose(f);
end