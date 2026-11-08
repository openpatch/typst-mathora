# Mathora

Mathora hilft beim Erstellen von Mathematikaufgaben, Klausuren und Lösungen in
Typst. Analysis, Algebra, Geometrie und Stochastik berechnen Ergebnisse aus
gemeinsamen Vorgaben und liefern kurze Lösungen, auswählbare Bewertungsschritte
und Musterwege. Zeichnungen verwenden dieselben Daten und prüfen wichtige Punkte.

Die vollständige [Lehrerreferenz](API.md) beschreibt die Helfer und ihre
Voraussetzungen. [Kapitelbeispiele](examples/kapitel.typ) decken alle sechs
Themenbereiche ab; die [gemischte Klausur](examples/klausur.typ)
verbindet Funktionsanalyse, Gerade–Ebene und Binomialmodell mit Assessio.

## Eine Steckbriefaufgabe in Schulbuchsprache

```typst
#import "@local/mathora:0.1.0": analysis
#import analysis: steckbrief, punkt, steigung, kruemmung, loesung, rechenweg

#let f = steckbrief(grad: 3,
  punkt(0, 10),
  steigung(0, 0),
  punkt(20, 5),
  kruemmung(20),
)

#loesung(f) // Nur die fertige Funktionsgleichung.
// #rechenweg(f) // Stattdessen mit Bedingungen, Gleichungssystem und Probe.
```

Das erzeugt die Funktion `x³/3200 − 3x²/160 + 10` und auf Wunsch die Bedingungen,
den Ansatz und das Gleichungssystem in Schulschreibweise. Ableitungen,
Einsetzen, Lösen und die Probe erledigt Mathora. Die Koeffizienten sind als
`f.koeffizienten.a`, `f.koeffizienten.b` usw. verfügbar.

Die Reihenfolge der Koeffizienten beginnt mit der höchsten vorkommenden Potenz.
Ein kubischer Ansatz verwendet also a, b, c, d. `grad` bezeichnet den tatsächlichen
Grad; eine Lösung mit verschwindendem führenden Koeffizienten wird gemeldet.

`analysis.loesung(f)` zeigt ausschließlich die fertige Funktionsgleichung,
standardmäßig als abgesetzte Formel. Es verwendet den Namen und die Variable
der Funktion und funktioniert auch mit `funktion`, `ableitung`, `tangente`
und `stammfunktion`. `analysis.loesung(f, block: false)` setzt die Gleichung
im Fließtext. Die Berechnung und ihre Prüfungen bleiben dieselben; nur die
Ausgabe wird kürzer. Für ein Gleichungssystem verwenden Sie weiterhin
`loesungstabelle`.

| Bedingung | Bedeutung |
| --- | --- |
| `punkt(2, 5)` | f(2) = 5 |
| `nullstelle(2)` | f(2) = 0 |
| `steigung(2, -1.5)` | f′(2) = −1,5 |
| `kruemmung(2)` | f″(2) = 0 |
| `kruemmung(2, k: 3)` | f″(2) = 3 |
| `hochpunkt(2, y: 5)` | Punkt und stationäre Stelle; Hochpunkt wird geprüft |
| `tiefpunkt(2, y: 5)` | Punkt und stationäre Stelle; Tiefpunkt wird geprüft |
| `extrempunkt(2, y: 5)` | Punkt und stationäre Stelle; Extremum wird geprüft |
| `wendepunkt(2, y: 5)` | Punkt und f″(2) = 0; Krümmungswechsel wird geprüft |
| `sattelpunkt(2, y: 5)` | Punkt, f′(2) = f″(2) = 0; Sattelpunkt wird geprüft |

Bei Hoch-, Tief-, Extrem-, Wende- und Sattelpunkten kann `y` entfallen, wenn
nur die Stelle bekannt ist. `kruemmung(2)` fordert ausschließlich f″(2) = 0.
`wendepunkt(2)` fordert zusätzlich einen tatsächlichen Krümmungswechsel.

