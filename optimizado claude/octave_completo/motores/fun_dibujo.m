% =========================================================================
%  fun_dibujo.m  -  MOTOR (no se corre solo: lo cargan los motores con source)
%  Helpers de dibujo para los perfiles de FGV: cotas de tirante y rotulos.
% =========================================================================
1;
function cota_y(x, zb, y, etq, col, lado, fy)
  % Cota vertical de un tirante en x: linea fondo -> superficie, triangulo en
  % la superficie y rotulo "etq = y" a media altura.
  %   zb   : cota del fondo en x (0 si el grafico es de tirantes)
  %   lado : 'der' (texto a la derecha de la cota) o 'izq'
  %   fy   : altura del rotulo como fraccion de y (0.5 por defecto)
  % Cuando en un mismo x hay DOS tirantes (resalto, compuerta, escalon), se
  % llama dos veces: el de aguas arriba con 'izq' y el de aguas abajo con 'der'.
  if nargin < 6 || isempty(lado), lado = 'der'; end
  if nargin < 7 || isempty(fy), fy = 0.5; end
  if any(isnan([x zb y])) || any(isinf([x zb y])) || y <= 0, return; end
  plot([x x], [zb zb+y], '-', 'color', col, 'linewidth', 1.2);
  plot(x, zb+y, 'v', 'color', col, 'markerfacecolor', col, 'markersize', 5);
  plot(x, zb,   '^', 'color', col, 'markerfacecolor', col, 'markersize', 3);
  if strcmp(lado,'der'), s = ['  ' etq sprintf(' = %.3f', y)]; ha = 'left';
  else                   s = [etq sprintf(' = %.3f', y) '  ']; ha = 'right'; end
  text(x, zb + fy*y, s, 'color', col, 'horizontalalignment', ha, ...
       'verticalalignment', 'middle', 'fontsize', 8, 'fontweight', 'bold');
end
function rot_linea(x, yv, txt, col, ha)
  % rotulo chico sobre una linea horizontal (yc, yn, lago), apoyado en x
  if nargin < 5, ha = 'right'; end
  if any(isnan([x yv])) || any(isinf([x yv])), return; end
  text(x, yv, txt, 'color', col, 'horizontalalignment', ha, ...
       'verticalalignment', 'bottom', 'fontsize', 7);
end
function rot_punto(x, yv, txt, col, ha)
  % rotulo arriba de un punto (ej. "resalto x = 12.3 m" sobre el y2)
  if nargin < 5, ha = 'center'; end
  if any(isnan([x yv])), return; end
  text(x, yv, txt, 'color', col, 'horizontalalignment', ha, ...
       'verticalalignment', 'bottom', 'fontsize', 8);
end
