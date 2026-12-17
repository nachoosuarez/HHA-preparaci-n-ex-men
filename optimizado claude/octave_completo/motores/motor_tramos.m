% =========================================================================
%  motor_tramos.m  -  MOTOR (no se corre solo: lo llama FGV.m con source)
%  Canal de VARIOS TRAMOS en serie y/o con ESCALONES (jorobas locales).
%    TRAMOS    = [L S0 n b m dz_inicio]  una fila por tramo (aguas arriba primero)
%                dz_inicio = salto del fondo al empezar el tramo (+ sube, - baja)
%    ESCALONES = [x altura]  escalon/relleno local de ancho despreciable: el
%                fondo sube "altura" en x y vuelve a bajar (E1 = E2 + altura)
%  Q dato, o Q = [] con H_LAGO_A (lago aguas arriba, entrada sin perdidas).
%  Control aguas abajo: H_LAGO_B (lago) o [] (caida libre al final).
%
%  Metodo (el mismo que a mano, pero completo):
%   1) pasada HACIA ATRAS por la rama subcritica desde el control de aguas
%      abajo. En cada junta: E_arriba = E_abajo + dz. Si no alcanza la energia
%      minima para pasar la cresta (Ec + altura) o aguas abajo no hay rama
%      subcritica (tramo S) -> la junta AHOGA: control critico, E = Emin.
%   2) marcha HACIA ADELANTE con el flujo real: supercritico desde cada control
%      critico (entrada a tramo S, junta que ahoga), alterno sup en las juntas,
%      y RESALTO donde M(sup) = M(sub).
%   3) Q incognita: E(y(0)) = H_LAGO_A, con fzero en Q (Qmax = entrada critica).
% =========================================================================
1;
source(fullfile(MOTORES, 'fun_trapecio.m'));

function [SG, J] = armar_geometria(TR, ESC)
  SG = struct('x0',{},'x1',{},'S0',{},'n',{},'b',{},'m',{});
  J  = struct('x',{},'dzb',{},'H',{});
  x = 0;
  for i = 1:rows(TR)
    s = struct('x0',x,'x1',x + TR(i,1),'S0',TR(i,2),'n',TR(i,3),'b',TR(i,4),'m',TR(i,5));
    if i > 1, J(end+1) = struct('x',x,'dzb',TR(i,6),'H',0); end
    SG(end+1) = s;  x = s.x1;
  end
  for e = 1:rows(ESC)
    xe = ESC(e,1);  He = ESC(e,2);
    jj = [];
    if ~isempty(J), jj = find(abs([J.x] - xe) < 1e-6, 1); end
    if ~isempty(jj), J(jj).H = J(jj).H + He; continue; end
    k = find([SG.x0] < xe & [SG.x1] > xe, 1);
    if isempty(k), error('ESCALONES: x = %.2f queda fuera del canal (0, %.2f)', xe, x); end
    s2 = SG(k);  s2.x0 = xe;  SG(k).x1 = xe;
    SG = [SG(1:k), s2, SG(k+1:end)];
    J  = [J(1:k-1), struct('x',xe,'dzb',0,'H',He), J(k:end)];
  end
end

function [SG, J] = prep(Q, SG, J, g)
  for k = 1:numel(SG)
    SG(k).yc  = tirante_critico(Q,SG(k).b,SG(k).m,g);
    SG(k).yn  = tirante_normal(Q,SG(k).b,SG(k).m,SG(k).n,SG(k).S0);
    SG(k).Ec  = Esp(SG(k).yc,Q,SG(k).b,SG(k).m,g);
    SG(k).esS = ~isinf(SG(k).yn) && SG(k).yn <= SG(k).yc;
  end
  for j = 1:numel(J)
    % cresta: fondo de aguas abajo si el fondo sube, el de aguas arriba si baja
    if J(j).dzb >= 0, cr = j+1; hcr = J(j).dzb + J(j).H; else cr = j; hcr = J(j).H; end
    J(j).cr   = cr;
    J(j).Ecr  = SG(cr).Ec + hcr;                 % energia minima en la cresta (desde fondo aguas arriba)
    J(j).Emin = max(SG(j).Ec, J(j).Ecr);
  end
end

function [SB, J] = atras(Q, SG, J, g, hctrl)
  % rama subcritica tramo por tramo desde el control de aguas abajo
  N = numel(SG);  SB = cell(N,1);  yend = hctrl;
  if isnan(yend), yend = SG(N).yn; end             % canal muy largo: aguas abajo se recupera yn
  for k = N:-1:1
    s = SG(k);
    if k < N
      j = k;  sb = SB{k+1};
      if ~isempty(sb) && abs(sb(1,1) - SG(k+1).x0) < 1e-6
        Ed = Esp(sb(1,2),Q,SG(k+1).b,SG(k+1).m,g);  Ecand = Ed + J(j).dzb;
      else
        Ed = NaN;  Ecand = -Inf;                   % aguas abajo no hay subcritico
      end
      J(j).Ed_sub = Ed;  J(j).Ecand = Ecand;
      J(j).choke  = Ecand < J(j).Emin;
      J(j).cond   = isnan(Ed);   % sin subcritico aguas abajo: ahoga solo si llega sub o sup con E < Emin
      Eu = max(Ecand, J(j).Emin);
      if Eu > s.Ec*(1 + 1e-9), yend = alterno(Eu,Q,s.b,s.m,g,s.yc,'sub'); else yend = s.yc; end
      J(j).yu_sub = yend;
    end
    if s.esS && yend <= s.yc*(1 + 1e-3)
      SB{k} = [];                                  % tramo S sin control alto: no hay subcritico
    else
      y0 = max(yend, s.yc*(1 + 1e-3));
      [xp,yp] = perfil(y0, s.x1, s.x0, Q,s.b,s.m,s.n,s.S0,g,s.yc,NaN);
      [xp,i] = sort(xp(:));  yp = yp(:);  SB{k} = [xp yp(i)];
    end
  end