```typst
#let g = analysis.steckbrief(grad: 3,
  analysis.hochpunkt(0, y: 3),
  analysis.tiefpunkt(4, y: -1),
)
```

Für einen symmetrischen Ansatz gibt es `symmetrie: "y-achse"` (gerade Potenzen)
und `symmetrie: "ursprung"` (ungerade Potenzen). Nicht ausreichende,
widersprüchliche oder geometrisch falsche Bedingungen stoppen die Übersetzung
mit einer Fehlermeldung. Die Anzahl der Bedingungen allein garantiert keine
eindeutige Lösung.

## Funktionen untersuchen und Ergebnisse prüfen

```typst
#let f = analysis.funktion($x^3 - 3x + 2$)
#let df = analysis.ableitung(f)
#let F = analysis.stammfunktion(f)

$ f'(x) = #df.formel $
$ f(2) = #analysis.wert(f, 2) $
$ N = #analysis.loesungsmenge(analysis.nullstellen(f)) $
#analysis.punkttabelle(analysis.extrempunkte(f))
#analysis.punkttabelle(analysis.wendepunkte(f))
$ integral_0^2 f(x) dif x = #analysis.integral(f, 0, 2) $

// Führt eine Probe durch und gibt nichts im Dokument aus.
#analysis.pruefe(analysis.wert(f, 2), 4)
```

| Helfer | Ergebnis |
| --- | --- |
| `funktion($...$, variable: $x$, name: $f$)` | Funktion mit `.formel`, `.graph`, `.name` und `.variable` |
| `loesung(f, block: true)` | Nur die fertige Funktionsgleichung, mit dem gespeicherten Namen und der Variable |
| `ableitung(f, ordnung: 2)` | Neue Funktion für f″ |
| `wert(f, 2)` | Exakter Wert als darstellbare Mathematik |
| `zahl(f, 2)` | Näherungswert als Typst-Zahl |
| `nullstellen(f, intervall: (-2, 2))` | Array reeller Stellen, aufsteigend, ohne Wiederholungen |
| `loesungsmenge(nullstellen(f))` | Darstellung als Lösungsmenge |
| `extrempunkte(f)` | Array lokaler Hoch- und Tiefpunkte |
| `wendepunkte(f)` | Array von Wende- und Sattelpunkten |
| `punkttabelle(punkte)` | Tabelle mit Art, x und y |
| `tangente(f, 2)` | Neue Funktion für die Tangente |
| `stammfunktion(f, konstante: 0)` | Eine geprüfte Stammfunktion F |
| `integral(f, 0, 2)` | Orientiertes bestimmtes Integral |
| `flaeche(f, -2, 2)` | Geometrischer Flächeninhalt; Vorzeichenwechsel werden berücksichtigt |
| `flaeche(f, 0, 2, zwischen: g)` | Flächeninhalt zwischen zwei Graphen |
| `mittelwert(f, 0, 2)` | Mittlerer Funktionswert im Intervall |
| `pruefe(ist, soll, meldung: "...")` | Exakte Probe; stoppt bei fehlender Übereinstimmung |

Punktdaten enthalten `.art`, `.x`, `.y` und `.koordinaten`. Die ersten beiden
Koordinatenfelder sind exakte Formeln, `.koordinaten` ist ein numerisches
Koordinatenpaar für eine Zeichnung. `extrempunkte` liefert lokale Extrema;
für ein globales Extremum auf einem geschlossenen Intervall müssen auch die
Randwerte verglichen werden.

`stammfunktion` liefert eine konkrete Stammfunktion, ohne freie Konstante C.
Für alle Stammfunktionen schreiben Sie `$ F(x) = #F.formel + C $`.
Die vollständige Integration und die Probe F′ = f werden automatisch geprüft.

