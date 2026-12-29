#import "@preview/tidy:0.4.3"
#import "@preview/cetz:0.5.2"
#import "plot3d.typ"
#import "solids.typ"
#import "equations.typ"
#import "analysis.typ"
#import "lib.typ": algebra, geometrie, stochastik, ergebnisse, unterricht, bereiche, plot2d

#set document(title: "mathora – Handbuch", author: "Mike Barkmin")
#set page(paper: "a4", margin: 2cm, numbering: "1")
#set heading(numbering: "1.")
#set text(size: 11pt, lang: "de")

#let anchor-color = rgb("#b43b45")

#let anchor-figure(title, name, body, anchors, length: 7mm, columns: 2) = figure(
  block(width: 100%)[
    #align(center, cetz.canvas(length: length, {
      body
      for (index, anchor-name) in anchors.enumerate() {
        let coordinate = name + "." + anchor-name
        cetz.draw.circle(
          coordinate,
          radius: 0.105,
          fill: anchor-color,
          stroke: (paint: white, thickness: 0.6pt),
        )
        cetz.draw.content(
          coordinate,
          text(fill: white, size: 4.5pt, weight: "bold", str(index + 1)),
          anchor: "center",
          padding: 0pt,
        )
      }
    }))
    #v(0.5em)
    #grid(
      columns: (1fr,) * columns,
      column-gutter: 1em,
      row-gutter: 0.18em,
      ..anchors.enumerate().map(pair => {
        let (index, anchor-name) = pair
        [#text(size: 7.5pt)[#text(fill: anchor-color, weight: "bold")[#(index + 1)] #raw(anchor-name)]]
      }),
    )
  ],
  kind: "anchor-diagram",
  supplement: [Abbildung],
  caption: title,
)

#let solid-example(label, body, length: 6mm) = block(
  width: 100%,
  inset: 5pt,
  stroke: 0.5pt + luma(210),
  radius: 3pt,
  [
    #align(center, cetz.canvas(length: length, { body }))
    #v(0.3em)
    #align(center, text(size: 8pt)[#raw(label)])
  ],
)

#align(center)[
  #text(size: 28pt, weight: "bold")[mathora]
  \
  #v(0.3em)
  #text(size: 14pt, style: "italic")[Mathematik-Material mit Typst]
  \
  #v(0.3em)
  #text(size: 11pt)[Version 0.1.0 · #link("https://github.com/openpatch/typst-mathora")]
]

#v(1.5em)
#line(length: 100%)
#v(0.5em)

mathora hilft beim Erstellen von Arbeitsblättern, Klassenarbeiten,
Selbstkontrollen, Erwartungshorizonten und Musterlösungen für den
Mathematikunterricht. Die mathematischen Vorgaben stehen einmal am Anfang einer
Aufgabe; Aufgabentext, Rechnung, Lösung und Zeichnung werden daraus erzeugt und
folgen jeder Änderung.

#text(size: 9pt, style: "italic")[
  _English:_ mathora is a Typst library for German secondary-school mathematics
  (NRW curriculum). Its API and documentation are in German by design.
]

*Namensregel.* Alle Funktionen und ihre eigenen Parameter heißen deutsch
(`steckbrief`, `zeige`, `diagramm`, `beschriftung:`, `farbe:`). Was unverändert
an Typst oder CeTZ weitergereicht wird, behält dort seinen Namen: `fill`,
`stroke`, `size`, `style`, `name`, `anchor` und die CeTZ-Ankernamen wie
`south-face`.

#v(1em)
#outline(depth: 2)
#pagebreak()

= Modul `analysis`

Das Modul `analysis` rechnet Schulmathematik exakt. Eine Funktion wird einmal
definiert; ihre Formel dient dann für Rechnung, Lösung und Graph. Gerechnet wird
mit #link("https://typst.app/universe/package/symbolica")[Symbolica 0.1.0];
mathora braucht Typst 0.14.0 oder neuer.

== Steckbriefaufgaben

```typ
#import "@preview/mathora:0.1.0": analysis as ma

#let f = ma.steckbrief(grad: 3,
  ma.punkt(0, 10),
  ma.steigung(0, 0),
  ma.punkt(20, 5),
  ma.kruemmung(20),
)

#ma.zeige(f)
// #ma.rechenweg(f) // die ganze Rechnung
```

Das folgende Ergebnis rechnet dieses Handbuch beim Übersetzen aus. Die vier
Bedingungen und die Koeffizienten werden durch Einsetzen geprüft:

#pagebreak()
#let lehrer-funktion = analysis.steckbrief(grad: 3,
  analysis.punkt(0, 10), analysis.steigung(0, 0),
  analysis.punkt(20, 5), analysis.kruemmung(20),
)
#analysis.rechenweg(lehrer-funktion)

`symmetrie: "y-achse"` oder `symmetrie: "ursprung"` setzt nur gerade bzw.
ungerade Exponenten an. `dezimal: true` zeigt abbrechende Zahlen überall als
Dezimalzahl (0,8 statt 4/5) – in der Funktion, ihren Ableitungen, den
Bedingungen, dem Gleichungssystem und der Probe; gerechnet wird weiter exakt.
Zu wenige, widersprüchliche oder geometrisch falsche Bedingungen führen zu einer
Fehlermeldung statt zu einer falschen Lösung.

#pagebreak()
== Bedingungen und Rechnungen

#table(columns: (1fr, 1fr),
  table.header([*Bedingung*], [*Bedeutung*]),
  [`punkt(2, 5)` oder `punkt((2, 5))`], [$f(2) = 5$],
  [`nullstelle(2)`], [$f(2) = 0$],
  [`steigung(2, -1.5)`], [$f'(2) = #text("−1,5")$],
  [`kruemmung(2)`], [$f''(2) = 0$],
  [`hochpunkt(2, 5)`], [Punkt und waagerechte Tangente; Maximum wird geprüft],
  [`tiefpunkt(2, 5)`], [Punkt und waagerechte Tangente; Minimum wird geprüft],
  [`extrempunkt(2, 5)`], [Punkt und waagerechte Tangente; Extremum wird geprüft],
  [`wendepunkt(2, 5)`], [Punkt und $f'' = 0$; Krümmungswechsel wird geprüft],
  [`sattelpunkt(2, 5)`], [Waagerechter Wendepunkt wird geprüft],
)

Punkte stehen als `x, y` oder als Paar `(x, y)`, so dass Eingabedaten wie
`#let H = (1, 1)` direkt passen: `hochpunkt(H)`. Ist nur die Stelle bekannt,
genügt `hochpunkt(2)`. Ein bloßes `kruemmung(2)` fordert nur $f''(2) = 0$; ein
`wendepunkt(2)` verlangt zusätzlich einen echten Krümmungswechsel.
Entsprechend rechnet `integral` orientiert, `flaeche` die geometrische Fläche.

