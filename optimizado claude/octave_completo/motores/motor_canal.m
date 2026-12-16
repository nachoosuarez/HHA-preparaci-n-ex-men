% =========================================================================
%  motor_canal.m  -  MOTOR (no se corre solo: lo llama FGV.m con source)
%  Canal trapezoidal / rectangular con Q DATO y SIN compuerta.
%  Control aguas abajo (CONTROL, lo decide FGV.m):
%    'yn'    canal muy largo: solo yc, yn y tipo de canal
%    'caida' caida libre en x = L (y = yc ahi si el canal es M)
%    'lago'  lago de tirante H_LAGO_B sobre el fondo en x = L
%  x = 0 al inicio del canal, x = L al final (control). Se integra la FGV
%  desde el control hacia aguas arriba (rama subcritica) hasta llegar a yn.
%  Canal S con lago alto: resalto aguas arriba, donde conj(yn) = S1.
% =========================================================================
1;
source(fullfile(MOTORES, 'fun_trapecio.m'));
function s = llego_a(xp,yp,x1,yobj,yc)
  % true si perfil() corto antes de x1 por tocar yobj (no se usa ie: en la
  % 2a pasada de ode45 el evento cae en el borde y a veces ie sale vacio)
  s = ~isnan(yobj) && abs(xp(end) - x1) > 1e-3 && abs(yp(end) - yobj) < abs(yp(end) - yc);
end

%% ============================== CALCULO =================================
gam = 1000*g;
yc  = tirante_critico(Q,b,m,g);
yn  = tirante_normal(Q,b,m,n,S0);
if isinf(yn),   tipo = 'H/A (sin flujo uniforme)';
elseif yn > yc, tipo = 'M (pendiente suave, uniforme subcritico)';
else            tipo = 'S (pendiente fuerte, uniforme supercritico)'; end
esM = ~isinf(yn) && yn > yc;
esS = ~isinf(yn) && yn <= yc;

xp = [];  yp = [];  ie = [];  nota = '';  curva = '';
x_llega_yn = NaN;  y_ini = NaN;  xr = NaN;  yconj_n = NaN;  Pdis = NaN;
if ~strcmp(CONTROL,'yn')
  x_lejos = 0;                                  % se integra dentro del canal: x = L -> 0
  if strcmp(CONTROL,'caida'), hctrl = -Inf; else hctrl = H_LAGO_B; end
  if esS && hctrl <= yc
    nota = 'canal S: el control de aguas abajo no sube por encima de yc -> llega en yn';
    if strcmp(CONTROL,'caida'), nota = 'canal S: la caida NO controla, el flujo llega en yn al final'; end
  elseif esS
    yconj_n = conjugado(yn,Q,b,m,g,yc);
    if hctrl <= yconj_n
      nota = sprintf('canal S: H_LAGO_B = %.3f < conj(yn) = %.3f -> el resalto se va al LAGO', hctrl, yconj_n);
    else
      [xp,yp,ie] = perfil(hctrl, L, x_lejos, Q,b,m,n,S0,g,yc,yconj_n);
      curva = nombre_curva(hctrl,yn,yc);
      if llego_a(xp,yp,x_lejos,yconj_n,yc)
        xr   = xp(end);
        Pdis = gam*Q*(Esp(yn,Q,b,m,g) - Esp(yconj_n,Q,b,m,g));
      end
      nota = sprintf('canal S con lago alto: %s desde el lago hacia aguas arriba, resalto desde yn', curva);
    end
  else
    % canal M u horizontal/adverso: rama subcritica desde el control
    y0 = max(hctrl, yc*(1 + 1e-3));
    if hctrl <= yc*(1 + 1e-3)
      if strcmp(CONTROL,'caida'), nota = 'caida libre: y = yc en x = L';
      else nota = sprintf('H_LAGO_B = %.3f <= yc: el lago no controla, salida critica (y = yc)', hctrl); end
    else
      nota = sprintf('lago aguas abajo: y = H_LAGO_B = %.3f en x = L', hctrl);
    end
    yobj = NaN;
    if esM
      if abs(y0 - yn)/yn <= TOL_YN, yobj = NaN; x_llega_yn = 0;
      else yobj = yn*(1 + TOL_YN*sign(y0 - yn)); end
    end
    [xp,yp,ie] = perfil(y0, L, x_lejos, Q,b,m,n,S0,g,yc,yobj);
    curva = nombre_curva(y0,yn,yc);
    if llego_a(xp,yp,x_lejos,yobj,yc), x_llega_yn = L - xp(end); end
  end
  if ~isempty(xp)
    [xp,k] = sort(xp);  yp = yp(k);
    if xp(1) <= 0, y_ini = interp1(xp,yp,0);
    elseif ~isnan(x_llega_yn) || ~isnan(xr), y_ini = yn; end
  end
