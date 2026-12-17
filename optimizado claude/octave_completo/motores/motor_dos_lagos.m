% =========================================================================
%  motor_dos_lagos.m  -  MOTOR (no se corre solo: lo llama FGV.m con source)
%  Canal entre DOS LAGOS (Q incognita)
%  Codigo copiado TAL CUAL de FGV_dos_lagos.m (lineas 57-348) (verificado contra los resueltos).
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
  yn = fzero(@(y) Sfric(y,Q,b,m,n) - S0, [1e-6, 200]);
end
function y = alterno(E,Q,b,m,g,yc,rama)
  % tirante con energia E en la rama 'sub' (y > yc) o 'sup' (y < yc)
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
function [v,term,dirn] = eventos(y,yc)
  v = y - yc;  term = 1;  dirn = 0;
end
function [x,y,ie] = perfil(y0,x0,x1,Q,b,m,n,S0,g,yc)
  % integra  dy/dx = (S0 - Sf)/(1 - Fr^2)  de x0 a x1; corta si toca yc.
  % ie = 1 corto en yc, [] llego a x1
  f   = @(x,y) (S0 - Sfric(y,Q,b,m,n)) ./ (1 - froude2(y,Q,b,m,g));
  ev  = @(x,y) eventos(y,yc);
  opt = odeset('RelTol',1e-8,'AbsTol',1e-10,'Events',ev,'MaxStep',abs(x1-x0)/200);
  w = warning('off','all');
  [x,y] = ode45(f,[x0 x1],y0,opt);                 % 1a pasada: hasta donde llega
  xf  = x(end);
  opt = odeset(opt,'MaxStep',max(abs(xf-x0),1e-6)/2000);
  [x,y,xe,ye,ie] = ode45(f,[x0 xf+sign(x1-x0)*1e-9],y0,opt);   % 2a pasada: fina
  warning(w);
  if abs(x(end)-x1) < 1e-6, ie = []; end
end
function [x,y,llega] = rama_sub(Q,hLB,L,b,m,n,S0,g)
  % rama subcritica desde la salida (x = L, y = max(hLB, yc)) hacia la entrada.
  % llega = true si llega a x = 0 sin tocar yc. x queda ORDENADO creciente.
  yc = tirante_critico(Q,b,m,g);
  [x,y,ie] = perfil(max(hLB, yc*1.0005), L, 0, Q,b,m,n,S0,g,yc);
  llega = isempty(ie);
  [x,k] = sort(x);  y = y(k);
end
function r = residuo(Q,hLA,hLB,L,b,m,n,S0,g)
  % E(y en la entrada) - hLA  para un Q de prueba (shooting)
  [x,y,llega] = rama_sub(Q,hLB,L,b,m,n,S0,g);
  if llega, r = Esp(y(1),Q,b,m,g) - hLA;
  else      r = Esp(tirante_critico(Q,b,m,g),Q,b,m,g) - hLA; end   % la rama no llega: entrada critica
end
function Qm = caudal_entrada_critica(hLA,b,m,g)
  % Q con la entrada critica: E(yc(Q)) = hLA  (el maximo que puede pasar)
  f  = @(Q) Esp(tirante_critico(Q,b,m,g),Q,b,m,g) - hLA;
  Qh = 1;  while f(Qh) < 0, Qh = 2*Qh; end
  Qm = fzero(f, [1e-6, Qh]);
end
function T = tramos_positivos(x,v)
  % intervalos [x_ini x_fin] donde v > 0 (con interpolacion en los bordes)
  T = zeros(0,2);  N = numel(x);  i = 1;
  while i <= N
    if v(i) > 0
      j = i;  while j < N && v(j+1) > 0, j = j + 1; end
      xa = x(i);  if i > 1, xa = x(i-1) + v(i-1)/(v(i-1)-v(i))*(x(i)-x(i-1)); end
      xb = x(j);  if j < N, xb = x(j) + v(j)/(v(j)-v(j+1))*(x(j+1)-x(j)); end
      T(end+1,:) = [xa xb];
      i = j + 1;
    else
      i = i + 1;
    end
  end
end
% -------------------------------------------------------------------------