```typ
#let g = ma.funktion($x^3 - 3x + 2$)

#ma.zeige(g, ableitung: 1)
$ N = #ma.loesungsmenge(ma.nullstellen(g)) $
#ma.punkttabelle(ma.extrempunkte(g))
#ma.punkttabelle(ma.wendepunkte(g))
$ integral_0^2 g(x) dif x = #ma.integral(g, 0, 2) $
#ma.pruefe(ma.wert(g, 2), 4)
```

`wert(f, 2)` liefert den exakten Wert als Formel, `zahl(f, 2)` eine Zahl zum
Weiterrechnen. `ableitung(f, ordnung: 2)` und `tangente(f, 2)` liefern wieder
Funktionen mit `.formel` und `.graph`. `stammfunktion` liefert eine
Stammfunktion ohne Konstante und prüft sie durch Ableiten.

`extrempunkte(f)` und `wendepunkte(f)` liefern Listen von Punkten.
`art: "Hochpunkt"` filtert nach der Art, `bei: 2` liefert direkt den einen Punkt
an dieser Stelle. Ein Punkt hat `.x`, `.y` und `.art` *zum Anzeigen* und
`.koordinaten` (zwei Zahlen) *zum Weiterrechnen*.

`flaeche(f, a, b)` addiert die Beträge der Teilintegrale zwischen den
Nullstellen; `zwischen: g` liefert die Fläche zwischen zwei Graphen.
`mittelwert(f, a, b)` berechnet den Mittelwert der Funktionswerte.
`loese(($2x + y = 5$, $x - y = 1$), variablen: ($x$, $y$))` löst ein
Gleichungssystem mit genau einer Lösung und prüft sie durch Einsetzen.

Nullstellen findet mathora auch für gesicherte algebraische Familien, affine
sin/cos/exp und Polynom mal exp; periodische Suchen brauchen ein endliches
Intervall. Definitionslücken bleiben nach dem Kürzen erhalten. Dezimalzahlen
werden vor dem Rechnen in exakte Brüche umgewandelt – im Quelltext immer mit
Punkt schreiben. Das einzelne $e$ ist die Eulersche Zahl.

`examples/analysis.typ` ist ein übersetzbares Beispiel mit Graphen und
Lösungen, `API.md` listet alle Funktionen mit Voraussetzungen.

#pagebreak()
= Lösungen schreiben

Für Musterlösungen und Erwartungshorizonte gibt es kurze Verben, die ein
Ergebnis fertig gesetzt zurückgeben. Im Dokument steht damit kein `.map`, kein
`.join` und kein `eval` mehr – nur noch, *was* gezeigt werden soll.

#table(columns: (auto, 1fr),
  table.header([*Verb*], [*Ergebnis*]),
  [`zeige(f)`], [$f(x) = …$],
  [`zeige(f, ableitung: 2)`], [$f''(x) = …$],
  [`zeige(f, an: 2)`], [$f(2) = …$, auch mit `ableitung:`],
  [`zeige(f, ableitung: 2, an: 2, vorzeichen: true)`], [$f''(2) = #text("−1,2") < 0$],
  [`zeige(f, an: 3, stellen: 2)`], [$f(3) approx …$, gerundet],
  [`zeige(T, name: $T$)`], [$T(40 | 78)$ – für berechnete Punkte und Paare],
  [`art(f, 2)`], [„Hochpunkt“, „Tiefpunkt“, „Wendepunkt“, „Sattelpunkt“ oder `none`],
  [`bedingungen(sb)`], [$f(0) = 0, f'(0) = 0, …$ im Fließtext; `block: true` untereinander],
  [`gleichungen(sb)`], [das lineare Gleichungssystem zwischen zwei Strichen],
  [`koeffizienten(sb)`], [$a = -1, b = 2, …$],
  [`probe(sb)`], [jede Bedingung mit eingesetzter Funktion],
  [`runde(1.2345, stellen: 2)`], [$approx$ 1,23 mit Dezimalkomma],
)

`sb` steht für ein Ergebnis von `steckbrief`. Ein vollständiges Beispiel – eine
Teilaufgabe aus einer Klausur, deren Zahlen nur oben stehen:

```typ
#import "@preview/mathora:0.1.0": analysis as ma

#let P = (0, -4)
#let T = (2, 0)       // geforderter Tiefpunkt
#let g = ma.steckbrief(grad: 3, ma.punkt(P), ma.punkt(T),
  ma.steigung(2, 0), ma.kruemmung(3), name: $g$, dezimal: true)

Bedingungen: #ma.bedingungen(g)

Einsetzen: #ma.probe(g) – alle erfüllt.

#ma.zeige(g, ableitung: 2, an: 2, vorzeichen: true): In $T$ liegt ein
#ma.art(g, 2).
```

#let lena = analysis.steckbrief(grad: 3, analysis.punkt((0, -4)),
  analysis.punkt((2, 0)), analysis.steigung(2, 0), analysis.kruemmung(3),
  name: $g$, dezimal: true)
#block(inset: 8pt, stroke: 0.5pt + luma(200), radius: 3pt, width: 100%)[
  #analysis.zeige(lena)

  Bedingungen: #analysis.bedingungen(lena)

  Einsetzen: #analysis.probe(lena) – alle erfüllt.

  #analysis.zeige(lena, ableitung: 2, an: 2, vorzeichen: true): In $T$ liegt ein
  #analysis.art(lena, 2).
]

Weitere Beispiele aus derselben Klausur:

#let rampe = analysis.steckbrief(grad: 3, analysis.punkt(0, 0),
  analysis.steigung(0, 0), analysis.punkt(2, 0.8), analysis.steigung(2, 0.6),
  dezimal: true)
#let steil = analysis.extrempunkte(analysis.ableitung(rampe), art: "Hochpunkt").first()
#table(columns: (1fr, 1fr),
  table.header([*Quelltext*], [*Ausgabe*]),
  [`#ma.gleichungen(rampe)`], analysis.gleichungen(rampe),
  [`#ma.koeffizienten(rampe)`], analysis.koeffizienten(rampe),
  [`#ma.zeige(rampe)`], analysis.zeige(rampe),
  [`#let S = ma.extrempunkte(ma.ableitung(rampe), art: "Hochpunkt").first()` \
   `#ma.zeige(S, name: $S$)`], analysis.zeige(steil, name: $S$),
  [`#ma.zeige((1, 1), name: $H$)`], analysis.zeige((1, 1), name: $H$),
)

#pagebreak()
= Arbeitsblätter, Klassenarbeiten und Lösungen

`analysis`, `algebra`, `geometrie` und `stochastik` teilen drei Helfer für die
Ausgabe. Gerechnet und geprüft wird unabhängig davon, was gezeigt wird.

#table(columns: (1fr, 2fr),
  table.header([*Helfer*], [*Zweck*]),
  [`loesung(ergebnis)`], [Kurze Endlösung zur Selbstkontrolle.],
  [`schritt(ergebnis, "id")`], [Ein bestimmter Rechenschritt für ein Bewertungskriterium.],
  [`rechenweg(ergebnis)`], [Alle Rechenschritte als ausführliche Lösung.],
)

