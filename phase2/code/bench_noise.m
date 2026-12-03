function y=bench_noise(clean,k)
% Apply the fixed independent log-pressure noise realization for exam rung k.
% Rungs 1 to 4 are clean, .005, .01 and .02. Clean is bitwise unchanged.
if k==1,y=clean;return;end
levels=[0 .005 .01 .02]; rng(2312049+k,'twister');y=clean+levels(k)*randn(size(clean));
end