end

function [W, J] = adelante(Q, SG, J, SB, g, y0sup)
  % marcha con el flujo real, de x = 0 hacia aguas abajo
  % y0sup (opcional): arranque supercritico impuesto (vena contraida de una compuerta libre)
  N = numel(SG);  gam = 1000*g;
  W.pz = {};  W.tipo = {};  W.seg = [];  W.jump = zeros(0,5);
  W.yu = NaN(1,N-1);  W.yd = NaN(1,N-1);  W.jnota = cell(1,N-1);  W.estu = cell(1,N-1);
  s = SG(1);  sb = SB{1};
  if nargin >= 6 && ~isnan(y0sup), est = 'sup'; yin = y0sup;
  elseif ~isempty(sb) && abs(sb(1,1) - s.x0) < 1e-6, est = 'sub'; yin = sb(1,2);
  else est = 'sup'; yin = s.yc*(1 - 1e-3); end
  W.est0 = est;
  for k = 1:N
    s = SG(k);  sb = SB{k};
    if strcmp(est,'sup')
      [xs,ys] = perfil(yin, s.x0, s.x1, Q,s.b,s.m,s.n,s.S0,g,s.yc,NaN);
      xs = xs(:);  ys = ys(:);  xj = NaN;
      if ~isempty(sb) && k < N && J(k).cond && abs(xs(end) - s.x1) < 1e-3 ...
         && Esp(ys(end),Q,s.b,s.m,g) >= J(k).Emin
        % la junta de aguas abajo solo ahogaria si el sup no tuviera energia:
        % la tiene, asi que la junta no controla y el S1 de atras no existe
        sb = [];  J(k).choke = false;
      end
      if ~isempty(sb)
        in = xs >= sb(1,1) - 1e-9 & xs <= sb(end,1) + 1e-9;
        d  = NaN(size(xs));
        if any(in)
          ysb   = interp1(sb(:,1),sb(:,2),xs(in),'linear','extrap');
          d(in) = Mom(ys(in),Q,s.b,s.m,g) - Mom(ysb,Q,s.b,s.m,g);
        end
        i = find(d <= 0, 1);
        if ~isempty(i)
          if i == 1 || isnan(d(i-1)), xj = xs(i);
          else xj = xs(i-1) + (xs(i) - xs(i-1))*d(i-1)/(d(i-1) - d(i)); end
        end
      end
      if isnan(xj)
        if abs(xs(end) - s.x1) > 1e-3
          error('Tramo %d: el supercritico llega a yc en x = %.1f y no hay subcritico para el resalto.', k, xs(end));
        end
        W.pz{end+1} = [xs ys];  W.tipo{end+1} = 'sup';  W.seg(end+1) = k;  yend = ys(end);
      else
        y1 = interp1(xs,ys,xj);  y2 = interp1(sb(:,1),sb(:,2),xj,'linear','extrap');
        W.jump(end+1,:) = [xj y1 y2 gam*Q*(Esp(y1,Q,s.b,s.m,g) - Esp(y2,Q,s.b,s.m,g)) k];
        kk = xs < xj;   W.pz{end+1} = [xs(kk) ys(kk); xj y1];  W.tipo{end+1} = 'sup';  W.seg(end+1) = k;
        kk = sb(:,1) > xj;  W.pz{end+1} = [xj y2; sb(kk,:)];  W.tipo{end+1} = 'sub';  W.seg(end+1) = k;
        est = 'sub';  yend = sb(end,2);
      end
    else
      W.pz{end+1} = sb;  W.tipo{end+1} = 'sub';  W.seg(end+1) = k;  yend = sb(end,2);
    end
    if k == N, break; end
    % ---------------------- junta entre tramo k y k+1 ----------------------
    j = k;  sn = SG(k+1);  W.yu(j) = yend;  W.estu{j} = est;
    if strcmp(est,'sup')
      Eu = Esp(yend,Q,s.b,s.m,g);
      if Eu >= J(j).Emin
        yin = alterno(Eu - J(j).dzb,Q,sn.b,sn.m,g,sn.yc,'sup');
        W.yd(j) = yin;  W.jnota{j} = 'el supercritico tiene energia para pasar: sigue supercritico';
        continue;
      end
      yS = J(j).yu_sub;                              % no le alcanza: resalto contra la junta
      W.jump(end+1,:) = [s.x1 yend yS gam*Q*(Eu - Esp(yS,Q,s.b,s.m,g)) k];
      est = 'sub';  W.yu(j) = yS;  W.estu{j} = 'sub';
    end
    if J(j).choke
      Ed = J(j).Emin - J(j).dzb;
      if Ed > sn.Ec*(1 + 1e-9), yin = alterno(Ed,Q,sn.b,sn.m,g,sn.yc,'sup'); else yin = sn.yc*(1 - 1e-3); end
      est = 'sup';
      W.jnota{j} = 'AHOGA (control critico en la cresta): aguas arriba sube, aguas abajo sale supercritico';
    else
      yin = SB{k+1}(1,2);  est = 'sub';
      W.jnota{j} = 'no ahoga: subcritico a ambos lados (E1 = E2 + dz)';
    end
    W.yd(j) = yin;
  end