%% ============================== CALCULO =================================
if isempty(hLB), hLB = -Inf; end
gam  = 1000*g;
Qmax = caudal_entrada_critica(hLA,b,m,g);
esM  = ~isinf(tirante_normal(Qmax,b,m,n,S0)) && tirante_normal(Qmax,b,m,n,S0) > tirante_critico(Qmax,b,m,g);
esH  = S0 <= 0;
res  = @(Q) residuo(Q,hLA,hLB,L,b,m,n,S0,g);
Qlo  = 1e-4*Qmax;
if res(Qlo) > 0
  error('El lago B esta igual o mas alto que el A (hLB - S0*L >= hLA): no hay flujo de A hacia B.');
end

ahogada = false;  hay_resalto = false;  xr = NaN;  yr1 = NaN;  yr2 = NaN;
hL2min = NaN;  hL2max = NaN;  Qcrit = NaN;  Qunif = NaN;
if esM || esH
  % canal M (o H): todo subcritico, Q por shooting
  Q = fzero(res, [Qlo, Qmax]);
  control = 'canal M: Q por shooting (E en la entrada = hLA)';
  Qcrit = fzero(@(Q) residuo(Q,hLA,-Inf,L,b,m,n,S0,g), [Qlo, Qmax]);   % salida critica
  if ~esH
    Qunif = fzero(@(Q) Esp(tirante_normal(Q,b,m,n,S0),Q,b,m,g) - hLA, [Qlo, Qmax]);
  end
else
  % canal S: la entrada es critica (Q = Qmax) salvo que el lago B la ahogue
  ycM = tirante_critico(Qmax,b,m,g);
  [xs0,ys0] = perfil(ycM*(1-1e-3), 0, L, Qmax,b,m,n,S0,g,ycM);
  hL2min = conjugado(ys0(end),Qmax,b,m,g,ycM);              % resalto justo en la salida
  [xs0,ys0] = perfil(ycM*(1+1e-3), 0, L, Qmax,b,m,n,S0,g,ycM);
  hL2max = ys0(end);                                        % resalto justo en la entrada
  if hLB > hL2max
    ahogada = true;
    Q = fzero(res, [Qlo, Qmax]);
    control = 'canal S AHOGADO por el lago B: Q por shooting';
  else
    Q = Qmax;
    control = 'canal S: entrada CRITICA, E(yc) = hLA';
  end
end

yc = tirante_critico(Q,b,m,g);
yn = tirante_normal(Q,b,m,n,S0);
if isinf(yn),   tipo = 'H/A (sin flujo uniforme)';
elseif yn > yc, tipo = 'M (pendiente suave)';
else            tipo = 'S (pendiente fuerte)'; end

if esM || esH || ahogada
  [xp,yp] = rama_sub(Q,hLB,L,b,m,n,S0,g);
  curva = nombre_curva(mean(yp),yn,yc);
else
  % supercritica desde la entrada critica
  [xsup,ysup] = perfil(yc*(1-1e-3), 0, L, Q,b,m,n,S0,g,yc);
  ysup(1) = yc;  xp = xsup;  yp = ysup;  curva = nombre_curva(mean(ysup),yn,yc);
  if hLB > hL2min
    [xsub,ysub] = rama_sub(Q,hLB,L,b,m,n,S0,g);
    ok  = xsup >= xsub(1) & xsup <= xsub(end);
    xs  = xsup(ok);  ys = ysup(ok);
    gf  = zeros(size(xs));
    for i = 1:numel(xs), gf(i) = conjugado(ys(i),Q,b,m,g,yc) - interp1(xsub,ysub,xs(i)); end
    k = find(gf <= 0, 1);
    if ~isempty(k) && k > 1
      t   = gf(k-1)/(gf(k-1) - gf(k));
      xr  = xs(k-1) + t*(xs(k) - xs(k-1));
      yr1 = interp1(xsup,ysup,xr);
      yr2 = conjugado(yr1,Q,b,m,g,yc);
      hay_resalto = true;
      kb  = xsub > xr;
      xp  = [xsup(xsup <= xr); xr; xr; xsub(kb)];
      yp  = [ysup(xsup <= xr); yr1; yr2; ysub(kb)];
      curva = sprintf('%s + resalto + %s', nombre_curva(yr1,yn,yc), nombre_curva(yr2,yn,yc));
    end
  end
end
y0 = yp(1);
yL = yp(end);