Dezimalzahlen im Quelltext erhalten einen Punkt (`0.6`). In Formeln und
Steckbriefbedingungen werden sie vor der Rechnung in exakte Dezimalbrüche
umgewandelt. Schreiben Sie `$1/3$`, wenn ein Drittel gemeint ist; `0.333`
bedeutet exakt 333/1000. `e` ist in diesen Helfern die Eulersche Zahl.

## Ein gewöhnliches Gleichungssystem

```typst
#let system = analysis.loese(
  ($2x + y = 5$, $x - y = 1$),
  variablen: ($x$, $y$),
)
#analysis.loesungstabelle(system)
$ x = #system.werte.x, quad y = #system.werte.y $
```

Auch Paare `(($2x + y$, $5$), ($x - y$, $1$))` sind möglich.
`loese` verlangt eine eindeutige, vollständig gesicherte reelle Lösung und
prüft sie durch Einsetzen. Nullstellen mit mehreren Lösungen werden mit
`nullstellen` bestimmt.

## Dieselbe Funktion zeichnen

```typst
#import "@local/mathora:0.1.0": plot2d

#plot2d.plot(x-range: (-2, 2), y-range: (-1, 5), {
  plot2d.add(f)
  plot2d.add(analysis.ableitung(f), dashed: true)
})
```

`plot2d.add`, `plot2d.add-tangent` und `plot2d.hatch-area` akzeptieren die
Funktion direkt. Ableitung und Stammfunktion können genauso gezeichnet werden.
Für Mathora-Funktionen verwendet `plot2d.add-tangent` die symbolische Ableitung.
Für einfache Typst-Funktionen bleibt die numerische Tangente verfügbar.
`plot2d.add(f)` verwendet das tatsächliche Plotfenster und trennt erhaltene
Definitionslücken; offene Ränder benötigen ein ausdrückliches y-Fenster.
`add-point(..., funktion: f)` prüft Zugehörigkeit und Sichtbarkeit.

## Selbstkontrolle, Erwartungshorizont und Musterlösung

Eine Rechnung kann für alle drei Zwecke wiederverwendet werden:
`analysis.loesung(f)` für die kurze Selbstkontrolle,
`analysis.schritt(f, "gleichungssystem")` innerhalb von Assessios
`expectation(...)` für den Erwartungshorizont und `analysis.rechenweg(f)` für die Musterlösung.
Punkte und AFB-Zuordnung legt die Lehrkraft fest. Der Steckbrief-Rechenweg
enthält bisher keine einzelnen Gauß-Zeilenumformungen.

[examples/assessio.typ](examples/assessio.typ) zeigt das mit dem lokal
installierten Paket `@local/assessio:0.1.0` aus `../typst-assessio`.
Vorgaben werden einmal definiert; Aufgabentext, Ergebnis, Kriterien und
Lösungsgraph verwenden diese Daten. Die Standardausgabe zeigt das Aufgabenblatt.

```sh
typst compile --root . --input ausgabe=aufgaben examples/assessio.typ /tmp/aufgaben.pdf
typst compile --root . --input ausgabe=selbstkontrolle examples/assessio.typ /tmp/selbstkontrolle.pdf
typst compile --root . --input ausgabe=erwartungshorizont examples/assessio.typ /tmp/erwartungshorizont.pdf
typst compile --root . --input ausgabe=musterloesung examples/assessio.typ /tmp/musterloesung.pdf
```

`unterricht.aufgabe` stellt diese vier Varianten für alle Rechenmodule bereit.
Kriterien verwenden stabile Schrittnamen; doppelte Kriterien-IDs werden gemeldet.
Rechnung und Zeichnung besitzen getrennte Prüfstände. Bei Assessios `show-points`
immer Aufgabe und Teilaufgabe angeben, etwa `task: 1, part: "a"`.

Vorschau: [Aufgabenblatt](examples/assessio-aufgaben.pdf),
[Selbstkontrolle](examples/assessio-selbstkontrolle.pdf),
[Erwartungshorizont](examples/assessio-erwartungshorizont.pdf) und
[Musterlösung](examples/assessio-musterloesung.pdf).