end

function [W,SG,J,SB] = resolver(Q, SG, J, g, hctrl, y0sup)
  if nargin < 6, y0sup = NaN; end
  [SG,J] = prep(Q,SG,J,g);
  [SB,J] = atras(Q,SG,J,g,hctrl);
  [W,J]  = adelante(Q,SG,J,SB,g,y0sup);
end

function E0 = energia_entrada(Q, SG, J, g, hctrl)
  [W,SG] = resolver(Q,SG,J,g,hctrl);
  E0 = Esp(W.pz{1}(1,2),Q,SG(1).b,SG(1).m,g);
end

function [Q, Qmax] = resolver_Q(hLA, SG, J, g, hctrl)
  % Q tal que E(y(0)) = H_LAGO_A. Qmax: entrada critica E(yc) = H_LAGO_A
  s = SG(1);
  fc = @(q) Esp(tirante_critico(q,s.b,s.m,g),q,s.b,s.m,g) - hLA;
  qh = 1;  while fc(qh) < 0, qh = 2*qh; end
  Qmax = fzero(fc, [1e-6 qh]);
  f = @(q) energia_entrada(q,SG,J,g,hctrl) - hLA;
  if f(Qmax) <= 1e-6, Q = Qmax; return; end
  qhi = Qmax;  qlo = NaN;
  for r = [0.8 0.6 0.4 0.25 0.1 0.03 0.01]
    if f(r*Qmax) < 0, qlo = r*Qmax; break; end
    qhi = r*Qmax;
  end
  if isnan(qlo), error('Con este H_LAGO_B el lago de aguas abajo ahoga todo: no encuentro Q > 0 que fluya de A a B.'); end
  Q = fzero(f, [qlo qhi], optimset('TolX',1e-7));
end

function x = nan_a_L(x, L)
  if isnan(x), x = L; end
end
function [xj, Qh] = x_del_resalto(h, Qd, SG0, J0, g, hLA)
  % x del primer resalto para un H_LAGO_B = h (con Q dato, o resolviendo Q)
  Qh = Qd;  xj = NaN;
  t0 = tic;
  try
    if isempty(Qd), Qh = resolver_Q(hLA, SG0, J0, g, h); end
    W = resolver(Qh, SG0, J0, g, h);
    if ~isempty(W.jump), xj = min(W.jump(:,1)); end
  catch
    xj = NaN;                                   % ese h ahoga todo o no converge
  end
  if ~isempty(getenv('DEBUG_XR')), printf('   [xr] h = %.4f  Q = %.4f  xj = %.2f  (%.1f s)\n', h, Qh, xj, toc(t0)); fflush(stdout); end
end


%% ============================== CALCULO =================================
gam = 1000*g;
if ~exist('ESCALONES','var'), ESCALONES = []; end
canal_inf = false;
if ~exist('TRAMOS','var') || isempty(TRAMOS)
  if isempty(L)                                % canal MUY LARGO: se alarga 3000 m despues del ultimo escalon
    L = max(ESCALONES(:,1)) + 3000;  canal_inf = true;
  end
  TR = [L S0 n b m 0];
else
  TR = TRAMOS;  if columns(TR) == 5, TR(:,6) = 0; end
end
[SG0, J0] = armar_geometria(TR, ESCALONES);
Ltot = SG0(end).x1;
if canal_inf || (ischar(H_LAGO_B) && strcmpi(H_LAGO_B,'yn')), hctrl = NaN;  H_LAGO_B = [];
elseif isempty(H_LAGO_B), hctrl = -Inf;
else hctrl = H_LAGO_B; end
Q_incog = isempty(Q);
a_cmp = [];
if exist('A_COMPUERTA','var') && ~isempty(A_COMPUERTA), a_cmp = A_COMPUERTA; end
if ~isempty(a_cmp) && (Q_incog || ischar(a_cmp))
  error('Compuerta + tramos/escalones: Q tiene que ser dato y A_COMPUERTA un numero.');
end
if Q_incog
  [Q, Qmax] = resolver_Q(H_LAGO_A, SG0, J0, g, hctrl);
end
[W,SG,J,SB] = resolver(Q, SG0, J0, g, hctrl);
N = numel(SG);