end


%% ========================== RESULTADOS A ENTREGAR ========================
printf('\n==================== RESULTADOS A ENTREGAR ====================\n');
printf(' Datos: Q=%.3f m3/s  b=%.3f m  m=%.2f  S0=%.5f  n=%.4f  g=%.2f\n', Q,b,m,S0,n,g);
printf(' Control aguas abajo: %s', CONTROL);
if ~strcmp(CONTROL,'yn'), printf('  (L = %.1f m)', L); end
if strcmp(CONTROL,'lago'), printf('  H_LAGO_B = %.3f m', H_LAGO_B); end
printf('\n---------------------------------------------------------------\n');
printf(' yc = %.4f m          (Fr = 1)\n', yc);
if isinf(yn), printf(' yn = no existe (S0 <= 0)\n');
else
  [An,Bn,Pn,Rn] = geo(yn,b,m);
  printf(' yn = %.4f m          (Manning)   v = %.3f m/s   Fr = %.3f\n', yn, Q/An, sqrt(froude2(yn,Q,b,m,g)));
  printf('      E(yn) = %.4f m   A = %.4f m2   Rh = %.4f m   tau = %.2f Pa\n', ...
         Esp(yn,Q,b,m,g), An, Rn, tau(yn,Q,b,m,n,g));
end
printf(' Canal tipo %s\n', tipo);
if ~strcmp(CONTROL,'yn')
  printf('---------------------------------------------------------------\n');
  printf(' %s\n', nota);
  if ~isempty(curva)
    printf(' Curva de remanso: %s   (tirante en el control y(L) = %.4f m)\n', curva, yp(end));
  end
  if ~isnan(x_llega_yn)
    printf(' Llega a yn (+-%.0f%%) a %.1f m aguas arriba del final (x = %.1f m)\n', ...
           100*TOL_YN, x_llega_yn, L - x_llega_yn);
  elseif esM && ~isempty(xp)
    printf(' En los %.0f m del canal todavia no llega a yn\n', L);
  end
  if ~isnan(y_ini), printf(' Tirante al inicio del canal (x = 0): y = %.4f m\n', y_ini); end
  if ~isnan(xr)
    printf(' RESALTO a %.1f m aguas arriba del final (x = %.1f m):  yn = %.4f -> %.4f m\n', ...
           L - xr, xr, yn, yconj_n);
    printf(' Potencia disipada en el resalto Pdis = %.2f kW\n', Pdis/1000);
  elseif esS && ~isempty(xp)
    printf(' En los %.0f m del canal la %s no baja hasta conj(yn): el resalto queda aguas arriba del inicio (x < 0)\n', L, curva);
  end
end
if m == 0
  printf('---------------------------------------------------------------\n');
  printf(' FORMULAS CERRADAS (rectangular)\n');
  q = Q/b;
  printf('   q = Q/b = %.4f m2/s    yc = (q^2/g)^(1/3) = %.4f m\n', q, (q^2/g)^(1/3));
  if ~isnan(yconj_n)
    Frn = q/(yn*sqrt(g*yn));
    printf('   Belanger: Fr(yn) = %.3f   conj(yn) = yn/2*(sqrt(1+8 Fr^2) - 1) = %.4f m\n', ...
           Frn, yn/2*(sqrt(1 + 8*Frn^2) - 1));
  end
end
printf('===============================================================\n\n');


%% ======================= JUSTIFICACION (como se hizo) ====================
% Solo explica con los numeros de esta corrida: no cambia ningun resultado.
printf('==================== JUSTIFICACION ============================\n');
Ac = geo(yc,b,m);
printf(' 1) yc: condicion de flujo critico Fr = 1 -> Q^2 B/(g A^3) = 1 (minimo de E).\n');
printf('    yc = %.4f m, Ec = yc + Q^2/(2g Ac^2) = %.4f + %.4f = %.4f m\n', ...
       yc, yc, Q^2/(2*g*Ac^2), Esp(yc,Q,b,m,g));