## Grenzen

Neben Polynomen werden gesicherte algebraische Fälle, Wurzel/Kehrwert,
affine Sinus/Kosinus/exp-Funktionen und Polynom·exp unterstützt. Periodische
Ergebnisse brauchen ein Suchintervall. Integrale prüfen den gesamten Bereich;
gekürzte Nenner behalten ihre Ausschlüsse. Allgemeine transzendente Gleichungen
oder symbolische Scharen werden nicht als vollständig gelöst ausgegeben.
Numerische Verfahren müssen ausdrücklich gewählt werden. Die [Lehrerreferenz](API.md)
nennt die unterstützten Familien, Quartilkonventionen, Binomialgrenzen und
Näherungsmethoden. `pruefe` bestätigt exakt vereinfachbare Identitäten.

Mathora verwendet [Symbolica 0.1.0](https://typst.app/universe/package/symbolica)
und benötigt mindestens Typst 0.14.0. Die Pakete werden beim ersten Import geladen.
Die erste symbolische Integration benötigt zusätzliche Initialisierungszeit.

Das ausführbare Beispiel steht in `examples/analysis.typ`:

```sh
typst compile --root . examples/analysis.typ examples/analysis.pdf
typst compile --root . tests/analysis.typ /tmp/mathora-analysis-tests.pdf
python3 tests/check.py --manual
```

## Weitere Rechenmodule

```typst
#import "@local/mathora:0.1.0": algebra, geometrie as g, stochastik as s

#algebra.rechenweg(algebra.gauss(($2x+y=5$, $x-y=1$)))
#let E = g.koordinatenebene(normal: (0,0,1), wert: 0)
#let gerade = g.gerade(stuetzpunkt: (1,2,3), richtung: (1,0,-1))
#g.loesung(g.schnitt(gerade, E))
#let X = s.binomial(n: 20, p: 0.3)
#s.loesung(s.wahrscheinlichkeit(X, mindestens: 5))
```

`algebra` zeigt keine/eine/mehrere/unendlich viele Lösungen, echte Gauß-Schritte
und quadratische Darstellungsformen. `geometrie` berechnet Vektoren, Ebenen,
alle Lagefälle, Projektionen und Körpermaße. `stochastik` ergänzt Rohdaten,
Verteilungen, Urnen, Vierfeldertafeln, Binomialereignisse, Prognoseintervalle
und reproduzierbare Simulationen. `ergebnisse` formatiert Dezimalkomma,
Prozent und Einheiten; `bereiche` beschreibt Intervalle und Ausschlüsse.

`unterricht.aufgabe` verbindet ein Ergebnis mit den vier Dokumentvarianten.
`plot2d` und `plot3d` verwenden die berechneten Graph-/Punkt-/Geometriedaten
und prüfen Pflichtpunkte. `gleiche-einheiten:true` verwendet bei ausdrücklich
gewähltem `y-range:` denselben Längenmaßstab auf beiden 2D-Achsen.

Fertige Vorschauen: [Klausurblatt](examples/klausur-aufgaben.pdf),
[Klausur-Musterlösung](examples/klausur-musterloesung.pdf) und
[Kapitel-Musterlösungen](examples/kapitel-musterloesung.pdf).

```sh
typst compile --root . --input ausgabe=aufgaben examples/klausur.typ klausur.pdf
typst compile --root . --input ausgabe=musterloesung examples/klausur.typ loesung.pdf
typst compile --root . --input kapitel=2 --input ausgabe=selbstkontrolle examples/kapitel.typ integralrechnung.pdf
```

Die Klausur unterstützt auch `--input amplitude=2 --input hoehe=4
--input versuche=10 --input erfolgsanteil=0.5 --input schwelle=3`.
Der Prüflauf baut alle vier Ausgaben auch mit geänderten Vorgaben und
prüft Antwortfreiheit der Schülerblätter sowie Assessios Teilaufgabenpunkte.
