"""Prueba de los 3 supercodigos HHA con el examen Febrero 2026 (+ alcantarilla 2020 feb).
Uso: python correr.py <caso> [<caso> ...]   (sin args: lista los casos)
Inyecta un bloque de datos al final de EDITAR ACA (pisa las asignaciones),
agrega codigo opcional al final, corre octave-cli sin GUI, guarda <caso>.txt/.png aca.
"""
import pathlib, re, subprocess, sys

OCT = r"C:\Octave\Octave-5.2.0\mingw64\bin\octave-cli.exe"
DIR = pathlib.Path(r"C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\octave")
OUT = pathlib.Path(__file__).resolve().parent
ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]|\x1b[=>]|\f")

FGV_BASE = "b=5.5; m=1; D=[]; S0=0.001; n=0.012; g=9.81; TAU_MAX=[]; H_LAGO_A=[]; H_LAGO_B=[];\n"
BOMB_BASE = (
    "NB=1; CONFIG=[]; B={}; B{1}.Q=[0 .05 .1 .15 .2 .25]; B{1}.H=[53 51 48 43 37 30];\n"
    "B{1}.eta=[50 63 70 73 71 67]; B{1}.NPSHr=[5 6 7.8 10 13.7 20];\n"
    "z1=-1; p1=[]; Ls=25; Ds=0.35; ks=4; eps_s=0.05e-3; zB=0;\n"
    "z2=9; Li=2500; Di=0.35; ki=8; kv=0; eps_i=0.05e-3; K_SAL=0; D_TOBERA=[];\n"
    "Q_OBJETIVO=[]; INCOGNITA='kv'; MANOMETROS=[]; D_MAN=[]; g=9.81; rho=1000; nu=1e-6; HATM_PV=10.09;\n"
)
ALC_BASE = (
    "D=[]; B_alc=2; H_alc=1.5; Ntubos=1; n_alc=0.013; L_alc=20; S0_alc=0.003; rD=0.02;\n"
    "b_can=3.5; m_can=0; n_can=0.009; S0_can=0.0003; g=9.8;\n"
)
CAUCE_BASE = "b=3.5; m=0; D=[]; S0=0.0003; n=0.009; g=9.8; A_COMPUERTA=[]; TAU_MAX=[]; H_LAGO_A=[];\n"

# y(-500) aguas arriba de la compuerta con la abertura que se resolvio (y1 = tirante en la compuerta)
EXTRA_Y500 = r"""
[xs, ys] = perfil(y1, 0, -500, Q, b, m, n, S0, g, yc);
printf('\n[PRUEBA] y en x = %.1f m (500 m aguas arriba de la compuerta) = %.4f m\n', xs(end), ys(end));
"""
# P3: tirante en la compuerta tal que y(-500) = 1.8, y su abertura (alterno supercritico)
EXTRA_P3 = r"""
function ye = y_en_500(yg, Q, b, m, n, S0, g, yc)
  [xx, yy] = perfil(yg, 0, -500, Q, b, m, n, S0, g, yc);  ye = yy(end);
end
F = @(yg) y_en_500(yg, Q, b, m, n, S0, g, yc) - 1.8;
yg = fzero(F, [yn*1.02 4]);
amin = alterno(Esp(yg,Q,b,m,g), Q, b, m, g, yc, 'sup');
printf('\n[PRUEBA P3] y en la compuerta con y(-500)=1.8 : %.4f m   E = %.4f m\n', yg, Esp(yg,Q,b,m,g));
printf('[PRUEBA P3] abertura minima a = alterno sup de E = %.4f m\n', amin);
"""
EXTRA_BOMB_P3 = r"""
Pz = P; Pz.p2 = 0;
fn = @(q) HATM_PV + instalacion(q,Pz).HA - zB - NPSHrb(B{1},q);
Qlim = fzero(fn, [0.05 0.24]);
I = instalacion(Qlim, Pz);
z2eq = Pz.z2 + Hb(B{1},Qlim) - I.Hm;
printf('\n[PRUEBA P3] Qlim (NPSHd = NPSHr) = %.4f m3/s   H = %.3f m   NPSHr = %.3f m\n', Qlim, Hb(B{1},Qlim), NPSHrb(B{1},Qlim));
printf('[PRUEBA P3] z2 equivalente = %.4f m  -> Pi_min = gam*(z2eq - 9) = %.0f Pa\n', z2eq, 9.81*1000*(z2eq-9));
"""