Die verfügbaren Schritte stehen in `ergebnis.schritte`, jeweils mit `id`,
`titel` und `inhalt`; ein unbekannter Schrittname ist ein Fehler. Punkte,
Anforderungsbereiche, Erläuterungen und zulässige andere Wege legt die Lehrkraft
fest. Ein Schritt passt direkt in eine Erwartung von Assessio:

```typ
#assessio.expectation(points: 2, label: [II])[
  #ma.schritt(f, "gleichungssystem")
]
```

== Eine Aufgabe, vier Fassungen

`unterricht.aufgabe` zeigt eine Frage und wählt die Lösungsteile aus demselben
Ergebnis. Voreingestellt ist die Schülerfassung; `unterricht.variante` liest die
Übersetzungsangabe `ausgabe`.

#table(columns: (1fr, 2fr),
  table.header([*Wert von `ausgabe`*], [*Inhalt*]),
  [`aufgaben`], [Frage und ggf. die zur Bearbeitung nötige Zeichnung.],
  [`selbstkontrolle`], [Frage, Endergebnis und ggf. Lösungsskizze.],
  [`erwartungshorizont`], [Frage und ausgewählte Kriterien mit Rechenschritten und Punkten.],
  [`musterloesung`], [Frage, Rechenweg und ggf. Lösungsskizze.],
)

Ein vollständiges Beispiel, in dem Bedingungen, Lösung und Kriterien
zusammenbleiben:

```typ
#import "@preview/mathora:0.1.0": analysis as ma, unterricht as u

#let f = ma.steckbrief(grad: 3,
  ma.punkt(0, 10), ma.steigung(0, 0),
  ma.punkt(20, 5), ma.kruemmung(20),
)

#u.aufgabe(
  [Bestimmen Sie einen kubischen Funktionsterm:
   #ma.schritt(f, "bedingungen")],
  f,
  kriterien: (
    u.kriterium("system", "gleichungssystem", punkte: 3, afb: "II"),
    u.kriterium("probe", "probe", punkte: 2, afb: "II"),
  ),
)
```

Als `aufgabe.typ` gespeichert, wählt man die Fassung beim Übersetzen:

```sh
typst compile --input ausgabe=aufgaben aufgabe.typ aufgaben.pdf
typst compile --input ausgabe=selbstkontrolle aufgabe.typ selbstkontrolle.pdf
typst compile --input ausgabe=erwartungshorizont aufgabe.typ erwartungshorizont.pdf
typst compile --input ausgabe=musterloesung aufgabe.typ musterloesung.pdf
```

`aufgabenbild: () => ...` ist eine Zeichnung, die zum Lösen nötig ist,
`skizze: () => ...` eine Lösungsskizze; sie erscheint nur in Selbstkontrolle und
Musterlösung.

Für Assessio übergibt man `registrieren: (punkte, afb, beschreibung) =>
assessio.expectation(points: punkte, label: if afb == none { [] } else { text(afb) }, beschreibung)`
in der passenden Aufgabe oder Teilaufgabe; Assessio sammelt die Kriterien dann
für den Bewertungsbogen. Bei `show-points` immer `task:` und `part:` angeben.
Kriteriennamen müssen je `unterricht.aufgabe` eindeutig sein.

`examples/kapitel.typ` enthält Aufgaben nach Sachgebieten,
`examples/klausur.typ` verbindet Funktionsuntersuchung, Geometrie und
Binomialverteilung mit Assessio. Jede Quelle erzeugt alle vier Fassungen.

== Algebra und Geometrie

`algebra.gauss` zeigt die tatsächlichen Zeilenumformungen und freie Parameter
und prüft die Lösung in jeder Ausgangsgleichung. `algebra.loese` kann auch
endliche nichtlineare Lösungsmengen; `analysis.loese` verlangt genau eine
Lösung.

#algebra.rechenweg(algebra.gauss(($2x+y=5$, $x-y=1$)))

Bei einer Gleichung mit einer Variablen zeigt `algebra.loese` das Ergebnis als
$x = 4$ bzw. $L = {-3; 3}$. `vereinfachen` radiziert Wurzeln teilweise,
`faktorisieren` zeigt jeden Faktor in Schulform; der Doppelpunkt teilt von links
nach rechts. Variablen unter der Wurzel gelten als nicht negativ.

#table(
  columns: 2,
  inset: 5pt,
  [`algebra.vereinfachen($sqrt(108)/sqrt(3)$)`], algebra.loesung(algebra.vereinfachen($sqrt(108)/sqrt(3)$)),
  [`algebra.vereinfachen($sqrt(3x) dot sqrt(12 x^3)$)`], algebra.loesung(algebra.vereinfachen($sqrt(3x) dot sqrt(12 x^3)$)),
  [`algebra.faktorisieren($2x^3 - 8x$)`], algebra.loesung(algebra.faktorisieren($2x^3 - 8x$)),
  [`algebra.rechne($12 : 3 dot 2$)`], algebra.rechne($12 : 3 dot 2$),
  [`algebra.loese(($x^2 = 9$,)).wert`], algebra.loese(($x^2 = 9$,)).wert,
)

Indizes wie $x_1$ unterscheidet der Rechner nicht ($x_1 + 2x_2$ würde zu $3x$);
mathora weist sie deshalb ab. Verschiedene Buchstaben verwenden.

`geometrie` berechnet Vektoren, Geraden, Ebenen, Schnitte und Lagebeziehungen.
Richtungsvektoren dürfen nicht null sein, drei Punkte einer Ebene müssen sie
aufspannen. Projektionen und Schatten prüfen zusätzlich den Strahlparameter.

#let lehrer-gerade=geometrie.gerade(stuetzpunkt:(1,2,3),richtung:(1,0,-1))
#let lehrer-ebene=geometrie.koordinatenebene(normal:(0,0,1),wert:0)
#geometrie.rechenweg(geometrie.lage(lehrer-gerade,lehrer-ebene))