% ---- COMPUERTA de fondo en x = 0 (al inicio del tramo 1) ----------------
if ~isempty(a_cmp)
  s1 = SG(1);  sb1 = SB{1};  b1 = s1.b;  m1 = s1.m;
  if ~isempty(sb1) && abs(sb1(1,1) - s1.x0) < 1e-6, yref_c = sb1(1,2); else yref_c = NaN; end
  a_star_c = NaN;
  if a_cmp < s1.yc, a_star_c = conjugado(a_cmp,Q,b1,m1,g,s1.yc); end
  libre_c = a_cmp < s1.yc && (isnan(yref_c) || a_star_c >= yref_c);
  if libre_c
    E1_c = Esp(a_cmp,Q,b1,m1,g);  y1_c = alterno(E1_c,Q,b1,m1,g,s1.yc,'sub');  y2_c = a_cmp;
    M2_c = Mom(a_cmp,Q,b1,m1,g);
    [W,SG,J,SB] = resolver(Q, SG0, J0, g, hctrl, a_cmp);   % marcha supercritica desde la vena contraida
  else
    if isnan(yref_c), error('Compuerta ahogada pero sin subcritico aguas abajo en x = 0.'); end
    Am = geo(a_cmp,b1,m1);  M2_c = Mom(yref_c,Q,b1,m1,g);
    fy = @(y) Mom(y,Q,b1,m1,g) - Q^2./(g*geo(y,b1,m1)) + Q^2/(g*Am) - M2_c;
    y2_c = fzero(fy, [1e-6, yref_c]);
    E1_c = y2_c + Q^2/(2*g*Am^2);  y1_c = alterno(E1_c,Q,b1,m1,g,s1.yc,'sub');
  end
  F_c = gam*(Mom(y1_c,Q,b1,m1,g) - M2_c);
end
y_ent = W.pz{1}(1,2);  E_ent = Esp(y_ent,Q,SG(1).b,SG(1).m,g);

% ---- X_RESALTO: H_LAGO_B que deja el (primer) resalto en x = X_RESALTO ----
hLB_xr = NaN;  Q_xr = NaN;  xj_xr = NaN;
if exist('X_RESALTO','var') && ~isempty(X_RESALTO)
  if Q_incog, Qd = []; else Qd = Q; end
  ycs = [SG.yc];  yns = [SG.yn];  yns = yns(~isinf(yns));
  hs  = linspace(1.01*SG(end).yc, 3*max([ycs yns]), 40);
  xr_h = NaN(size(hs));
  global PERFIL_RAPIDO
  PERFIL_RAPIDO = true;                         % barrido con perfiles de 1 pasada (~10x mas rapido)
  % sin resalto en el canal (lago bajo) = resalto fuera, aguas abajo: x = Ltot.
  % Asi el barrido cruza X_RESALTO cuando el resalto ENTRA por la salida y sube.
  xr_f = @(h) nan_a_L(x_del_resalto(h, Qd, SG0, J0, g, H_LAGO_A), Ltot);
  for i = 1:numel(hs), xr_h(i) = xr_f(hs(i)); end
  dd = xr_h - X_RESALTO;
  i  = find(~isnan(dd(1:end-1)) & ~isnan(dd(2:end)) & sign(dd(1:end-1)) ~= sign(dd(2:end)), 1);
  if ~isempty(i)
    hLB_xr = fzero(@(h) xr_f(h) - X_RESALTO, hs([i i+1]), optimset('TolX',1e-4));
  end
  PERFIL_RAPIDO = false;
  if ~isnan(hLB_xr)                             % control con la precision normal
    [xj_xr, Q_xr] = x_del_resalto(hLB_xr, Qd, SG0, J0, g, H_LAGO_A);
  end
end


%% ========================== RESULTADOS A ENTREGAR ========================
printf('\n==================== RESULTADOS A ENTREGAR ====================\n');
if Q_incog
  printf(' Q incognita: E(y(0)) = H_LAGO_A = %.4f m  ->  Q = %.4f m3/s\n', H_LAGO_A, Q);
  printf('   (Qmax con entrada critica E(yc) = H_LAGO_A: %.4f m3/s', Qmax);
  if abs(Q - Qmax) < 1e-6*Qmax, printf('  -> la ENTRADA es critica, controla el lago A)\n'); else printf(')\n'); end
else
  printf(' Q = %.4f m3/s (dato)\n', Q);
  if ~isempty(H_LAGO_A)
    printf('   chequeo: con este Q, E(x=0) = %.4f m vs H_LAGO_A = %.4f m (dif %.4f)\n', E_ent, H_LAGO_A, E_ent - H_LAGO_A);
  end
end
if isnan(hctrl), printf(' Control aguas abajo: canal MUY LARGO, se recupera yn (perfil calculado hasta x = %.0f m)\n', Ltot);
elseif isinf(hctrl), printf(' Control aguas abajo: CAIDA LIBRE en x = %.1f m\n', Ltot);
else printf(' Control aguas abajo: LAGO H_LAGO_B = %.3f m en x = %.1f m\n', hctrl, Ltot); end
if ~isempty(a_cmp)
  printf('---------------------------------------------------------------\n');
  printf(' COMPUERTA en x = 0, abertura a = %.4f m  (yc tramo 1 = %.4f m)\n', a_cmp, SG(1).yc);
  if ~isnan(yref_c), printf('   subcritico de aguas abajo en x = 0: y_ref = %.4f m\n', yref_c); end
  if ~isnan(a_star_c), printf('   conjugado de a: a* = %.4f m\n', a_star_c); end
  if libre_c
    printf('   DESCARGA LIBRE (a < yc y a* >= y_ref): sale supercritico con y = a\n');
  else
    printf('   DESCARGA AHOGADA (flujo dividido): y bajo la compuerta = %.4f m, y3 = %.4f m\n', y2_c, yref_c);
  end
  printf('   y1 aguas arriba = %.4f m  (E1 = %.4f m, curva %s)\n', y1_c, E1_c, nombre_curva(y1_c,SG(1).yn,SG(1).yc));
  printf('   FUERZA sobre la compuerta F = gamma (M1 - M2) = %.0f N\n', F_c);