if isinf(yn)
  printf(' 2) yn: S0 <= 0 -> no existe flujo uniforme (canal H o A).\n');
else
  printf(' 2) yn: flujo uniforme Sf = S0 con Manning, Q = (1/n) A Rh^(2/3) S0^(1/2).\n');
  printf('    yn = %.4f m (A = %.4f m2, Rh = %.4f m) -> %.4f = (1/%.4f)*%.4f*%.4f^(2/3)*%.5f^(1/2)\n', ...
         yn, An, Rn, Q, n, An, Rn, S0);
  printf('    yn %s yc -> canal %s\n', ifelse_str(yn > yc, '>', '<='), tipo);
end
if strcmp(CONTROL,'yn')
  printf(' 3) Canal muy largo sin control: el flujo es uniforme, y = yn en todo el canal.\n');
elseif esS && hctrl <= yc
  printf(' 3) Canal S: el flujo uniforme es supercritico y el control esta AGUAS ARRIBA.\n');
  printf('    El control de aguas abajo (%s) no supera yc: no puede influir hacia\n', ...
         ifelse_str(strcmp(CONTROL,'caida'), 'caida libre', sprintf('lago %.3f m', hctrl)));
  printf('    aguas arriba. El canal lleva yn = %.4f m hasta el final.\n', yn);
elseif esS
  printf(' 3) Canal S con lago alto (%.3f m > yc): se compara con CANTIDAD DE MOVIMIENTO.\n', hctrl);
  printf('    Conjugado de yn (M(yn) = M(y2)): conj(yn) = %.4f m.\n', yconj_n);
  if hctrl <= yconj_n
    printf('    H_LAGO_B <= conj(yn): el lago no sostiene el resalto en el canal,\n');
    printf('    el resalto se forma en el lago. En el canal y = yn.\n');
  else
    printf('    H_LAGO_B > conj(yn): el resalto entra al canal. Desde el lago se integra\n');
    printf('    FGV dy/dx = (S0 - Sf)/(1 - Fr^2) hacia aguas arriba (rama subcritica,\n');
    printf('    curva %s) hasta que y = conj(yn).\n', curva);
    if ~isnan(xr)
      printf('    Resalto en x = %.2f m: yn = %.4f -> %.4f m. Se conserva M, se pierde E:\n', xr, yn, yconj_n);
      printf('    dE = %.4f - %.4f = %.4f m;  Pdis = gamma Q dE = %.2f kW\n', ...
             Esp(yn,Q,b,m,g), Esp(yconj_n,Q,b,m,g), Esp(yn,Q,b,m,g) - Esp(yconj_n,Q,b,m,g), Pdis/1000);
    else
      printf('    En los %.0f m del canal no se llega a conj(yn): el resalto queda aguas arriba de x = 0.\n', L);
    end
  end
else
  printf(' 3) Canal %s: flujo subcritico, control AGUAS ABAJO (x = L = %.1f m).\n', ...
         ifelse_str(esM, 'M', 'H/A'), L);
  if hctrl <= yc*(1 + 1e-3)
    printf('    %s -> en x = L el tirante es yc = %.4f m (seccion de control).\n', ...
           ifelse_str(strcmp(CONTROL,'caida'), 'Caida libre', sprintf('H_LAGO_B = %.3f <= yc', hctrl)), yc);
  else
    printf('    H_LAGO_B = %.3f > yc -> la superficie empalma con el lago: y(L) = %.4f m.\n', hctrl, hctrl);
  end
  printf(' 4) Dentro del canal no se conserva E: se integra FGV dy/dx = (S0 - Sf)/(1 - Fr^2),\n');
  printf('    Sf por Manning, desde x = L hacia aguas arriba. Curva %s.\n', curva);
  if ~isnan(x_llega_yn)
    printf('    Llega a yn (+-%.0f%%) a %.1f m del final; aguas arriba sigue uniforme.\n', 100*TOL_YN, x_llega_yn);
  end
  if ~isnan(y_ini), printf('    Tirante en x = 0: y = %.4f m.\n', y_ini); end
end
printf('===============================================================\n\n');