`vektor(v)` setzt einen Vektor als Spalte, auch direkt das Ergebnis von
`verbindungsvektor`: $arrow(A B) = #geometrie.vektor(geometrie.verbindungsvektor((1, 2, 3), (4, 0, 1)))$.
`laenge` radiziert teilweise ($#geometrie.laenge((2, -10, 4))$), die
Koordinatenform verwendet $x_1, x_2, x_3$. `punktprobedaten` liefert die
Punktprobe mit Rechenweg und Antwortsatz, `punktprobe` nur den Wahrheitswert.

#geometrie.rechenweg(geometrie.punktprobedaten(lehrer-gerade, (3, 2, 1)))

== Daten und Wahrscheinlichkeit

`stochastik.daten` verwendet die empirische Varianz mit Divisor $n$;
`korrigiert: true` wählt $n-1$ und die Schreibweise $s^2$/$s$. Quartile sind die
Mediane der unteren und oberen Hälfte, bei ungerader Anzahl ohne den
Gesamtmedian. Boxplot-Antennen reichen bis Minimum und Maximum. `verteilung`
definiert eine Zufallsgröße aus Werten und Wahrscheinlichkeiten.

`binomial` liefert Kennwerte, Formel und Wahrscheinlichkeiten; Histogramm und
kumulierte Darstellung verwenden dieselbe Verteilung. `mindestversuche` prüft
die gefundene Anzahl und ihren Vorgänger. `prognoseintervall` sucht den
kleinsten symmetrischen Radius um $mu$ mit der verlangten Sicherheit,
`sigma-intervall` prüft $sigma > 3$ und berechnet die tatsächliche
Wahrscheinlichkeit. `simuliere` und `stichprobe` sind mit Startwert
reproduzierbar.

#let lehrer-binomial=stochastik.binomial(n:10,p:0.5)
#let lehrer-wahrscheinlichkeit=stochastik.wahrscheinlichkeit(lehrer-binomial,mindestens:3)
#stochastik.rechenweg(lehrer-wahrscheinlichkeit)
#stochastik.histogramm(lehrer-binomial,auswahl:(mindestens:3))

== Zeichnungen und Ausgabe prüfen

`plot2d.graph` übernimmt den x-Bereich des Diagramms und trennt die Äste an
Definitionslücken; offene Ränder brauchen einen ausdrücklichen `y-bereich:`.
`plot2d.punkte(..., funktion: f)` prüft, dass die Punkte auf dem Graphen und im
sichtbaren Bereich liegen. Tangenten an mathora-Funktionen werden exakt
berechnet. Die x-Achse trägt die Funktionsvariable, `x-einheit:`/`y-einheit:`
ergänzen Einheiten. `plot3d.gerade`, `plot3d.ebene` und `plot3d.schnittpunkt`
verwenden dieselben Objekte wie die Rechnung; Winkelbeschriftungen zeigen den
räumlich berechneten Wert, nicht den im Schrägbild sichtbaren.

```typ
#plot2d.diagramm(x-bereich: (-2, 2), y-bereich: (-1, 5), {
  plot2d.graph(g)
  plot2d.punkte(..ma.extrempunkte(g), funktion: g, farbe: red)
  plot2d.tangente(g, 1, beschriftung: $t$)
  plot2d.flaeche(g, -1, 1)
})
```

`gleiche-einheiten: true` passt die Zeichnung in die verlangte Größe und hält
dabei beide Achsen im gleichen Maßstab; dafür muss `y-bereich:` angegeben sein.
`analysis.mittelwertdaten` liefert den Mittelwert mit Integration und Division
als Schritte.

`runde` rundet nur die Anzeige (Dezimalkomma, Prozent, $approx$).
`ergebnisse.umrechnen` rechnet Einheiten mit exakten Faktoren und prüft die
Dimension; Monat und Jahr brauchen eine ausdrückliche Tageskonvention.
Numerische Verfahren geben ihre Genauigkeit an.

Vor dem Austeilen das fertige Layout und die Zeichnungen ansehen. Eignung der
Aufgabe, Deutung und Bewertung entscheidet die Lehrkraft; die mathematischen
Prüfungen gelten für die angegebenen Eingaben und unterstützten
Funktionsfamilien.

#pagebreak()
= Modul `plot3d`

Das Modul `plot3d` zeichnet ein räumliches Koordinatensystem im Schrägbild
(Kavalierperspektive) mit beschrifteten Achsen, Gitter und Achsenstrichen. Die
Elemente – Punkte, Strecken, Vektoren, Geraden, Ebenen – entstehen mit eigenen
Funktionen und werden `diagramm` als Positionsargumente übergeben.

Das Modul baut auf #link("https://typst.app/universe/package/cetz")[CeTZ] auf
und steht innerhalb von `cetz.canvas`:

```typ
#import "@preview/mathora:0.1.0": plot3d
#import "@preview/cetz:0.5.2"

#cetz.canvas(length: 0.6cm, {
  plot3d.diagramm(
    x-min: 0, x-max: 6,
    y-min: 0, y-max: 6,
    z-min: 0, z-max: 4,
    {
      plot3d.vektor((2, 3, 1), beschriftung: $bold(v)$)
      plot3d.punkt((0, 0, 0), beschriftung: $O$)
    },
  )
})
```

#let plot3d-docs = tidy.parse-module(
  read("plot3d.typ"),
  name: "plot3d",
  scope: (plot3d: plot3d, cetz: cetz),
)

#tidy.show-module(
  plot3d-docs,
  style: tidy.styles.default,
  omit-private-definitions: true,
  omit-empty-param-descriptions: false,
 )

#pagebreak()

= Modul `solids`

Das Modul `solids` ergänzt CeTZ um Schrägbilder von Körpern, wie sie im
Unterricht gezeichnet werden. Die Funktionen sind CeTZ-Elemente und stehen in
einer gemeinsamen `cetz.canvas`. Das erste Argument ist die Position; `name` und
`anchor` funktionieren wie überall in CeTZ.

```typ
#import "@preview/mathora:0.1.0": solids
#import "@preview/cetz:0.5.2"

#cetz.canvas(length: 7mm, {
  solids.darstellung(modus: "farbig")
  solids.zylinder(
    (0, 0),
    radius: 1.2,
    hoehe: 2.5,
    name: "body",
    anchor: "south-face",
  )
})
```

Die Farben lassen sich je Zeichnung ändern; anzugeben sind nur die
abweichenden:

```typ
#cetz.canvas({
  solids.darstellung(modus: "farbig")
  solids.kugel(
    (0, 0),
    farben: (akzent: rgb("#d9b44a"), linie: rgb("#6b5520")),
  )
})
```

Es gibt `zylinder`, `kegel`, `kugel`, `halbkugel`, `quader`, `wuerfel`,
`pyramide` und `prisma`. Die Darstellung ist `"umriss"` (Voreinstellung) oder
`"farbig"`, für die ganze Leinwand mit `darstellung(modus: …)` oder je Körper
mit `modus:`.

Quader, Würfel, Pyramide und Prisma werden in Kavalierperspektive gezeichnet;
nach hinten laufende Kanten sind halb so lang wie ihre Tiefe. `tiefenfaktor`
ändert das, z. B. zeichnet `tiefenfaktor: 0.65` tiefer.

Jeder benannte Körper hat Anker, die nach seiner räumlichen Gestalt heißen,
nicht nach seinem Umriss. Alle Körper haben `center`. Die Ankernamen folgen den
CeTZ-Himmelsrichtungen und bleiben deshalb englisch (`north` = oben,
`south` = unten, `front` = vorne, `back` = hinten).

- Zylinder: `north-face`, `south-face`, `side-face`, `north-edge`,
  `south-edge`; je vier Randpunkte `north-*-point` und `south-*-point`;
  `east-surface`, `west-surface`, `front-surface`, `back-surface`