% hasta donde el tirante esta en yn (canal M largo)
x_unif = NaN;
if ~isinf(yn) && (esM || esH)
  k = find(abs(yp - yn)/yn > TOL_YN, 1);
  if isempty(k), x_unif = L; elseif k > 1, x_unif = xp(k); end
end

% erosion
if ~isempty(TAU_MAX)
  tp = tau(yp,Q,b,m,n,g);
  Tr = tramos_positivos(xp, tp - TAU_MAX);
end


%% ========================== RESULTADOS A ENTREGAR ========================
printf('\n==================== RESULTADOS A ENTREGAR ====================\n');
printf(' Datos: L=%.1f m  b=%.3f m  m=%.2f  S0=%.5f  n=%.4f  g=%.2f\n', L,b,m,S0,n,g);
printf('        hLA=%.3f m (x=0)   hLB=', hLA);
if isinf(hLB), printf('libre (x=L)\n'); else printf('%.3f m (x=L)\n', hLB); end
printf('---------------------------------------------------------------\n');
printf(' Q MAXIMO posible (entrada critica, E(yc)=hLA) = %.4f m3/s\n', Qmax);
printf(' Control: %s\n', control);
printf('---------------------------------------------------------------\n');
printf(' CAUDAL  Q = %.4f m3/s\n', Q);
printf(' yc = %.4f m    yn = %.4f m    canal tipo %s\n', yc, yn, tipo);
printf(' Entrada x=0 : y0 = %.4f m   E0 = %.4f m  (= hLA)\n', y0, Esp(y0,Q,b,m,g));
printf(' Salida  x=L : yL = %.4f m', yL);
if hLB <= yc*1.0005 && (esM || esH), printf('  (= yc: salida critica, hLB no controla)'); end
printf('\n Curva: %s\n', curva);
if hay_resalto
  printf(' RESALTO a x = %.2f m de la entrada:  %.4f -> %.4f m\n', xr, yr1, yr2);
  printf(' Potencia disipada en el resalto = %.2f kW\n', gam*Q*(Esp(yr1,Q,b,m,g) - Esp(yr2,Q,b,m,g))/1000);
end
if ~isnan(x_unif)
  if x_unif >= L, printf(' y ~ yn (+-%.0f%%) en todo el canal\n', 100*TOL_YN);
  else printf(' y ~ yn (+-%.0f%%) desde la entrada hasta x = %.1f m\n', 100*TOL_YN, x_unif); end
end
printf('---------------------------------------------------------------\n');
if esM || esH
  printf(' Con salida CRITICA (lago B bajo): Q = %.4f m3/s, yc = %.4f m\n', Qcrit, tirante_critico(Qcrit,b,m,g));
  printf('   -> Q NO depende de hLB mientras hLB <= %.4f m\n', tirante_critico(Qcrit,b,m,g));
  if ~isnan(Qunif)
    printf(' Canal MUY LARGO (y0 -> yn, E(yn)=hLA): Q -> %.4f m3/s\n', Qunif);
  end
else
  printf(' Q = Qmax (no depende de hLB) mientras hLB <= hL2max = %.4f m\n', hL2max);
  printf(' RESALTO dentro del canal si  hL2min = %.4f  <  hLB  <  hL2max = %.4f m\n', hL2min, hL2max);
  printf('   (hLB < hL2min: el flujo sale supercritico, resalto fuera del canal)\n');
  if ahogada, printf('   hLB > hL2max -> la entrada se ahoga y Q baja a %.4f m3/s\n', Q); end
end
if ~isempty(TAU_MAX)
  printf('---------------------------------------------------------------\n');
  printf(' EROSION (tau > %.2f Pa):  tau entrada = %.2f Pa,  tau salida = %.2f Pa\n', ...
         TAU_MAX, tau(y0,Q,b,m,n,g), tau(yL,Q,b,m,n,g));
  if isempty(Tr), printf('   no erosiona en ningun tramo\n'); end
  for i = 1:rows(Tr)
    printf('   erosiona de x = %.1f a x = %.1f m  (%.1f m;  a %.1f m de la salida)\n', ...
           Tr(i,1), Tr(i,2), Tr(i,2)-Tr(i,1), L - Tr(i,1));
  end
  printf('   tirante con tau = TAU_MAX: y = %.4f m\n', fzero(@(y) tau(y,Q,b,m,n,g) - TAU_MAX, [1e-4, 50]));