end
printf(' g = %.2f\n', g);
printf('---------------------------------------------------------------\n');
printf(' TRAMOS\n   k    x0 -> x1 (m)      S0       n       b     m     yc (m)   yn (m)   tipo\n');
for k = 1:N
  s = SG(k);
  if isinf(s.yn), tt = 'H/A'; ynt = '   -   '; else ynt = sprintf('%7.4f', s.yn); if s.esS, tt = 'S'; else tt = 'M'; end; end
  printf('  %2d  %7.1f -> %7.1f  %8.5f  %6.4f  %6.3f  %4.2f  %7.4f  %s   %s\n', k, s.x0, s.x1, s.S0, s.n, s.b, s.m, s.yc, ynt, tt);
end
if N > 1
  printf('---------------------------------------------------------------\n');
  printf(' JUNTAS / ESCALONES\n');
  for j = 1:N-1
    Jj = J(j);  sj = SG(j);  sn = SG(j+1);
    printf('  x = %.2f m:', Jj.x);
    if Jj.H ~= 0,   printf('  escalon local de altura %.3f m', Jj.H); end
    if Jj.dzb ~= 0, printf('  salto de fondo dz = %+.3f m', Jj.dzb); end
    if Jj.H == 0 && Jj.dzb == 0, printf('  cambio de seccion/pendiente'); end
    printf('\n');
    printf('     Ec en la cresta = %.4f m (+ altura) -> E minima para pasar = %.4f m\n', sn.Ec*(Jj.cr==j+1) + sj.Ec*(Jj.cr==j), Jj.Emin);
    if isfinite(Jj.Ecand)
      printf('     E que trae el subcritico de aguas abajo (sin ahogar) E1 = E2 + dz = %.4f m\n', Jj.Ecand);
      if Jj.dzb == 0
        printf('     Dmax (escalon maximo que no cambia el flujo de aguas arriba) = %.4f m\n', Jj.Ecand - (Jj.Ecr - Jj.H));
      else
        printf('     margen E1 - Emin = %.4f m  (> 0: el escalon no fuerza critico; < 0: ahoga)\n', Jj.Ecand - Jj.Emin);
      end
    else
      printf('     aguas abajo no hay subcritico (tramo S): ahoga solo si llega subcritico o supercritico con E < Emin\n');
    end
    printf('     %s\n', W.jnota{j});
    printf('     y aguas arriba = %.4f m (%s)   y aguas abajo = %.4f m\n', W.yu(j), W.estu{j}, W.yd(j));
    if (Jj.dzb == 0 && Jj.H > 0) || (Jj.dzb > 0 && Jj.H == 0 && sj.b == sn.b && sj.m == sn.m)
      % escalon local, o subida permanente del fondo con la misma seccion
      % (cada M referido a su propio fondo; friccion y peso en la longitud del escalon despreciados)
      M1 = Mom(W.yu(j),Q,sj.b,sj.m,g);  M2 = Mom(W.yd(j),Q,sn.b,sn.m,g);
      printf('     Fuerza sobre el escalon F = gamma (M1 - M2) = %.0f N   (M1 = %.4f, M2 = %.4f m3)\n', gam*(M1 - M2), M1, M2);
    end
  end
end
printf('---------------------------------------------------------------\n');
printf(' Entrada x = 0: y = %.4f m  E = %.4f m  (%s)\n', y_ent, E_ent, ifelse_str(strcmp(W.est0,'sub'),'subcritico','critica/supercritica'));
printf(' Salida  x = %.1f: y = %.4f m\n', Ltot, W.pz{end}(end,2));
printf(' PERFIL (trozo por trozo)\n');
for p = 1:numel(W.pz)
  P = W.pz{p};  s = SG(W.seg(p));
  if rows(P) < 2, continue; end
  ym = interp1(P(:,1),P(:,2),mean(P([1 end],1)));
  printf('   tramo %d  x = %7.1f -> %7.1f   %-4s  y: %.4f -> %.4f\n', W.seg(p), P(1,1).*(abs(P(1,1))>1e-6)+0, P(end,1), ...
         nombre_curva(ym,s.yn,s.yc), P(1,2), P(end,2));
end
if isempty(W.jump), printf(' Sin resalto dentro del canal\n'); end
for r = 1:rows(W.jump)
  printf(' RESALTO en x = %.2f m (tramo %d):  y1 = %.4f -> y2 = %.4f m   Pdis = %.2f kW\n', ...
         W.jump(r,1), W.jump(r,5), W.jump(r,2), W.jump(r,3), W.jump(r,4)/1000);
  jx = [J.x];  jx = jx(jx <= W.jump(r,1) + 1e-6);
  if ~isempty(jx), printf('     (a %.2f m aguas abajo de la junta/escalon de x = %.2f)\n', W.jump(r,1) - jx(end), jx(end)); end