- Kegel: `south-face`, `side-face`, `south-edge`, `north-point` und vier
  Randpunkte `south-*-point`
- Kugel: `north-point`, `south-point`, `east-point`, `west-point`,
  `front-point` und `back-point`
- Halbkugel: `south-face`, `curved-face`, `south-edge`, `north-point` und vier
  Randpunkte `south-*-point`

So lassen sich zusammengesetzte Körper mit gewöhnlichen CeTZ-Koordinaten bauen:

```typ
#cetz.canvas(length: 7mm, {
  solids.darstellung(modus: "farbig")
  solids.zylinder(
    (0, 0),
    radius: radius,
    hoehe: 1.5,
    ellipse: ellipse,
    deckflaeche: false,
    ringe: 3,
    name: "body",
    anchor: "south-face",
  ),
  solids.halbkugel(
    "body.north-face",
    radius: radius,
    ellipse: ellipse,
    grundflaeche: false,
    name: "roof",
    anchor: "south-face",
  ),
})
```

Quader und Würfel haben Anker für alle Flächen, Kanten und Ecken.
Flächenmitten tragen eine Richtung (`north-face`, `front-face`), Kantenmitten
zwei (`north-front-edge`, `south-east-edge`), Ecken drei
(`north-east-front-point`).

- Flächen: `north-face`, `south-face`, `east-face`, `west-face`, `front-face`,
  `back-face`
- Kanten: `north-front-edge`, `north-back-edge`, `north-east-edge`,
  `north-west-edge`, `south-front-edge`, `south-back-edge`,
  `south-east-edge`, `south-west-edge`, `east-front-edge`, `east-back-edge`,
  `west-front-edge`, `west-back-edge`
- Ecken: `north-east-front-point`, `north-west-front-point`,
  `north-east-back-point`, `north-west-back-point`,
  `south-east-front-point`, `south-west-front-point`,
  `south-east-back-point`, `south-west-back-point`

Die quadratische Pyramide hat `south-face`, die vier Seitenflächenmitten, vier
Grundkanten `south-*-edge`, vier Seitenkanten `north-*-edge`, die Spitze
`north-point` und vier Grundecken `south-*-point`. Das Dreiecksprisma hat
`front-face`, `back-face`, `south-face`, `east-face` und `west-face`; seine neun
Kantenmitten und sechs Ecken heißen nach demselben Schema.

```typ
solids.wuerfel(
  (0, 0),
  anchor: "south-face",
  kantenlaenge: 2 * radius,
  tiefenfaktor: 0.5,
  name: "body",
)
solids.halbkugel(
  "body.north-face",
  anchor: "south-face",
  radius: radius,
  projektion: "oben",
  tiefenfaktor: 0.5,
  name: "roof",
)
```

Liegt eine Halbkugel auf einer Quaderfläche, legt `projektion: "oben"` ihren
Grundkreis in dieselbe Schrägbildebene. Bei gleichem `tiefenfaktor` berührt ein
Durchmesser gleich der Würfelkante die Mitten aller vier Kanten der Deckfläche.

`bemassung` nimmt zwei beliebige CeTZ-Koordinaten und dreht Begrenzungsstriche,
Abstand und Beschriftung passend zur Richtung:

```typ
#cetz.canvas(length: 7mm, {
  // ... named body and roof from the previous example
  solids.bemassung(
    von: "body.south-face",
    bis: "roof.north-point",
    abstand: -(radius + 0.35),
    beschriftung: $10 upright(m)$,
    beschriftung-anker: "east",
  ),
  solids.bemassung(
    von: "body.south-face",
    bis: "body.south-east-point",
    abstand: 0.3,
    beschriftung: $r$,
    beschriftung-anker: "north",
  ),
})
```

Ein positiver `abstand` zeigt im Uhrzeigersinn senkrecht zu `von` → `bis`:
rechts neben eine Maßlinie nach oben, unter eine nach rechts.
`striche: "beide"`, `"ende"` oder `"keine"` wählt die Begrenzungsstriche,
`hilfslinien: true` ergänzt Maßhilfslinien zu den gemessenen Punkten.

#align(center, cetz.canvas(length: 7mm, {
  solids.darstellung(modus: "farbig")
  solids.zylinder((0, 0), radius: 0.65, hoehe: 1.5, ellipse: 0.16,
    deckflaeche: false, ringe: 3, name: "body", anchor: "south-face")
  solids.halbkugel("body.north-face", radius: 0.65, ellipse: 0.16,
    grundflaeche: false, name: "roof", anchor: "south-face")
  solids.bemassung(von: "body.south-face", bis: "roof.north-point",
    abstand: -0.95, beschriftung: $10 upright(m)$, beschriftung-anker: "east")
  solids.bemassung(von: "body.south-east-point", bis: "body.north-east-point",
    abstand: 0.3, beschriftung: $h$, beschriftung-anker: "east")
  solids.bemassung(von: "body.south-face", bis: "body.south-east-point",
    abstand: 0.3, beschriftung: $r$, beschriftung-anker: "north")
}))

#pagebreak()

== Ankeratlas

Die nummerierten Marken unten sitzen an den tatsächlich aufgelösten
CeTZ-Ankern. Die Zeichnungen sind damit zugleich lauffähige Beispiele für jeden
genannten Anker.

=== Zylinder

#anchor-figure(
  [Zylinder: Flächen und Mantelpunkte],
  "anchor-cylinder-faces",
  {
    solids.darstellung(modus: "farbig")
    solids.zylinder((0, 0), radius: 1.4, hoehe: 2.8, ellipse: 0.28,
      name: "anchor-cylinder-faces", anchor: "south-face")
  },
  (
    "center", "north-face", "south-face", "side-face",
    "east-surface", "west-surface", "front-surface", "back-surface",
  ),
  columns: 2,
)

#anchor-figure(
  [Zylinder: Kreiskanten und Randpunkte],
  "anchor-cylinder-rim",
  {
    solids.darstellung(modus: "farbig")
    solids.zylinder((0, 0), radius: 1.4, hoehe: 2.8, ellipse: 0.28,
      name: "anchor-cylinder-rim", anchor: "south-face")
  },
  (
    "north-edge", "south-edge",
    "north-east-point", "north-west-point", "north-front-point", "north-back-point",
    "south-east-point", "south-west-point", "south-front-point", "south-back-point",
  ),
  columns: 2,
)

=== Kegel

#anchor-figure(
  [Kegel: Flächen, Kreiskante und Punkte],
  "anchor-cone",
  {
    solids.darstellung(modus: "farbig")
    solids.kegel((0, 0), radius: 1.4, hoehe: 2.8, ellipse: 0.28,
      name: "anchor-cone", anchor: "south-face")
  },
  (
    "center", "south-face", "side-face", "south-edge", "north-point",
    "south-east-point", "south-west-point", "south-front-point", "south-back-point",
  ),
  columns: 2,
)

