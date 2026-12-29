# Mathora

> **English:** mathora is a Typst library for German secondary-school
> mathematics (NRW curriculum): exact calculations, worked solutions, marking
> criteria and drawings from one set of inputs. Its API and documentation are in
> German by design.

Mathora hilft beim Erstellen von Mathematikaufgaben, Klausuren und Lösungen in
Typst. Analysis, Algebra, Geometrie und Stochastik berechnen Ergebnisse aus
gemeinsamen Vorgaben und liefern kurze Lösungen, auswählbare Bewertungsschritte
und Musterwege. Zeichnungen verwenden dieselben Daten und prüfen wichtige Punkte.

Die vollständige [Lehrerreferenz](API.md) beschreibt die Helfer und ihre
Voraussetzungen. [Kapitelbeispiele](https://github.com/openpatch/typst-mathora/blob/v0.1.0/examples/kapitel.typ) decken alle sechs
Themenbereiche ab; die [gemischte Klausur](https://github.com/openpatch/typst-mathora/blob/v0.1.0/examples/klausur.typ)
verbindet Funktionsanalyse, Gerade–Ebene und Binomialmodell mit Assessio.

Mathora rechnet exakt mit dem Computeralgebrasystem
[Symbolica](https://typst.app/universe/package/symbolica) (WebAssembly-Plugin).
Symbolica ist „source-available“; die Symbolica-Typst-Erlaubnis gestattet die
Nutzung innerhalb von Typst ausdrücklich für jeden Zweck, auch kommerziell und
ohne Lizenzschlüssel. Das Laden des Plugins kostet beim ersten Übersetzen eines
Dokuments einige Sekunden.

## Eine Steckbriefaufgabe in Schulbuchsprache

```typst
#import "@preview/mathora:0.1.0": analysis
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
| `hochpunkt(2, 5)` | Punkt und stationäre Stelle; Hochpunkt wird geprüft |
| `tiefpunkt(2, 5)` | Punkt und stationäre Stelle; Tiefpunkt wird geprüft |
| `extrempunkt(2, 5)` | Punkt und stationäre Stelle; Extremum wird geprüft |
| `wendepunkt(2, 5)` | Punkt und f″(2) = 0; Krümmungswechsel wird geprüft |
| `sattelpunkt(2, 5)` | Punkt, f′(2) = f″(2) = 0; Sattelpunkt wird geprüft |

Punkte stehen als `x, y` oder als Paar `(x, y)` – `punkt((2, 5))`,
`hochpunkt(H)` mit `#let H = (2, 5)`. Bei Hoch-, Tief-, Extrem-, Wende- und
Sattelpunkten kann `y` entfallen, wenn nur die Stelle bekannt ist. `kruemmung(2)` fordert ausschließlich f″(2) = 0.
`wendepunkt(2)` fordert zusätzlich einen tatsächlichen Krümmungswechsel.

```typst
#let g = analysis.steckbrief(grad: 3,
  analysis.hochpunkt(0, 3),
  analysis.tiefpunkt(4, -1),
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

## Lösungen schreiben

Für Musterlösungen gibt es kurze Verben, die fertig gesetzten Inhalt liefern –
ohne `.map`, `.join` oder `eval` im Dokument:

| Verb | Ergebnis |
| --- | --- |
| `zeige(f)`, `zeige(f, ableitung: 2)` | f(x) = …, f″(x) = … |
| `zeige(f, an: 2)` | f(2) = …, auch mit `ableitung:` |
| `zeige(f, ableitung: 2, an: 2, vorzeichen: true)` | f″(2) = −1,2 < 0 |
| `zeige(f, an: 3, stellen: 2)` | f(3) ≈ … |
| `zeige(T, name: $T$)` | T(40 \| 78) für berechnete Punkte und Paare |
| `art(f, 2)` | „Hochpunkt“, „Tiefpunkt“, „Wendepunkt“, „Sattelpunkt“ oder `none` |
| `bedingungen(sb)` | f(0) = 0, f′(0) = 0, … (`block: true` untereinander) |
| `gleichungen(sb)` | das LGS zwischen zwei Strichen |
| `koeffizienten(sb)` | a = −1, b = 2, … |
| `probe(sb)` | jede Bedingung mit eingesetzter Funktion |
| `runde(1.2345, stellen: 2)` | ≈ 1,23 |

`sb` ist ein Ergebnis von `steckbrief`. `steckbrief(..., dezimal: true)` zeigt
abbrechende Zahlen überall als Dezimalzahl. `extrempunkte(f, art: "Hochpunkt")`
filtert, `extrempunkte(f, bei: 2)` liefert den einen Punkt an der Stelle 2.

```typst
#import "@preview/mathora:0.1.0": analysis as ma

#let g = ma.steckbrief(grad: 3, ma.punkt(0, -4), ma.punkt(2, 0),
  ma.steigung(2, 0), ma.kruemmung(3), name: $g$, dezimal: true)

Bedingungen: #ma.bedingungen(g) \
Einsetzen: #ma.probe(g) – alle erfüllt. \
#ma.zeige(g, ableitung: 2, an: 2, vorzeichen: true): In $T$ liegt ein #ma.art(g, 2).
```

## Dieselbe Funktion zeichnen

```typst
#import "@preview/mathora:0.1.0": plot2d

#plot2d.diagramm(x-bereich: (-2, 2), y-bereich: (-1, 5), {
  plot2d.graph(f)
  plot2d.graph(analysis.ableitung(f), gestrichelt: true)
})
```

`plot2d.graph`, `plot2d.tangente` und `plot2d.flaeche` akzeptieren die
Funktion direkt. Ableitung und Stammfunktion können genauso gezeichnet werden.
Für Mathora-Funktionen verwendet `plot2d.tangente` die symbolische Ableitung.
Für einfache Typst-Funktionen bleibt die numerische Tangente verfügbar.
`plot2d.graph(f)` verwendet das tatsächliche Plotfenster und trennt erhaltene
Definitionslücken; offene Ränder benötigen ein ausdrückliches y-Fenster.
`plot2d.punkte(..., funktion: f)` prüft Zugehörigkeit und Sichtbarkeit.

**Namensregel:** Funktionen und ihre eigenen Parameter heißen deutsch
(`diagramm`, `graph`, `beschriftung:`, `farbe:`, `gestrichelt:`). Was
unverändert an Typst oder CeTZ geht, behält dort seinen Namen: `fill`,
`stroke`, `size`, `style`, `name`, `anchor` und CeTZ-Anker wie `south-face`.

## Selbstkontrolle, Erwartungshorizont und Musterlösung

Eine Rechnung kann für alle drei Zwecke wiederverwendet werden:
`analysis.loesung(f)` für die kurze Selbstkontrolle,
`analysis.schritt(f, "gleichungssystem")` innerhalb von Assessios
`expectation(...)` für den Erwartungshorizont und `analysis.rechenweg(f)` für die Musterlösung.
Punkte und AFB-Zuordnung legt die Lehrkraft fest. Der Steckbrief-Rechenweg
enthält bisher keine einzelnen Gauß-Zeilenumformungen.

[examples/assessio.typ](https://github.com/openpatch/typst-mathora/blob/v0.1.0/examples/assessio.typ) zeigt das zusammen mit dem
Paket [assessio](https://typst.app/universe/package/assessio).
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

Vorschau: [Aufgabenblatt](https://github.com/openpatch/typst-mathora/blob/v0.1.0/examples/assessio-aufgaben.pdf),
[Selbstkontrolle](https://github.com/openpatch/typst-mathora/blob/v0.1.0/examples/assessio-selbstkontrolle.pdf),
[Erwartungshorizont](https://github.com/openpatch/typst-mathora/blob/v0.1.0/examples/assessio-erwartungshorizont.pdf) und
[Musterlösung](https://github.com/openpatch/typst-mathora/blob/v0.1.0/examples/assessio-musterloesung.pdf).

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
und benötigt mindestens Typst 0.15.0 (wegen CeTZ-Plot 0.1.4). Die Pakete werden beim ersten Import geladen.
Die erste symbolische Integration benötigt zusätzliche Initialisierungszeit.

Das ausführbare Beispiel steht in `examples/analysis.typ`:

```sh
typst compile --root . examples/analysis.typ examples/analysis.pdf
typst compile --root . tests/analysis.typ /tmp/mathora-analysis-tests.pdf
python3 tests/check.py --manual
```

## Weitere Rechenmodule

```typst
#import "@preview/mathora:0.1.0": algebra, geometrie as g, stochastik as s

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
gewähltem `y-bereich:` denselben Längenmaßstab auf beiden 2D-Achsen.

Fertige Vorschauen: [Klausurblatt](https://github.com/openpatch/typst-mathora/blob/v0.1.0/examples/klausur-aufgaben.pdf),
[Klausur-Musterlösung](https://github.com/openpatch/typst-mathora/blob/v0.1.0/examples/klausur-musterloesung.pdf) und
[Kapitel-Musterlösungen](https://github.com/openpatch/typst-mathora/blob/v0.1.0/examples/kapitel-musterloesung.pdf).

```sh
typst compile --root . --input ausgabe=aufgaben examples/klausur.typ klausur.pdf
typst compile --root . --input ausgabe=musterloesung examples/klausur.typ loesung.pdf
typst compile --root . --input kapitel=2 --input ausgabe=selbstkontrolle examples/kapitel.typ integralrechnung.pdf
```

Die Klausur unterstützt auch `--input amplitude=2 --input hoehe=4
--input versuche=10 --input erfolgsanteil=0.5 --input schwelle=3`.
Der Prüflauf baut alle vier Ausgaben auch mit geänderten Vorgaben und
prüft Antwortfreiheit der Schülerblätter sowie Assessios Teilaufgabenpunkte.