end
if exist('X_PEDIDO','var') && ~isempty(X_PEDIDO)
  for xq = X_PEDIDO(:)'
    yv = [];                                   % todos los trozos que contienen xq
    for p = 1:numel(W.pz)
      P = W.pz{p};
      if rows(P) > 1 && xq >= P(1,1) - 1e-6 && xq <= P(end,1) + 1e-6
        yv(end+1) = interp1(P(:,1),P(:,2),min(max(xq,P(1,1)),P(end,1)));
      end
    end
    if isempty(yv), printf(' y(x = %.2f): fuera del canal\n', xq);
    elseif max(yv) - min(yv) > 1e-4              % junta, escalon o resalto: dos valores
      printf(' y(x = %.2f) = %.4f m aguas arriba  /  %.4f m aguas abajo (discontinuidad)\n', xq, yv(1), yv(end));
    else printf(' y(x = %.2f) = %.4f m\n', xq, yv(1)); end
  end
end
if ~isempty(TAU_MAX)
  printf(' TAU_MAX = %.2f Pa:\n', TAU_MAX);
  for p = 1:numel(W.pz)
    P = W.pz{p};  s = SG(W.seg(p));  if rows(P) < 2, continue; end
    t = tau(P(:,2),Q,s.b,s.m,s.n,g);  sup = t > TAU_MAX;
    if any(sup)
      ed = find(diff([0; sup; 0]));
      for e = 1:2:numel(ed)
        printf('   EROSIONA en x = %.1f -> %.1f (tramo %d, tau max %.2f Pa)\n', P(ed(e),1), P(ed(e+1)-1,1), W.seg(p), max(t(ed(e):ed(e+1)-1)));
      end
    end
  end
  printf('   (tau en flujo uniforme por tramo:');
  for k = 1:N, if ~isinf(SG(k).yn), printf(' %d: %.2f', k, tau(SG(k).yn,Q,SG(k).b,SG(k).m,SG(k).n,g)); end; end
  printf(' Pa)\n');
end
% umbrales de H_LAGO_B en el ultimo tramo
s = SG(end);
printf(' Umbrales de H_LAGO_B: <= yc = %.4f m el lago no controla (salida critica)', s.yc);
if s.esS, printf('; > conj(yn) = %.4f m el resalto entra al canal', conjugado(s.yn,Q,s.b,s.m,g,s.yc)); end
printf('\n');
if exist('X_RESALTO','var') && ~isempty(X_RESALTO)
  if isnan(hLB_xr), printf(' X_RESALTO = %.1f: no encontre H_LAGO_B que lleve el resalto ahi (barrido %.3f..%.3f m)\n', X_RESALTO, hs(1), hs(end));
  else printf(' Resalto en x = %.1f m con H_LAGO_B = %.4f m (Q = %.4f m3/s)\n', X_RESALTO, hLB_xr, Q_xr);
       printf('   control con perfil fino: con ese H_LAGO_B el resalto queda en x = %.2f m\n', xj_xr); end
end
printf('===============================================================\n\n');


%% ======================= JUSTIFICACION (como se hizo) ====================
% Solo explica con los numeros de esta corrida: no cambia ningun resultado.
printf('==================== JUSTIFICACION ============================\n');
k = 1;
printf(' %d) Canal partido en %d tramo(s); en cada uno: yc (Fr = 1) y yn (Manning, Sf = S0).\n', k, N);
for kk = 1:N
  s = SG(kk);
  if isinf(s.yn), printf('    tramo %d: yc = %.4f m, sin uniforme (H/A)\n', kk, s.yc);
  else printf('    tramo %d: yc = %.4f m, yn = %.4f m -> %s\n', kk, s.yc, s.yn, ifelse_str(s.esS,'S (yn < yc)','M (yn > yc)')); end
end
k = k + 1;
if Q_incog
  printf(' %d) Q incognita: entrada desde el lago A sin perdidas -> se conserva la ENERGIA:\n', k);
  printf('    H_LAGO_A = E(y en x = 0) = %.4f m.\n', H_LAGO_A);
  if abs(Q - Qmax) < 1e-4*Qmax
    printf('    El tramo 1 no impone un subcritico en la entrada: la entrada es CRITICA,\n');
    printf('    H_LAGO_A = Ec = yc + v^2/2g -> Q = Qmax = %.4f m3/s.\n', Q);
  else
    printf('    El subcritico de aguas abajo llega a la entrada: se tantea Q hasta E(y0) = H_LAGO_A\n');
    printf('    -> Q = %.4f m3/s (< Qmax = %.4f, entrada critica).\n', Q, Qmax);
  end
  k = k + 1;
end
if isnan(hctrl),      tctl = 'canal muy largo: en la salida se recupera yn';
elseif isinf(hctrl),  tctl = sprintf('caida libre en x = %.1f m', Ltot);
else                  tctl = sprintf('lago B con H = %.3f m en x = %.1f m', hctrl, Ltot); end
printf(' %d) Control de aguas abajo: %s.\n', k, tctl);
s = SG(end);
if ~isnan(hctrl) && ~isinf(hctrl) && hctrl <= s.yc
  printf('    H_LAGO_B <= yc del ultimo tramo (%.4f m): el lago no controla, la salida es libre/critica.\n', s.yc);