end
printf('===============================================================\n\n');


%% ======================= JUSTIFICACION (como se hizo) ====================
% Que se conserva en cada parte. Solo explica: no cambia ningun resultado.
A0   = geo(y0,b,m);
txtB = 'descarga libre';  if ~isinf(hLB), txtB = sprintf('hLB = %.3f m', hLB); end
printf('==================== JUSTIFICACION ============================\n');
if ~(esM || esH) && ~ahogada
  % ---------------- canal S, entrada critica ----------------
  ycL = ysup(end);  if hay_resalto, ycL = interp1(xsup,ysup,L); end
  printf(' 1) ENTRADA (lago A -> x=0): se conserva la ENERGIA (Bernoulli, sin\n');
  printf('    perdida de entrada, lago en reposo): hLA = y0 + Q^2/(2g A0^2).\n');
  printf('    Hipotesis: canal S -> la entrada es seccion de CONTROL, y0 = yc.\n');
  printf('    -> hLA = E(yc):  %.3f = %.4f + %.4f   =>  Q = %.4f m3/s, yc = %.4f m\n', ...
         hLA, yc, Q^2/(2*g*A0^2), Q, yc);
  printf(' 2) VERIFICO la hipotesis: yn (Manning con ese Q) = %.4f m < yc = %.4f m\n', yn, yc);
  printf('    -> canal S (pendiente fuerte): OK, la entrada critica es valida.\n');
  printf(' 3) DENTRO DEL CANAL: no se conserva ni E ni M; se integra FGV\n');
  printf('    dy/dx = (S0 - Sf)/(1 - Fr^2), Sf por Manning, desde y = yc en x = 0\n');
  printf('    hacia aguas abajo (flujo supercritico: control aguas ARRIBA).\n');
  printf('    yn < y < yc -> curva S2, tiende a yn:  y(L) = %.4f m\n', ycL);
  printf(' 4) SALIDA (x = L, %s): se compara con CANTIDAD DE MOVIMIENTO.\n', txtB);
  printf('    Conjugado de y(L) (M1 = M2):  y2* = %.4f m  (= hL2min)\n', hL2min);
  if hay_resalto
    printf('    hL2min < hLB < hL2max = %.4f -> el lago ahoga la salida y el RESALTO\n', hL2max);
    printf('    entra al canal. Se ubica donde conjugado(S2) = rama S1 desde el lago:\n');
    printf('    x = %.2f m, %.4f -> %.4f m. En el resalto se conserva M y se\n', xr, yr1, yr2);
    printf('    pierde energia: dE = %.4f m. Aguas abajo curva S1 hasta hLB.\n', ...
           Esp(yr1,Q,b,m,g) - Esp(yr2,Q,b,m,g));
  else
    printf('    hLB < y2* -> el lago NO puede sostener un resalto en el canal:\n');
    printf('    el flujo sale supercritico, el resalto (si hay) queda fuera, en el lago.\n');
    printf('    El lago B no afecta Q ni el perfil.\n');
  end
  printf('    (Q no cambia mientras hLB <= hL2max = %.4f m: entrada sigue critica)\n', hL2max);
else
  % ---------------- canal M / H, o S ahogado ----------------
  if ahogada
    printf(' 0) Canal S pero hLB = %.3f > hL2max = %.4f: el lago ahoga hasta la\n', hLB, hL2max);
    printf('    entrada, deja de ser critica y Q baja. Se resuelve como subcritico.\n');
  end
  printf(' 1) SALIDA (x = L, %s): el flujo es subcritico, control aguas ABAJO.\n', txtB);
  if hLB <= yc*1.0005
    printf('    hLB <= yc -> la salida es CRITICA: yL = yc = %.4f m (el lago no influye).\n', yL);
  else
    printf('    hLB > yc -> la superficie empalma con el lago: yL = hLB = %.4f m.\n', yL);
  end
  printf(' 2) DENTRO DEL CANAL: no se conserva E; se integra FGV\n');
  printf('    dy/dx = (S0 - Sf)/(1 - Fr^2), Sf por Manning, desde x = L hacia x = 0.\n');
  printf('    Curva %s.\n', curva);
  printf(' 3) ENTRADA (lago A -> x=0): se conserva la ENERGIA (sin perdida de entrada):\n');
  printf('    hLA = y0 + Q^2/(2g A0^2). Q es incognita: se itera Q (tanteo) hasta que\n');
  printf('    el perfil integrado desde la salida cumpla E(y0) = hLA.\n');
  printf('    -> %.3f = %.4f + %.4f   =>  Q = %.4f m3/s\n', hLA, y0, Q^2/(2*g*A0^2), Q);
  printf(' 4) VERIFICO: yn = %.4f m vs yc = %.4f m -> canal %s.\n', yn, yc, tipo);
