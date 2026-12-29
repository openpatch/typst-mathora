#!/usr/bin/env python3
"""Verify that unsafe or ambiguous mathematical results stop compilation."""

import argparse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import subprocess
import tempfile


CASES = [
    ("Widerspruch", "#steckbrief(punkt(0, 1), punkt(0, 2))", "widersprechen sich"),
    ("Fehlende Bedingungen", "#steckbrief(punkt(0, 1))", "nicht eindeutig"),
    ("Falscher Hochpunkt", "#steckbrief(grad: 2, hochpunkt(0, 0), punkt(1, 1))", "Hochpunkt konnte nicht bestätigt"),
    ("Stationärer Wendepunkt als Extremum", "#steckbrief(grad: 3, extrempunkt(0, 0), punkt(1, 1), kruemmung(0))", "Extrempunkt konnte nicht bestätigt"),
    ("Kein Krümmungswechsel", "#steckbrief(grad: 4, wendepunkt(0, 0), steigung(0, 0), punkt(1, 1), steigung(1, 4))", "Wendepunkt konnte nicht bestätigt"),
    ("Niedrigerer Grad", "#steckbrief(grad: 3, punkt(0, 0), steigung(0, 0), kruemmung(0, k: 2), punkt(1, 1))", "niedrigeren Grades"),
    ("Mehrere Lösungen", "#loese(($x^2 = 1$,))", "mehrere Lösungen"),
    ("Indizes verschwinden", "#nullstellen(funktion($x_1 + 2 x_2$))", "Indizes wie x_1"),
    ("Offener Parameter", "#nullstellen(funktion($x^2 - a$))", "festgelegten reellen Koeffizienten"),
    ("Pol im Integrationsintervall", "#integral(funktion($1/x$), -1, 1)", "ohne Definitionslücken"),
    ("Gekürzte Definitionslücke", "#integral(funktion($(x^2 - 1)/(x - 1)$), 0, 2)", "ohne Definitionslücken"),
    ("Identische Flächen mit Polstelle", "#let f = funktion($1/x$)\n#flaechendaten(f, zwischen:f, von:-1, bis:1)", "ohne Definitionslücken"),
    ("Gekürzte Wurzelbeschränkung", "#flaechendaten(funktion($sqrt(x)$), zwischen:funktion($sqrt(x)+1$), von:-1, bis:1)", "ohne Definitionslücken"),
    ("Wert an einer Definitionslücke", "#wert(funktion($(x^2 - 1)/(x - 1)$), 1)", "nicht definiert"),
    ("Komplexer Funktionswert", "#wert(funktion($sqrt(x)$), -1)", "endliche reelle Zahl"),
    ("Falsche Probe", "#pruefe(1, 2)", "Probe ist fehlgeschlagen"),
    ("Unendlich viele Nullstellen", "#nullstellen(funktion($0$))", "unendlich viele Nullstellen"),
    ("Vertauschte Flächengrenzen", "#flaeche(funktion($x$), 1, -1)", "von <= bis"),
    ("Leeres Mittelwertintervall", "#mittelwert(funktion($x$), 1, 1)", "von < bis"),
    ("Punkt ohne y", "#punkt(1)", "Bitte x und y angeben"),
    ("Alte Schreibweise y:", "#hochpunkt(1, y: 2)", "ohne Namen wie y:"),
    ("Punkt mit drei Koordinaten", "#tiefpunkt((1, 2, 3))", "genau zwei Koordinaten"),
    ("Kein Punkt an der Stelle", "#extrempunkte(funktion($x^2$), bei: 3)", "liegt kein Extrempunkt"),
    ("Falsche Art an der Stelle", "#extrempunkte(funktion($x^2$), art: \"Hochpunkt\", bei: 0)", "liegt kein Hochpunkt"),
    ("Vorzeichen mit Parameter", "#zeige(schar($x^2 - a x$, parameter: ($a$,)), an: 1, vorzeichen: true)", "hängt noch von einem Parameter ab"),
    ("Runden ohne Stelle", "#zeige(funktion($x^2$), stellen: 2)", "brauchen eine Stelle"),
    ("Bedingungen ohne Steckbrief", "#bedingungen(funktion($x^2$))", "Ergebnis von steckbrief"),
    ("Falscher Zeichnungspunkt", '#import "/plot2d.typ" as p\n#p.pruefe(funktion($x^2$), punkte: ((2, 5),))', "Punktkoordinaten gehören nicht"),
    ("Unsichtbarer Pflichtpunkt", '#import "/plot2d.typ" as p\n#p.pruefe(funktion($x$), x-bereich: (0,1), punkte: ((2,2),))', "außerhalb des x-Fensters"),
    ("Falsche Achse", '#import "/plot2d.typ" as p\n#p.diagramm(x-beschriftung:$t$,{p.graph(funktion($x^2$))})', "Achsenbeschriftung passt nicht"),
    ("Graph durch Polstelle", '#import "/plot2d.typ" as p\n#p.diagramm({p.graph(funktion($1/x$))})', "ohne Definitionslücken"),
    ("Negativer Gitterschritt", '#import "/plot2d.typ" as p\n#p.diagramm(x-schritt:-1,{p.graph(funktion($x$))})', "positiv und endlich"),
    ("Ungesicherte Nullstellensammlung", '#numerische-nullstelle(funktion($(x-1)^2$),intervall:(0,2))', "nicht als monotones Isolationsintervall"),
    ("Nichtmonotone Umkehrung", '#umkehrfunktion(funktion($x^2$),bereich:(-1,1))', "auf einer Seite des Scheitels"),
    ("Asymptotische Sättigung", '#zeitpunkt(begrenztes-wachstum(grenze:100,rate:1),100)', "nicht zu einer eindeutigen endlichen Zeit"),
    ("Ausgeschlossener Parameter", '#einsetzen(schar($x/a$,annahmen:(a:"ungleich-null")),parameter:(a:0))', "widerspricht den Scharannahmen"),
    ("Nullvektor", '#import "/geometrie.typ" as g\n#g.gerade(richtung:(0,0,0))', "Nullvektor"),
    ("Fehlende Körpermaße", '#import "/geometrie.typ" as g\n#g.koerper("quader",a:3,b:4)', "Körpermaße fehlen"),
    ("Kollineare Ebene", '#import "/geometrie.typ" as g\n#g.ebene-durch((0,0,0),(1,1,1),(2,2,2))', "Nullvektor"),
    ("Paralleler Schattenstrahl", '#import "/geometrie.typ" as g\n#g.schattenpunkt((1,2,3),g.koordinatenebene(),richtung:(1,0,0))', "keinen eindeutigen Schnitt"),
    ("Schatten vor dem Punkt", '#import "/geometrie.typ" as g\n#g.schattenpunkt((1,2,3),g.koordinatenebene(),lichtquelle:(1,2,2))', "entgegen der Strahlrichtung"),
    ("Widersprüchliche Vierfeldertafel", '#import "/stochastik.typ" as s\n#s.vierfelder(ab:10,a-nicht-b:20,nicht-a-b:30,nicht-a-nicht-b:40,gesamt:101)', "widersprüchlich"),
    ("Bedingung unmöglich", '#import "/stochastik.typ" as s\n#s.wahrscheinlichkeit(s.vierfelder(ab:0,a-nicht-b:1,nicht-a-b:0,nicht-a-nicht-b:1),ereignis:"A",gegeben:"B")', "Wahrscheinlichkeit 0"),
    ("Negative Häufigkeit", '#import "/stochastik.typ" as s\n#s.haeufigkeiten(werte:(1,2),anzahl:(1,-1))', "nichtnegative ganze Zahlen"),
    ("Falsche Wahrscheinlichkeitssumme", '#import "/stochastik.typ" as s\n#s.verteilung(werte:(1,2),wahrscheinlichkeiten:(0.2,0.5))', "exakt zu 1"),
    ("Mehrere Binomialereignisse", '#import "/stochastik.typ" as s\n#s.wahrscheinlichkeit(s.binomial(),genau:3,mindestens:2)', "Genau eine Ereigniswahl"),
    ("Unmögliche Mindestzahl", '#import "/stochastik.typ" as s\n#s.mindestversuche(p:0,sicherheit:0.9)', "Ziel ist mit p = 0 unmöglich"),
    ("Endliche Sicherheit 1", '#import "/stochastik.typ" as s\n#s.mindestversuche(p:0.5,sicherheit:1)', "endlichem n nicht erreichbar"),
    ("Laplace-Bedingung", '#import "/stochastik.typ" as s\n#s.sigma-intervall(s.binomial(n:5,p:0.5))', "Laplace-Bedingung"),
    ("Falsche Dimension", '#import "/ergebnisse.typ" as e\n#e.umrechnen(1,von:"cm",nach:"cm²")', "unterschiedliche Dimensionen"),
    ("Monat ohne Konvention", '#import "/ergebnisse.typ" as e\n#e.umrechnen(1,von:"monat",nach:"d")', "Tageskonvention"),
    ("Doppeltes Kriterium", '#import "/unterricht.typ" as u\n#u.aufgabe([],steckbrief(grad:1,punkt(0,1),punkt(1,2)),kriterien:(u.kriterium("a","probe"),u.kriterium("a","probe")))', "nur einmal registriert"),
]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--package-cache-path")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]

    with tempfile.TemporaryDirectory(prefix="mathora-error-tests-") as directory:
        def check(item):
            index, (name, source, expected) = item
            command = ["typst", "compile", "--root", str(root)]
            if args.package_cache_path:
                command += ["--package-cache-path", args.package_cache_path]
            command += ["-", str(Path(directory) / f"{index}.pdf")]
            result = subprocess.run(
                command,
                input='#import "/analysis.typ": *\n' + source,
                capture_output=True,
                text=True,
                timeout=120,
                check=False,
            )
            if result.returncode == 0 or expected not in result.stderr:
                return f"FAIL {name}: expected {expected!r}\n{result.stderr}"
            return None

        with ThreadPoolExecutor(max_workers=4) as pool:
            errors = [error for error in pool.map(check, enumerate(CASES)) if error]
    if errors:
        raise SystemExit("\n".join(errors))
    print(f"{len(CASES)} Fehlerfälle korrekt abgefangen.")


if __name__ == "__main__":
    main()