CASOS = {
    # ---------------- FGV, Ej. 1 ----------------
    "fgv_p1": ("FGV.m", "Q=[]; " + FGV_BASE + "A_COMPUERTA=[]; L=4000; H_LAGO_A=1.5;\n", ""),
    "fgv_p2": ("FGV.m", "Q=QQ; " + FGV_BASE + "A_COMPUERTA=0.8; L=800; L_ARRIBA=3200;\n", EXTRA_Y500),
    "fgv_p3": ("FGV.m", "Q=QQ; " + FGV_BASE + "A_COMPUERTA=0.8; L=800; L_ARRIBA=3200;\n", EXTRA_P3),
    "fgv_p3chk": ("FGV.m", "Q=QQ; " + FGV_BASE + "A_COMPUERTA=AA; L=800; L_ARRIBA=3200;\n", EXTRA_Y500),
    # ---------------- Bombas, Ej. 4 ----------------
    "bomb_p1a": ("Bombas.m", BOMB_BASE + "p2=100;\n", ""),
    "bomb_p1b": ("Bombas.m", BOMB_BASE + "p2=300;\n", ""),
    "bomb_p2": ("Bombas.m", BOMB_BASE + "p2=0; Q_OBJETIVO=0.11; INCOGNITA='z2';\n", ""),
    "bomb_p3": ("Bombas.m", BOMB_BASE + "p2=0;\n", EXTRA_BOMB_P3),
    # ---------------- Alcantarilla, 2020 feb Ej. 1 ----------------
    "cauce_p2": ("FGV.m", "Q=10; " + CAUCE_BASE + "L=200; H_LAGO_B=1.55;\n", ""),
    "alc_p2": ("Alcantarilla.m", "Q=10; Y1=[]; H4=H4V; " + ALC_BASE, ""),
    "cauce_p3": ("FGV.m", "Q=QQ; " + CAUCE_BASE + "L=200; H_LAGO_B=1.25;\n", ""),
    "alc_p3": ("Alcantarilla.m", "Q=[]; Y1=2.45; H4=H4V; " + ALC_BASE, ""),
}


def correr(caso, subs):
    script, bloque, extra = CASOS[caso]
    for k, v in subs.items():
        bloque = bloque.replace(k, v)
    txt = (DIR / script).read_text(encoding="utf-8")
    i0 = txt.index("%% ============================ EDITAR ACA")
    i1 = txt.index("%% ========================================================================", i0)
    bloque += f"GUARDAR_PNG = '';\n"
    tmp = DIR / f"zz_{caso}.m"
    tmp.write_text(txt[:i1] + "% --- bloque de la prueba ---\n" + bloque + txt[i1:] + "\n" + extra, encoding="utf-8")
    png = (OUT / f"{caso}.png").as_posix()
    ev = (f"graphics_toolkit('gnuplot'); set(0,'defaultfigurevisible','off'); cd('{DIR.as_posix()}'); "
          f"try, zz_{caso}; print('{png}','-dpng','-r90'); catch e, disp(['ERROR: ' e.message]); end")
    try:
        r = subprocess.run([OCT, "--no-gui", "--quiet", "--eval", ev], capture_output=True,
                           text=True, encoding="utf-8", errors="replace", timeout=600)
    finally:
        tmp.unlink(missing_ok=True)
    out = ANSI.sub("", r.stdout + r.stderr)
    (OUT / f"{caso}.txt").write_text("BLOQUE CARGADO:\n" + bloque + "\nSALIDA:\n" + out, encoding="utf-8")
    print(f"########## {caso}\n{out}")


if __name__ == "__main__":
    args = sys.argv[1:]
    if not args:
        print("casos:", ", ".join(CASOS)); sys.exit()
    subs = {}
    for a in args:
        if "=" in a:
            k, v = a.split("=", 1); subs[k] = v
    for a in args:
        if "=" not in a:
            correr(a, subs)
