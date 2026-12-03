% =========================================================================
%  fun_trapecio.m  -  MOTOR (no se corre solo: lo llama FGV.m con source)
%  Funciones de seccion trapezoidal/rectangular (geo, Esp, Mom, perfil, ...)
%  Codigo copiado TAL CUAL de FGV_trapezoidal.m (lineas 62-142) (verificado contra los resueltos).
%  Las variables de entrada las arma FGV.m a partir del bloque EDITAR ACA.
% =========================================================================
1;
% ------------------------------ funciones --------------------------------
function [A,B,P,R,yG] = geo(y,b,m)
  % geometria de la seccion trapezoidal para tirante y
  A  = (b + m.*y).*y;
  B  = b + 2*m.*y;
  P  = b + 2.*y.*sqrt(1 + m^2);
  R  = A./P;
  yG = (y/3).*(B + 2*b)./(B + b);      % profundidad del baricentro
end
function E = Esp(y,Q,b,m,g)
  A = geo(y,b,m);  E = y + Q^2./(2*g*A.^2);
end
function M = Mom(y,Q,b,m,g)
  [A,B,P,R,yG] = geo(y,b,m);  M = yG.*A + Q^2./(g*A);
end
function F2 = froude2(y,Q,b,m,g)
  [A,B] = geo(y,b,m);  F2 = Q^2*B./(g*A.^3);
end
function Sf = Sfric(y,Q,b,m,n)
  [A,B,P,R] = geo(y,b,m);  Sf = Q^2*n^2./(A.^2.*R.^(4/3));
end
function yc = tirante_critico(Q,b,m,g)
  yc = fzero(@(y) froude2(y,Q,b,m,g) - 1, [1e-6, 100]);
end
function yn = tirante_normal(Q,b,m,n,S0)
  if S0 <= 0, yn = Inf; return; end     % horizontal o adversa: no hay uniforme
  f  = @(y) Sfric(y,Q,b,m,n) - S0;
  yn = fzero(f, [1e-6, 200]);
end
function y = alterno(E,Q,b,m,g,yc,rama)
  % tirante con energia E en la rama 'sub' (y > yc) o 'sup' (y < yc)
  if E < Esp(yc,Q,b,m,g)*(1 - 1e-12)
    error('E = %.4f es menor que Emin = %.4f: no hay tirante con esa energia', E, Esp(yc,Q,b,m,g));
  end
  f = @(y) Esp(y,Q,b,m,g) - E;
  if strcmp(rama,'sub'), y = fzero(f, [yc, max(E,yc*1.0001)]);
  else                   y = fzero(f, [1e-6, yc]); end
end
function y2 = conjugado(y1,Q,b,m,g,yc)
  % conjugado del resalto (mismo momento, del otro lado de yc)
  M0 = Mom(y1,Q,b,m,g);  f = @(y) Mom(y,Q,b,m,g) - M0;
  if f(yc) >= 0, y2 = yc; return; end     % y1 practicamente critico
  if y1 < yc, y2 = fzero(f, [yc, 200]);
  else        y2 = fzero(f, [1e-6, yc]); end
end
function t = tau(y,Q,b,m,n,g)
  % tension rasante media de fondo (Pa)
  [A,B,P,R] = geo(y,b,m);  t = 1000*g*R.*Sfric(y,Q,b,m,n);
end
function t = nombre_curva(y,yn,yc)
  if isinf(yn)            % S0 <= 0
    if y > yc, t = 'H2/A2'; else t = 'H3/A3'; end
  elseif yn > yc
    if y > yn, t = 'M1'; elseif y > yc, t = 'M2'; else t = 'M3'; end
  else
    if y > yc, t = 'S1'; elseif y > yn, t = 'S2'; else t = 'S3'; end
  end
end
function s = ifelse_str(c,s1,s2)
  if c, s = s1; else s = s2; end
end
function [v,term,dirn] = eventos(y,yc,yobj)
  if isnan(yobj), v = y - yc;            term = 1;     dirn = 0;
  else            v = [y - yc; y - yobj]; term = [1;1]; dirn = [0;0]; end
end
function [x,y,ie] = perfil(y0,x0,x1,Q,b,m,n,S0,g,yc,yobj)
  % integra la ecuacion de FGV  dy/dx = (S0 - Sf)/(1 - Fr^2)  de x0 a x1.
  % Corta si toca yc (o yobj). ie = 1 corto en yc, 2 en yobj, [] llego a x1
  if nargin < 11, yobj = NaN; end
  f   = @(x,y) (S0 - Sfric(y,Q,b,m,n)) ./ (1 - froude2(y,Q,b,m,g));
  ev  = @(x,y) eventos(y,yc,yobj);
  global PERFIL_RAPIDO                             % true solo en barridos (X_RESALTO): 1 pasada, menos fina
  if ~isempty(PERFIL_RAPIDO) && PERFIL_RAPIDO
    opt = odeset('RelTol',1e-6,'AbsTol',1e-8,'Events',ev,'MaxStep',abs(x1-x0)/200);
    w = warning('off','all');
    [x,y,xe,ye,ie] = ode45(f,[x0 x1],y0,opt);
    warning(w);
    if abs(x(end)-x1) < 1e-6, ie = []; end
    return
  end
  opt = odeset('RelTol',1e-8,'AbsTol',1e-10,'Events',ev,'MaxStep',abs(x1-x0)/200);
  w = warning('off','all');                        % ode45 avisa cada vez que corta por evento
  [x,y] = ode45(f,[x0 x1],y0,opt);                 % 1a pasada: hasta donde llega
  xf  = x(end);
  opt = odeset(opt,'MaxStep',max(abs(xf-x0),1e-6)/2000);
  [x,y,xe,ye,ie] = ode45(f,[x0 xf+sign(x1-x0)*1e-9],y0,opt);   % 2a pasada: fina
  warning(w);
  if abs(x(end)-x1) < 1e-6, ie = []; end
end
% -------------------------------------------------------------------------