=== Kugel

#anchor-figure(
  [Kugel: Mittelpunkt und Oberflächenpunkte],
  "anchor-sphere",
  {
    solids.darstellung(modus: "farbig")
    solids.kugel((0, 0), radius: 1.5, name: "anchor-sphere")
  },
  (
    "center", "north-point", "south-point", "east-point", "west-point",
    "front-point", "back-point",
  ),
  columns: 2,
)

=== Halbkugel

#anchor-figure(
  [Halbkugel: Flächen und Kreiskante],
  "anchor-hemisphere-faces",
  {
    solids.darstellung(modus: "farbig")
    solids.halbkugel((0, 0), radius: 1.5, projektion: "oben",
      name: "anchor-hemisphere-faces", anchor: "south-face")
  },
  ("center", "south-face", "curved-face", "south-edge"),
  columns: 2,
)

#anchor-figure(
  [Halbkugel: Pol und Randpunkte (`projektion: "oben"`)],
  "anchor-hemisphere-points",
  {
    solids.darstellung(modus: "farbig")
    solids.halbkugel((0, 0), radius: 1.5, projektion: "oben",
      name: "anchor-hemisphere-points", anchor: "south-face")
  },
  (
    "north-point", "south-east-point", "south-west-point",
    "south-front-point", "south-back-point",
  ),
  columns: 2,
)

#pagebreak()

=== Quader

#anchor-figure(
  [Quader: Flächenmitten],
  "anchor-cuboid-faces",
  {
    solids.darstellung(modus: "farbig")
    solids.quader((0, 0), breite: 3.4, hoehe: 2.2, tiefe: 2.4,
      name: "anchor-cuboid-faces", anchor: "south-face")
  },
  ("center", "north-face", "south-face", "east-face", "west-face", "front-face", "back-face"),
  columns: 2,
)

#anchor-figure(
  [Quader: Kantenmitten],
  "anchor-cuboid-edges",
  {
    solids.darstellung(modus: "farbig")
    solids.quader((0, 0), breite: 3.4, hoehe: 2.2, tiefe: 2.4,
      name: "anchor-cuboid-edges", anchor: "south-face")
  },
  (
    "north-front-edge", "north-back-edge", "north-east-edge", "north-west-edge",
    "south-front-edge", "south-back-edge", "south-east-edge", "south-west-edge",
    "east-front-edge", "east-back-edge", "west-front-edge", "west-back-edge",
  ),
  columns: 2,
)

#anchor-figure(
  [Quader: Ecken],
  "anchor-cuboid-points",
  {
    solids.darstellung(modus: "farbig")
    solids.quader((0, 0), breite: 3.4, hoehe: 2.2, tiefe: 2.4,
      name: "anchor-cuboid-points", anchor: "south-face")
  },
  (
    "north-east-front-point", "north-west-front-point",
    "north-east-back-point", "north-west-back-point",
    "south-east-front-point", "south-west-front-point",
    "south-east-back-point", "south-west-back-point",
  ),
  columns: 2,
)

=== Würfel

#anchor-figure(
  [Würfel: Flächenmitten],
  "anchor-cube-faces",
  {
    solids.darstellung(modus: "farbig")
    solids.wuerfel((0, 0), kantenlaenge: 2.8,
      name: "anchor-cube-faces", anchor: "south-face")
  },
  ("center", "north-face", "south-face", "east-face", "west-face", "front-face", "back-face"),
  columns: 2,
)

#anchor-figure(
  [Würfel: Kantenmitten],
  "anchor-cube-edges",
  {
    solids.darstellung(modus: "farbig")
    solids.wuerfel((0, 0), kantenlaenge: 2.8,
      name: "anchor-cube-edges", anchor: "south-face")
  },
  (
    "north-front-edge", "north-back-edge", "north-east-edge", "north-west-edge",
    "south-front-edge", "south-back-edge", "south-east-edge", "south-west-edge",
    "east-front-edge", "east-back-edge", "west-front-edge", "west-back-edge",
  ),
  columns: 2,
)

#anchor-figure(
  [Würfel: Ecken],
  "anchor-cube-points",
  {
    solids.darstellung(modus: "farbig")
    solids.wuerfel((0, 0), kantenlaenge: 2.8,
      name: "anchor-cube-points", anchor: "south-face")
  },
  (
    "north-east-front-point", "north-west-front-point",
    "north-east-back-point", "north-west-back-point",
    "south-east-front-point", "south-west-front-point",
    "south-east-back-point", "south-west-back-point",
  ),
  columns: 2,
)

#pagebreak()

=== Pyramide

#anchor-figure(
  [Pyramide: Flächenmitten],
  "anchor-pyramid-faces",
  {
    solids.darstellung(modus: "farbig")
    solids.pyramide((0, 0), breite: 3.4, hoehe: 3, tiefe: 2.5,
      name: "anchor-pyramid-faces", anchor: "south-face")
  },
  ("center", "south-face", "front-face", "east-face", "back-face", "west-face"),
  columns: 2,
)

#anchor-figure(
  [Pyramide: Kantenmitten],
  "anchor-pyramid-edges",
  {
    solids.darstellung(modus: "farbig")
    solids.pyramide((0, 0), breite: 3.4, hoehe: 3, tiefe: 2.5,
      name: "anchor-pyramid-edges", anchor: "south-face")
  },
  (
    "south-front-edge", "south-east-edge", "south-back-edge", "south-west-edge",
    "north-east-front-edge", "north-west-front-edge",
    "north-east-back-edge", "north-west-back-edge",
  ),
  columns: 2,
)

#anchor-figure(
  [Pyramide: Ecken],
  "anchor-pyramid-points",
  {
    solids.darstellung(modus: "farbig")
    solids.pyramide((0, 0), breite: 3.4, hoehe: 3, tiefe: 2.5,
      name: "anchor-pyramid-points", anchor: "south-face")
  },
  (
    "north-point", "south-east-front-point", "south-west-front-point",
    "south-east-back-point", "south-west-back-point",
  ),
  columns: 2,
)

=== Dreiecksprisma

#anchor-figure(
  [Prisma: Flächenmitten],
  "anchor-prism-faces",
  {
    solids.darstellung(modus: "farbig")
    solids.prisma((0, 0), breite: 3.2, hoehe: 2.5, tiefe: 2.4,
      name: "anchor-prism-faces", anchor: "south-face")
  },
  ("center", "front-face", "back-face", "south-face", "east-face", "west-face"),
  columns: 2,
)

#anchor-figure(
  [Prisma: Kantenmitten],
  "anchor-prism-edges",
  {
    solids.darstellung(modus: "farbig")
    solids.prisma((0, 0), breite: 3.2, hoehe: 2.5, tiefe: 2.4,
      name: "anchor-prism-edges", anchor: "south-face")
  },
  (
    "south-front-edge", "east-front-edge", "west-front-edge",
    "south-back-edge", "east-back-edge", "west-back-edge",
    "south-west-edge", "south-east-edge", "north-edge",
  ),
  columns: 2,
)