end
printf('    Se integra la rama SUBCRITICA de atras para adelante, tramo por tramo (FGV).\n');
k = k + 1;
if N > 1
  printf(' %d) En cada junta se conserva la ENERGIA (E1 = E2 + dz, sin perdida local):\n', k);
  for j = 1:N-1
    printf('    x = %.2f: E minima para pasar = %.4f m. %s\n', J(j).x, J(j).Emin, W.jnota{j});
    printf('      y: %.4f (%s) -> %.4f m\n', W.yu(j), W.estu{j}, W.yd(j));
  end
  k = k + 1;
end
if ~isempty(a_cmp)
  printf(' %d) Compuerta en x = 0 (a = %.4f m): %s.\n', k, a_cmp, ifelse_str(libre_c,'libre','ahogada'));
  printf('    Aguas arriba-vena: se conserva E -> y1 = %.4f m; F = gamma (M1 - M2) = %.0f N\n', y1_c, F_c);
  printf('    (en la compuerta NO se conserva M porque actua la fuerza).\n');
  k = k + 1;
end
printf(' %d) Marcha con el flujo desde x = 0 (%s). Donde un supercritico se encuentra con\n', k, ...
       ifelse_str(strcmp(W.est0,'sub'),'entra subcritico','entra critico/supercritico'));
printf('    la rama subcritica de atras, hay RESALTO donde M(sup) = M(sub): se conserva la\n');
printf('    cantidad de movimiento y se pierde energia (Pdis = gamma Q dE).\n');
if isempty(W.jump)
  printf('    No hubo resalto en el canal.\n');
else
  for r = 1:rows(W.jump)
    printf('    Resalto en x = %.2f m: %.4f -> %.4f m, Pdis = %.2f kW.\n', W.jump(r,1), W.jump(r,2), W.jump(r,3), W.jump(r,4)/1000);
  end
end
printf('    Resultado: y(0) = %.4f m -> y(%.1f) = %.4f m.\n', y_ent, Ltot, W.pz{end}(end,2));
if ~isnan(hLB_xr)
  k = k + 1;
  printf(' %d) X_RESALTO: se tantea H_LAGO_B hasta que el resalto quede en x = %.1f m -> H_LAGO_B = %.4f m.\n', ...
         k, X_RESALTO, hLB_xr);
end
printf('===============================================================\n\n');