end
if ~isempty(TAU_MAX)
  % ---------------- erosion: tension rasante ----------------
  ytau = fzero(@(y) tau(y,Q,b,m,n,g) - TAU_MAX, [1e-4, 50]);
  [~,~,P0,R0] = geo(y0,b,m);  [~,~,PL,RL] = geo(yL,b,m);
  printf(' 5) EROSION - TENSION RASANTE media de fondo (en FGV con Sf, no S0):\n');
  printf('    tau = gamma * Rh * Sf,   Rh = A/P,   Sf = (n Q / (A Rh^(2/3)))^2 (Manning)\n');
  printf('    Erosiona donde tau > TAU_MAX = %.2f Pa.\n', TAU_MAX);
  printf('    x=0: y=%.4f  Rh=%.4f  Sf=%.5f  -> tau = 9810*%.4f*%.5f = %.2f Pa\n', ...
         y0, R0, Sfric(y0,Q,b,m,n), R0, Sfric(y0,Q,b,m,n), tau(y0,Q,b,m,n,g));
  printf('    x=L: y=%.4f  Rh=%.4f  Sf=%.5f  -> tau = 9810*%.4f*%.5f = %.2f Pa\n', ...
         yL, RL, Sfric(yL,Q,b,m,n), RL, Sfric(yL,Q,b,m,n), tau(yL,Q,b,m,n,g));
  printf('    tau crece cuando y BAJA (menos A -> mas v -> Sf ~ v^2 sube mas de lo\n');
  printf('    que baja Rh). Tirante limite: tau(y*) = TAU_MAX  ->  y* = %.4f m.\n', ytau);
  printf('    Erosiona donde y < y* = %.4f m.\n', ytau);
  if ~isinf(yn)
    printf('    Referencia uniforme: tau(yn) = gamma Rh(yn) S0 = %.2f Pa', tau(yn,Q,b,m,n,g));
    if tau(yn,Q,b,m,n,g) > TAU_MAX, printf(' > TAU_MAX: si el canal fuera largo, erosionaria al llegar a yn.\n');
    else printf(' <= TAU_MAX: en uniforme no erosiona.\n'); end
  end
  if isempty(Tr)
    printf('    y >= y* en todo el canal -> NO erosiona.\n');
  else
    for i = 1:rows(Tr)
      printf('    Curva %s: y < y* entre x = %.1f y x = %.1f m -> ese tramo (%.1f m) erosiona\n', ...
             curva, Tr(i,1), Tr(i,2), Tr(i,2)-Tr(i,1));
    end
    printf('    (se ubica con el perfil integrado: donde y(x) cruza y*).\n');
  end
end
printf('===============================================================\n\n');


%% =============================== GRAFICO ================================
azul = [0 0.30 0.75];  rojo = [0.85 0 0];  verde = [0 0.55 0];  gris = [0.45 0.45 0.45];
zf   = @(x) S0*(L - x);                         % cota de fondo (fondo en x = L a cota 0)
Ep   = Esp(yp,Q,b,m,g);
dx   = 0.08*L;
figure('name','Canal entre dos lagos');
subplot(2,1,1); hold on; grid on; box on;
plot([0 L], zf([0 L]), 'k-', 'linewidth', 2);                         % fondo
plot(xp, zf(xp) + yp, '-', 'color', azul, 'linewidth', 2);            % superficie
plot(xp, zf(xp) + Ep, '--', 'color', gris, 'linewidth', 1);           % energia
plot([-dx 0], zf(0) + hLA*[1 1], '-', 'color', verde, 'linewidth', 3);           % lago A
if ~isinf(hLB) && hLB > 0
  plot([L L+dx], zf(L) + hLB*[1 1], '-', 'color', verde, 'linewidth', 3);        % lago B