#anchor-figure(
  [Prisma: Ecken],
  "anchor-prism-points",
  {
    solids.darstellung(modus: "farbig")
    solids.prisma((0, 0), breite: 3.2, hoehe: 2.5, tiefe: 2.4,
      name: "anchor-prism-points", anchor: "south-face")
  },
  (
    "south-west-front-point", "south-east-front-point", "north-front-point",
    "south-west-back-point", "south-east-back-point", "north-back-point",
  ),
  columns: 2,
)

#pagebreak()

== Parameter im Bild

Jedes Beispiel unten ist mit den angegebenen Werten gezeichnet. Parameter, die
ein Element nur benennen oder platzieren – `position`, `name` und `anchor` –,
zeigen die Beispiele und der Ankeratlas oben.

=== Gemeinsame Darstellungsparameter

#grid(
  columns: (1fr, 1fr),
  gutter: 8pt,
  solid-example("darstellung(modus: \"umriss\")", {
    solids.darstellung(modus: "umriss")
    solids.kugel((0, 0), radius: 1.25)
  }),
  solid-example("darstellung(modus: \"farbig\")", {
    solids.darstellung(modus: "farbig")
    solids.kugel((0, 0), radius: 1.25)
  }),
  solid-example("farben: (akzent: …, linie: …)", {
    solids.darstellung(modus: "farbig")
    solids.kugel((0, 0), radius: 1.25,
      farben: (akzent: rgb("#d9b44a"), linie: rgb("#6b5520")))
  }),
  solid-example("je Körper modus: \"umriss\"", {
    solids.darstellung(modus: "farbig")
    solids.kugel((0, 0), radius: 1.25, modus: "umriss")
  }),
)

`solids.darstellung` setzt die Voreinstellung der Leinwand; `modus` oder `farben`
an einem Körper gehen ihr vor.

=== Cylinder

#grid(
  columns: (1fr, 1fr, 1fr),
  gutter: 6pt,
  solid-example("radius: 0.8, hoehe: 2.8", {
    solids.darstellung(modus: "farbig")
    solids.zylinder((0, 0), radius: 0.8, hoehe: 2.8, anchor: "south-face")
  }, length: 5mm),
  solid-example("radius: 1.3, hoehe: 1.8", {
    solids.darstellung(modus: "farbig")
    solids.zylinder((0, 0), radius: 1.3, hoehe: 1.8, anchor: "south-face")
  }, length: 5mm),
  solid-example("ellipse: 0.45", {
    solids.darstellung(modus: "farbig")
    solids.zylinder((0, 0), radius: 1.1, hoehe: 2.2, ellipse: 0.45,
      anchor: "south-face")
  }, length: 5mm),
  solid-example("deckflaeche: false", {
    solids.darstellung(modus: "farbig")
    solids.zylinder((0, 0), radius: 1.1, hoehe: 2.2, deckflaeche: false,
      anchor: "south-face")
  }, length: 5mm),
  solid-example("ringe: 3", {
    solids.darstellung(modus: "farbig")
    solids.zylinder((0, 0), radius: 1.1, hoehe: 2.2, ringe: 3,
      anchor: "south-face")
  }, length: 5mm),
  solid-example("ellipse: auto", {
    solids.darstellung(modus: "farbig")
    solids.zylinder((0, 0), radius: 1.1, hoehe: 2.2, ellipse: auto,
      anchor: "south-face")
  }, length: 5mm),
)

=== Kegel und Kugel

#grid(
  columns: (1fr, 1fr, 1fr),
  gutter: 6pt,
  solid-example("kegel: radius und hoehe", {
    solids.darstellung(modus: "farbig")
    solids.kegel((0, 0), radius: 1.2, hoehe: 2.8, anchor: "south-face")
  }, length: 5mm),
  solid-example("kegel: ellipse: 0.5", {
    solids.darstellung(modus: "farbig")
    solids.kegel((0, 0), radius: 1.2, hoehe: 2.8, ellipse: 0.5,
      anchor: "south-face")
  }, length: 5mm),
  solid-example("kugel: radius: 1.3", {
    solids.darstellung(modus: "farbig")
    solids.kugel((0, 0), radius: 1.3)
  }, length: 5mm),
  solid-example("aequator: true", {
    solids.darstellung(modus: "farbig")
    solids.kugel((0, 0), radius: 1.2, aequator: true)
  }, length: 5mm),
  solid-example("aequator: false", {
    solids.darstellung(modus: "farbig")
    solids.kugel((0, 0), radius: 1.2, aequator: false)
  }, length: 5mm),
)

#pagebreak()

=== Halbkugel: Projektion und Grundfläche

#grid(
  columns: (1fr, 1fr),
  gutter: 8pt,
  solid-example("projektion: vorne, ellipse: 0.3", {
    solids.darstellung(modus: "farbig")
    solids.halbkugel((0, 0), radius: 1.3, ellipse: 0.3,
      projektion: "vorne", anchor: "south-face")
  }),
  solid-example("projektion: vorne, grundflaeche: true", {
    solids.darstellung(modus: "farbig")
    solids.halbkugel((0, 0), radius: 1.3, ellipse: 0.3,
      projektion: "vorne", grundflaeche: true, anchor: "south-face")
  }),
  solid-example("projektion: oben, tiefenfaktor: 0.3", {
    solids.darstellung(modus: "farbig")
    solids.halbkugel((0, 0), radius: 1.3, projektion: "oben",
      tiefenfaktor: 0.3, anchor: "south-face")
  }),
  solid-example("projektion: oben, tiefenfaktor: 0.7", {
    solids.darstellung(modus: "farbig")
    solids.halbkugel((0, 0), radius: 1.3, projektion: "oben",
      tiefenfaktor: 0.7, anchor: "south-face")
  }),
)

`projektion: "vorne"` zeichnet die Grundfläche mit `ellipse`,
`projektion: "oben"` in Kavalierperspektive mit `tiefenfaktor` – denselben Wert
wie beim tragenden Quader, Würfel, Prisma oder der Pyramide wählen.

#solid-example("Würfel und Halbkugel: projektion: oben, tiefenfaktor: 0.5", {
  solids.darstellung(modus: "farbig")
  solids.wuerfel((0, 0), kantenlaenge: 2.6, tiefenfaktor: 0.5,
    name: "parameter-cube", anchor: "south-face")
  solids.halbkugel("parameter-cube.north-face", radius: 1.3,
    projektion: "oben", tiefenfaktor: 0.5, anchor: "south-face")
}, length: 5mm)

=== Quader und Würfel