%% =============================== GRAFICO ================================
if true
  azul = [0 0.30 0.75];  rojo = [0.85 0 0];  verde = [0 0.55 0];
  if strcmp(CONTROL,'yn'), L = 100; end          % canal muy largo: tramo ilustrativo
  if isempty(xp)                                 % canal muy largo, o canal S que llega en yn
    xa = 0;  xs = [0; L];  ys = [yn; yn];
    if isinf(yn), ys = [yc; yc]; end
  else
    xa = min(xp(1), 0);  xs = xp;  ys = yp;
    if ~isnan(xr)                                % resalto: yn antes, S1 despues
      xs = [xa; xr; xp];  ys = [yn; yn; yp];
    elseif esM && ~isnan(x_llega_yn) && xa < xp(1)
      xs = [xa; xp];  ys = [yn; yp];
    end
  end
  ytop = 1.3*max([ys(:); yc; yn(~isinf(yn))]);
  figure('name','Perfil FGV - canal sin compuerta'); hold on; grid on; box on;
  plot(xs, ys, '-', 'color', azul, 'linewidth', 2);
  plot([xa L], [yc yc], '--', 'color', rojo, 'linewidth', 1);
  if ~isinf(yn), plot([xa L], [yn yn], '--', 'color', verde, 'linewidth', 1); end
  if ~isnan(xr), plot([xr xr], [yn yconj_n], '-', 'color', rojo, 'linewidth', 3); end
  if strcmp(CONTROL,'lago'), plot([L L*1.03+1], [H_LAGO_B H_LAGO_B], 'b-', 'linewidth', 3); end
  if strcmp(CONTROL,'caida'), plot([L L], [0 ytop], 'k:', 'linewidth', 1); end
  if xa < 0, plot([0 0], [0 ytop], 'k:', 'linewidth', 1); end
  % ---- cotas de tirantes en los puntos importantes ----
  source(fullfile(MOTORES, 'fun_dibujo.m'));
  gris = [0.25 0.25 0.25];
  rot_linea(L, yc, sprintf('yc = %.3f', yc), rojo);
  if ~isinf(yn), rot_linea(xa + 0.01*(L - xa), yn, sprintf('yn = %.3f', yn), verde, 'left'); end
  if isempty(xp)
    cota_y(0.5*L, 0, ys(1), ifelse_str(isinf(yn), 'yc', 'y = yn'), azul);
  else
    if ~isnan(y_ini) && ~(~isnan(xr) && xr <= 0), cota_y(0, 0, y_ini, 'y(x=0)', azul, 'der'); end
    cota_y(xp(end), 0, yp(end), sprintf('y(x=%.0f)', xp(end)), azul, 'izq');      % control
    if xp(1) > 0 && isnan(xr)                                    % ahi la curva ya llego a yn
      cota_y(xp(1), 0, yp(1), sprintf('llega a yn (x=%.1f)', xp(1)), gris, 'izq');
    end
    if ~isnan(xr)                                                % resalto: DOS tirantes en x = xr
      cota_y(xr, 0, yn,       'y1', rojo, 'izq');
      cota_y(xr, 0, yconj_n,  'y2', rojo, 'der');
      rot_punto(xr, yconj_n, sprintf('resalto x = %.1f m ', xr), rojo, 'right');
    end
  end
  if strcmp(CONTROL,'lago'), rot_linea(L*1.03+1, H_LAGO_B, sprintf('lago %.3f', H_LAGO_B), [0 0 1]); end
  xlabel('x (m)   [inicio del canal x = 0, control en x = L]');
  ylabel('tirante y (m)');
  title(sprintf('Q=%.2f  yc=%.3f (rojo)  yn=%.3f (verde)  %s', Q, yc, yn, curva));
  xlim([xa - 0.04*(L - xa) L*1.03+1]); ylim([0 ytop]);
  leyenda_cotas();                              % rotulos en tabla al costado
  if ~isempty(GUARDAR_PNG), print(GUARDAR_PNG, '-dpng', '-r110'); end
end


%% ========================== CALCULOS SUELTOS =============================
% Despues de correr quedan cargadas las funciones (ver fun_trapecio.m):
%   Esp(y,Q,b,m,g)  alterno(E,Q,b,m,g,yc,'sub')  conjugado(y,Q,b,m,g,yc)
%   Mom(y,Q,b,m,g)  tau(y,Q,b,m,n,g)