end
if hay_resalto
  plot([xr xr], zf(xr) + [yr1 yr2], '-', 'color', rojo, 'linewidth', 3);
  plot(xr, zf(xr) + yr1, 'v', 'color', rojo, 'markerfacecolor', rojo);
  plot(xr, zf(xr) + yr2, '^', 'color', rojo, 'markerfacecolor', rojo);
end
source(fullfile(MOTORES, 'fun_dibujo.m'));
if hay_resalto                                  % resalto: dos tirantes en la misma x
  cota_y(xr, zf(xr), yr1, sprintf('y1 (cota %.3f)', zf(xr)+yr1), rojo, 'izq');
  cota_y(xr, zf(xr), yr2, sprintf('y2 (cota %.3f)', zf(xr)+yr2), rojo, 'der');
end
rot_linea(-dx, zf(0) + hLA, sprintf('lago A: %.3f', zf(0) + hLA), verde, 'left');
if ~isinf(hLB) && hLB > 0, rot_linea(L + dx, zf(L) + hLB, sprintf('lago B: %.3f', zf(L) + hLB), verde, 'right'); end
cota_y(0, zf(0), y0, 'y0', azul, 'der');        % tirante desde el fondo en cada extremo
cota_y(L, zf(L), yL, 'yL', azul, 'izq');
xlim([-dx L+dx]);
title(sprintf('Q = %.3f m3/s   (cotas: fondo, superficie azul, energia gris, lagos verde)', Q));
ylabel('cota (m)');
leyenda_cotas();                                % rotulos en tabla al costado
subplot(2,1,2); hold on; grid on; box on;
plot(xp, yp, '-', 'color', azul, 'linewidth', 2);
plot([0 L], [yc yc], '--', 'color', rojo, 'linewidth', 1);
if ~isinf(yn), plot([0 L], [yn yn], '--', 'color', verde, 'linewidth', 1); end
if hay_resalto
  plot([xr xr], [yr1 yr2], '-', 'color', rojo, 'linewidth', 3);
  plot(xr, yr1, 'v', 'color', rojo, 'markerfacecolor', rojo);
  plot(xr, yr2, '^', 'color', rojo, 'markerfacecolor', rojo);
  cota_y(xr, 0, yr1, 'y1', rojo, 'izq');       % dos tirantes en la misma x
  cota_y(xr, 0, yr2, 'y2', rojo, 'der');
  rot_punto(xr, yr2, sprintf('resalto x = %.1f m ', xr), rojo, 'right');
end
if ~isempty(TAU_MAX) && ~isempty(Tr)
  for i = 1:rows(Tr), plot(Tr(i,:), [0.02 0.02]*max(yp), '-', 'color', [0.9 0.5 0], 'linewidth', 6); end
end
cota_y(0, 0, y0, 'y(x=0)', azul, 'der');
cota_y(L, 0, yL, sprintf('y(x=%.0f)', L), azul, 'izq');
rot_linea(L, yc, sprintf('yc = %.3f ', yc), rojo);
if ~isinf(yn), rot_linea(0.65*L, yn, sprintf('yn = %.3f', yn), verde, 'center'); end
xlim([-0.03*L 1.03*L]);  ylim([0 1.3*max([yp; yc; yn(~isinf(yn))])]);
xlabel('x (m)   [entrada en x = 0]');  ylabel('tirante y (m)');
title(sprintf('yc = %.3f (rojo)   yn = %.3f (verde)   curva %s', yc, yn, curva));
leyenda_cotas();
if ~isempty(GUARDAR_PNG), print(GUARDAR_PNG, '-dpng', '-r110'); end


%% ========================== CALCULOS SUELTOS =============================
% Las funciones quedan cargadas despues de correr el script:
%   residuo(Q,hLA,hLB,L,b,m,n,S0,g)   E(entrada) - hLA para un Q de prueba
%   caudal_entrada_critica(hLA,b,m,g) Q con entrada critica
%   Esp(y,Q,b,m,g)  alterno(E,Q,b,m,g,yc,'sub')  conjugado(y,Q,b,m,g,yc)
%   tau(y,Q,b,m,n,g)                  tension rasante (Pa)
