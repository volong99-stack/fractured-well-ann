function lp = response(group,x,u)
% Return log10 dimensionless pressure at log10 times x for a model parameter u.
% u is log10 FCD for BL/PR, log10(sqrt(NFD)/FCD) for EL, or
% log10(CDF^2/FCD) for storage. Each row is a curve; FL ignores u.
switch group
    case 1
        lp=bsxfun(@minus,log10(pi/(sqrt(2)*gamma(1.25)))+.25*x,.5*u);
    case 2
        lp=bsxfun(@plus,log10(pi/4)+2*x,u);
    case 3
        lp=lookup(bsxfun(@minus,x,2*u/3),3);
    case 4
        lp=bsxfun(@minus,lookup(bsxfun(@plus,x,2*u),4),u);
    case 5
        lp=log10(sqrt(pi))+.5*x;
    otherwise
        error('Unknown regime.');
end
end
function y=lookup(x,g)
% Interpolate universal unit-parameter Stehfest curves on a uniform log grid.
% The scaling identities avoid repeatedly inverting the same Laplace transform.
persistent storage radial grid
if isempty(grid)
    grid=-24:.003:24;
    a=log(2)./10.^grid; storage=zeros(size(a)); radial=storage;
    for i=1:18
        v=0;
        for j=ceil(i/2):min(i,9)
            v=v+exp(9*log(j)+gammaln(2*j+1)-gammaln(10-j)-gammaln(j+1)-gammaln(j)-gammaln(i-j+1)-gammaln(2*j-i+1));
        end
        v=(-1)^(i+9)*v; z=i*a;
        storage=storage+v*pi./(sqrt(2)*z.^1.25+pi*z.^2);
        h=2*sqrt(2)*z.^.25;
        series=expm1(-1001*h)./expm1(-h);
        radial=radial+v*pi*(2*series-1)./(2*z.^1.25);
    end
    assert(all(storage.*a>0) && all(radial.*a>0));
    storage=log10(storage.*a); radial=log10(radial.*a);
end
assert(all(x(:)>=grid(1) & x(:)<grid(end)));
if g==3, table=storage; else table=radial; end
v=(x-grid(1))/.003; k=floor(v); frac=v-k;
a=reshape(table(k+1),size(x)); b=reshape(table(k+2),size(x));
y=a+(b-a).*frac;
end