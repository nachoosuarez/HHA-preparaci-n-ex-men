"""Prueba de EventosExtremos_HHA.xlsx con el Ej. 2 de Febrero 2026.
Copia la planilla aca, carga SOLO las celdas azules por COM de Excel, recalcula y lee las salidas.
El original en 'optimizado claude' no se toca.
"""
import pathlib, shutil, sys
import win32com.client as w32

SRC = pathlib.Path(r"C:\Users\User\Desktop\01-CLAUDE\HHA CLAUDE\optimizado claude\EventosExtremos_HHA.xlsx")
OUT = pathlib.Path(__file__).resolve().parent
DST = OUT / "EventosExtremos_HHA_2026feb_ej2.xlsx"
shutil.copy2(SRC, DST)

ENTRADAS = {
    "1 CUENCA": {
        "B5": 8.9, "B6": 3.715, "B7": 80, "B8": 5.7, "B9": "D", "B10": 98, "B11": 10,
        "B12": None, "B13": 1, "B14": "II",
        "A18": "Pastizal, condicion buena", "B18": 100, "D18": 80, "E18": 0.38,
        "B29": None, "B30": "crecimiento",
    },
    "2 RACIONAL": {"B5": None},
    "5 TR INVERSO": {"B16": 24, "B17": 7, "B18": "SI"},
    "6 OBSERVADO": {
        "B4": 7, "B5": "II", "B6": 38, "B7": "crecimiento", "S41": "SI", "B49": None, "B58": None,
        **{f"B{16+i}": p for i, p in enumerate([1, 3, 7, 10, 12, 24, 10, 8, 5, 3, 1, 1])},
        **{f"B{28+i}": None for i in range(12)},
    },
}

SALIDAS = {
    "1 CUENCA": ["B22", "B23", "B24", "B31", "B32", "B35", "B36", "B37", "D37", "B38", "B41", "B42", "B43", "B44"],
    "2 RACIONAL": [f"{c}{r}" for r in range(4, 20) for c in "AB"],
    "3 NRCS": [f"{c}{r}" for r in range(22, 40) for c in "AB"],
    "4 ADOPTAR": ["B4", "B7", "B8", "B10", "D10"],
    "5 TR INVERSO": ["B19", "B20", "B21", "B22", "B23", "B24", "B25"],
    "6 OBSERVADO": ["B8", "B9", "B10", "B11", "B12", "G12", "B43", "B44", "B45", "B46",
                    "B50", "B51", "B52", "B53", "B54", "B55", "B59", "B60", "B61", "B62", "B63", "E66"],
}

xl = w32.DispatchEx("Excel.Application")
xl.Visible = False
xl.DisplayAlerts = False
try:
    wb = xl.Workbooks.Open(str(DST))
    for hoja, celdas in ENTRADAS.items():
        ws = wb.Worksheets(hoja)
        for ref, v in celdas.items():
            ws.Range(ref).Value = "" if v is None else v
            if v is None:
                ws.Range(ref).ClearContents()
    xl.CalculateFull()
    for hoja, celdas in SALIDAS.items():
        ws = wb.Worksheets(hoja)
        print(f"===== {hoja}")
        for ref in celdas:
            v = ws.Range(ref).Value
            if v is not None and v != "":
                print(f"  {ref:5s} {v}")
    # hietograma de diseno (hoja 3) y tabla de Tr por duracion (hoja 6)
    ws = wb.Worksheets("3 NRCS")
    print("===== 3 NRCS filas 7-21 (hietograma de diseno)")
    for r in range(7, 22):
        fila = [ws.Cells(r, c).Value for c in range(1, 13)]
        if any(x not in (None, "") for x in fila):
            print(" ", r, [round(x, 3) if isinstance(x, float) else x for x in fila])
    ws = wb.Worksheets("6 OBSERVADO")
    print("===== 6 OBSERVADO bloques (B..K) y Tr por duracion (M..S)")
    for r in range(16, 28):
        a = [ws.Cells(r, c).Value for c in range(2, 12)]
        b = [ws.Cells(r, c).Value for c in range(13, 20)]
        f = lambda L: [round(x, 3) if isinstance(x, float) else x for x in L]
        print(" ", r, f(a), "|", f(b))
    wb.Save()
    wb.Close(False)
finally:
    xl.Quit()
print("guardado:", DST)