%% =============================== GRAFICO ================================
if true
  azul = [0 0.30 0.75];  rojo = [0.85 0 0];  verde = [0 0.55 0];
  zs = zeros(1,N);
  for k = 2:N, zs(k) = zs(k-1) - SG(k-1).S0*(SG(k-1).x1 - SG(k-1).x0) + J(k-1).dzb; end
  ze = zs - [SG.S0].*([SG.x1] - [SG.x0]);
  z0 = min([zs ze]);  zs = zs - z0;  ze = ze - z0;
  figure('name','Perfil FGV - tramos / escalones'); hold on; grid on; box on;
  ytop = 0;
  for k = 1:N
    s = SG(k);  xx = [s.x0 s.x1];  zz = [zs(k) ze(k)];
    plot(xx, zz, 'k-', 'linewidth', 2);
    plot(xx, zz + s.yc, '--', 'color', rojo, 'linewidth', 1);
    if ~isinf(s.yn), plot(xx, zz + s.yn, '--', 'color', verde, 'linewidth', 1); end
  end
  for p = 1:numel(W.pz)
    P = W.pz{p};  k = W.seg(p);
    zb = zs(k) - SG(k).S0*(P(:,1) - SG(k).x0);
    plot(P(:,1), zb + P(:,2), '-', 'color', azul, 'linewidth', 2);
    ytop = max(ytop, max(zb + P(:,2)));
  end
  for j = 1:N-1
    if J(j).H > 0
      zb = max(ze(j), zs(j+1));  plot([J(j).x J(j).x], [zb zb + J(j).H], 'k-', 'linewidth', 4);
    end
  end
  for r = 1:rows(W.jump)
    k = W.jump(r,5);  zb = zs(k) - SG(k).S0*(W.jump(r,1) - SG(k).x0);
    plot([W.jump(r,1) W.jump(r,1)], zb + W.jump(r,2:3), '-', 'color', rojo, 'linewidth', 3);
  end
  if ~isempty(H_LAGO_A), plot([-0.03*Ltot-1 0], zs(1) + H_LAGO_A*[1 1], 'b-', 'linewidth', 3); ytop = max(ytop, zs(1)+H_LAGO_A); end
  if ~isinf(hctrl), plot([Ltot 1.03*Ltot+1], ze(end) + hctrl*[1 1], 'b-', 'linewidth', 3); end
  % ---------------- cotas de tirantes en los puntos importantes ----------------
  source(fullfile(MOTORES, 'fun_dibujo.m'));  gris = [0.3 0.3 0.3];
  dxj = 0.006*Ltot;                             % separa las dos cotas de una misma x
  for k = 1:N                                   % yc / yn de cada tramo, rotulados
    s = SG(k);  xm = s.x0 + 0.5*(s.x1 - s.x0);  zm = zs(k) - s.S0*(xm - s.x0);
    rot_linea(s.x1 - 0.02*(s.x1 - s.x0), zm + s.yc - s.S0*(0.48*(s.x1 - s.x0)), sprintf('yc%d = %.3f', k, s.yc), rojo);
    if ~isinf(s.yn), rot_linea(s.x0 + 0.10*(s.x1 - s.x0), zs(k) + s.yn - s.S0*0.10*(s.x1 - s.x0), sprintf('yn%d = %.3f', k, s.yn), verde, 'left'); end
    text(xm, 0.02*ytop + min(zs(k), ze(k)), sprintf('tramo %d', k), 'horizontalalignment', 'center', ...
         'verticalalignment', 'bottom', 'fontsize', 8);
  end
  XY = zeros(0,3);                              % todos los puntos del perfil [x y tramo]
  for p = 1:numel(W.pz), XY = [XY; W.pz{p} W.seg(p)*ones(rows(W.pz{p}),1)]; end
  if ~isempty(XY)
    [~, i0] = min(XY(:,1));  [~, i1] = max(XY(:,1));
    zb0 = zs(XY(i0,3)) - SG(XY(i0,3)).S0*(XY(i0,1) - SG(XY(i0,3)).x0);
    zb1 = zs(XY(i1,3)) - SG(XY(i1,3)).S0*(XY(i1,1) - SG(XY(i1,3)).x0);
    if isempty(a_cmp), cota_y(XY(i0,1), zb0, XY(i0,2), sprintf('y(x=%.0f)', XY(i0,1)), azul, 'der', 0.3); end
    cota_y(XY(i1,1), zb1, XY(i1,2), sprintf('y(x=%.0f)', XY(i1,1)), azul, 'izq', 0.15);
  end
  for j = 1:N-1                                 % en cada cambio: y de llegada (izq) y de salida (der)
    xj = J(j).x;
    if ~isnan(W.yu(j)), cota_y(xj - dxj, ze(j),   W.yu(j), sprintf('y llega %d', j),   azul, 'izq', 0.35); end
    if ~isnan(W.yd(j)), cota_y(xj + dxj, zs(j+1), W.yd(j), sprintf('y sale %d', j+1), azul, 'der', 0.65); end
  end
  for r = 1:rows(W.jump)                        % resalto: dos tirantes en la misma x
    k = W.jump(r,5);  xr_ = W.jump(r,1);  zb = zs(k) - SG(k).S0*(xr_ - SG(k).x0);
    if xr_ > 0.85*Ltot, l2 = 'izq'; else l2 = 'der'; end   % pegado al final: los dos rotulos a la izquierda
    cota_y(xr_, zb, W.jump(r,2), 'y1', rojo, 'izq', 0.75);
    cota_y(xr_, zb, W.jump(r,3), 'y2', rojo, l2, 0.8);
    rot_punto(xr_, zb + W.jump(r,3) + 0.04*ytop, sprintf('resalto x = %.1f ', xr_), rojo, 'right');
  end
  if ~isempty(a_cmp)                            % compuerta en x = 0: y1 arriba, y2 abajo
    xg = 0;  ytop = max(ytop, zs(1) + y1_c);
    plot([xg xg], zs(1) + [a_cmp 1.1*y1_c], 'k-', 'linewidth', 4);
    plot([-0.03*Ltot-1 xg], zs(1) + y1_c*[1 1], '-', 'color', azul, 'linewidth', 2);
    cota_y(xg - dxj, zs(1), y1_c, 'y1 arriba comp.', azul, 'der', 0.6);
    cota_y(xg + dxj, zs(1), y2_c, ifelse_str(libre_c, 'y2 = a', 'y2 bajo comp.'), rojo, 'der', 0.3);
    rot_punto(xg, zs(1) + 1.1*y1_c, sprintf('compuerta a = %.3f', a_cmp), [0 0 0], 'left');
  end
  if ~isempty(H_LAGO_A), rot_linea(-0.03*Ltot-1, zs(1) + H_LAGO_A, sprintf('lago %.3f', zs(1) + H_LAGO_A), [0 0 1], 'left'); end
  if ~isinf(hctrl) && hctrl > 0, rot_linea(1.03*Ltot+1, ze(end) + hctrl, sprintf('lago B %.3f', hctrl), [0 0 1]); end
  xlabel('x (m)');  ylabel('cota (m)   fondo negro, superficie azul');
  title(sprintf('Q=%.3f   yc (rojo)  yn (verde)  resalto (rojo grueso)', Q));
  xlim([-0.03*Ltot-1 1.03*Ltot+1]);  ylim([0 1.25*ytop]);
  leyenda_cotas();                              % rotulos en tabla al costado
  if ~isempty(GUARDAR_PNG), print(GUARDAR_PNG, '-dpng', '-r110'); end
end


%% ========================== CALCULOS SUELTOS =============================
% Despues de correr quedan cargadas: W (perfil real), SG (tramos), J (juntas)
% y las funciones de fun_trapecio.m (Esp, alterno, Mom, conjugado, tau ...).
