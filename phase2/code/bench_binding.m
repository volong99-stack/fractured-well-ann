function h=bench_binding(D)
% Bind the portable legacy baseline to exact regenerated fresh exam rows.
% Hash little-endian native double arrays in the listed order, column-major.
md=java.security.MessageDigest.getInstance('SHA-256');ix=D.part==3;
fields={'uid','g','band','lo','hi','parent','logF','partner','theta','y'};
for k=1:numel(fields)
    a=D.(fields{k});a=double(a(ix,:));md.update(typecast(a(:),'int8'));
end
h=lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end