#grid(
  columns: (1fr, 1fr, 1fr),
  gutter: 6pt,
  solid-example("breite: 3.5, hoehe: 1.8, tiefe: 1.5", {
    solids.darstellung(modus: "farbig")
    solids.quader((0, 0), breite: 3.5, hoehe: 1.8, tiefe: 1.5,
      anchor: "south-face")
  }, length: 4.5mm),
  solid-example("breite: 2.5, hoehe: 2.8, tiefe: 2.2", {
    solids.darstellung(modus: "farbig")
    solids.quader((0, 0), breite: 2.5, hoehe: 2.8, tiefe: 2.2,
      anchor: "south-face")
  }, length: 4.5mm),
  solid-example("wuerfel: kantenlaenge: 2.5", {
    solids.darstellung(modus: "farbig")
    solids.wuerfel((0, 0), kantenlaenge: 2.5, anchor: "south-face")
  }, length: 4.5mm),
  solid-example("tiefenfaktor: 0.25", {
    solids.darstellung(modus: "farbig")
    solids.wuerfel((0, 0), kantenlaenge: 2.5, tiefenfaktor: 0.25,
      anchor: "south-face")
  }, length: 4.5mm),
  solid-example("tiefenfaktor: 0.75", {
    solids.darstellung(modus: "farbig")
    solids.wuerfel((0, 0), kantenlaenge: 2.5, tiefenfaktor: 0.75,
      anchor: "south-face")
  }, length: 4.5mm),
)

#pagebreak()

=== Pyramide und Dreiecksprisma

#grid(
  columns: (1fr, 1fr, 1fr),
  gutter: 6pt,
  solid-example("pyramide: breite: 3, hoehe: 2.8, tiefe: 2", {
    solids.darstellung(modus: "farbig")
    solids.pyramide((0, 0), breite: 3, hoehe: 2.8, tiefe: 2,
      anchor: "south-face")
  }, length: 4.5mm),
  solid-example("pyramide: tiefenfaktor: 0.25", {
    solids.darstellung(modus: "farbig")
    solids.pyramide((0, 0), breite: 3, hoehe: 2.8, tiefe: 2,
      tiefenfaktor: 0.25, anchor: "south-face")
  }, length: 4.5mm),
  solid-example("pyramide: tiefenfaktor: 0.75", {
    solids.darstellung(modus: "farbig")
    solids.pyramide((0, 0), breite: 3, hoehe: 2.8, tiefe: 2,
      tiefenfaktor: 0.75, anchor: "south-face")
  }, length: 4.5mm),
  solid-example("prisma: breite: 3, hoehe: 2.4, tiefe: 2", {
    solids.darstellung(modus: "farbig")
    solids.prisma((0, 0), breite: 3, hoehe: 2.4, tiefe: 2,
      anchor: "south-face")
  }, length: 4.5mm),
  solid-example("prisma: tiefenfaktor: 0.25", {
    solids.darstellung(modus: "farbig")
    solids.prisma((0, 0), breite: 3, hoehe: 2.4, tiefe: 2,
      tiefenfaktor: 0.25, anchor: "south-face")
  }, length: 4.5mm),
  solid-example("prisma: tiefenfaktor: 0.75", {
    solids.darstellung(modus: "farbig")
    solids.prisma((0, 0), breite: 3, hoehe: 2.4, tiefe: 2,
      tiefenfaktor: 0.75, anchor: "south-face")
  }, length: 4.5mm),
)

=== Bemaßung

#grid(
  columns: (1fr, 1fr),
  gutter: 8pt,
  solid-example("striche: beide, beschriftung-anker: east", {
    solids.wuerfel((0, 0), kantenlaenge: 2.2, name: "dimension-a",
      anchor: "south-face")
    solids.bemassung(von: "dimension-a.south-west-front-point",
      bis: "dimension-a.north-west-front-point", abstand: -0.35,
      beschriftung: $h$, beschriftung-anker: "east")
  }),
  solid-example("striche: ende, hilfslinien: true", {
    solids.wuerfel((0, 0), kantenlaenge: 2.2, name: "dimension-b",
      anchor: "south-face")
    solids.bemassung(von: "dimension-b.south-front-edge",
      bis: "dimension-b.south-east-front-point", abstand: 0.45,
      striche: "ende", hilfslinien: true, strichlaenge: 0.28,
      beschriftung: $r$, beschriftung-abstand: 0.12, beschriftung-anker: "north",
      beschriftung-hintergrund: white, beschriftung-rand: 0.08)
  }),
)

Die Maßlinie nimmt beliebige CeTZ-Koordinaten. `abstand` rückt sie von den
gemessenen Punkten ab, `beschriftung-abstand` die Beschriftung von der Maßlinie.
`striche`, `strichlaenge` und `hilfslinien` bestimmen den Aufbau, `stroke`,
`beschriftung-hintergrund`, `beschriftung-rand` und `beschriftung-anker` das
Aussehen. `name` benennt die Maßlinie für weitere CeTZ-Bezüge.

#let solids-docs = tidy.parse-module(
  read("solids.typ"),
  name: "solids",
  scope: (solids: solids, cetz: cetz),
)

#tidy.show-module(
  solids-docs,
  style: tidy.styles.default,
  omit-private-definitions: true,
  omit-empty-param-descriptions: false,
)

#pagebreak()

= Modul `equations`

Das Modul `equations` sammelt die Schreibweisen, mit denen im Unterricht eine
Rechnung Schritt für Schritt entwickelt wird: ein Gleichungssystem zwischen zwei
senkrechten Strichen, farbig hervorgehobene Terme, die als Nächstes wegfallen,
und eine Notiz neben jeder Gleichung, was mit ihr geschieht.

```typ
#import "@preview/mathora:0.1.0": lgs, hervorheben, notiz, umformung

#lgs(
  nummern: true,
  ($hervorheben(2x) + 2y + 3z$, $15$),
  ($hervorheben(-x) + y + 2z$, $1$, notiz[$dot 2$, dann $+$ (I)]),
  ($hervorheben(-x) - 3y - 3z$, $-10$, notiz[$dot 2$, dann $+$ (I)]),
)
```

Anders als `plot3d` stehen diese Funktionen direkt auf oberster Ebene des
Pakets und lassen sich einzeln oder mit `*` importieren. Weitere Helfer:
`nummer(1)` für nummerierte Rechenschritte, `umformung[…]` für einen
beschrifteten Pfeil zwischen zwei Stufen, dazu die Farben `akzent`,
`akzent-hell` und `akzent-dunkel`.

#let equations-docs = tidy.parse-module(
  read("equations.typ"),
  name: "equations",
  scope: (
    equations: equations,
    lgs: equations.lgs,
    hervorheben: equations.hervorheben,
    notiz: equations.notiz,
    nummer: equations.nummer,
    umformung: equations.umformung,
    akzent: equations.akzent,
    akzent-hell: equations.akzent-hell,
    akzent-dunkel: equations.akzent-dunkel,
  ),
)

#tidy.show-module(
  equations-docs,
  style: tidy.styles.default,
  omit-private-definitions: true,
  omit-empty-param-descriptions: false,
)
