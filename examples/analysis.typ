#import "../lib.typ": analysis as a, plot2d

#set page(paper: "a4", margin: 2cm)
#set text(size: 11pt)
#set document(title: "Mathora: Rechnen für Mathematikaufgaben")

= Steckbriefaufgabe

Gesucht ist eine ganzrationale Funktion dritten Grades mit
$f(0) = 10$, $f'(0) = 0$, $f(20) = 5$ und $f''(20) = 0$.

#let f = a.steckbrief(grad: 3,
  a.punkt(0, 10), a.steigung(0, 0), a.punkt(20, 5), a.kruemmung(20),
)
*Nur die Lösung*
#a.loesung(f)

*Mit Rechenweg*

#a.rechenweg(f)

Die vier Bedingungen werden beim Übersetzen automatisch geprüft.

#pagebreak()
= Funktion untersuchen

#let g = a.funktion($x^3 - 3x + 2$, name: $g$)
#let dg = a.ableitung(g)
#let F = a.stammfunktion(g)

Eine Ableitung lässt sich direkt als Gleichung ausgeben:
#a.loesung(dg)

$
  g(x) &= #g.formel \
  g'(x) &= #dg.formel \
  g''(x) &= #a.ableitung(g, ordnung: 2).formel \
  F(x) &= #F.formel + C
$

Nullstellen: $N = #a.loesungsmenge(a.nullstellen(g))$.

*Lokale Extrempunkte*
#a.punkttabelle(a.extrempunkte(g))

*Wende- und Sattelpunkte*
#a.punkttabelle(a.wendepunkte(g))

#plot2d.diagramm(x-bereich: (-2.5, 2.5), y-bereich: (-5, 8), y-schritt: 2,
  gitter: "haupt", size: (8, 5), {
    plot2d.graph(g, farbe: blue)
    plot2d.graph(dg, farbe: red, gestrichelt: true)
  },
)

#pagebreak()
= Integral und Flächeninhalt

#let h = a.funktion($x$)
Ein Integral berücksichtigt das Vorzeichen. Beim Flächeninhalt zählen die
Teilflächen oberhalb und unterhalb der x-Achse positiv:

$
  integral_(-1)^1 x dif x &= #a.integral(h, -1, 1) \
  A &= #a.flaeche(h, -1, 1)
$

Für die Fläche zwischen zwei Graphen:

#let k = a.funktion($-x$, name: $k$)
$ A = #a.flaeche(h, -1, 1, zwischen: k) $

Eine konkrete Lösung prüfen, ohne die Probe im Arbeitsblatt auszugeben:

```typst
#a.pruefe(a.integral(h, -1, 1), 0)
#a.pruefe(a.flaeche(h, -1, 1), 1)
```
#a.pruefe(a.integral(h, -1, 1), 0)
#a.pruefe(a.flaeche(h, -1, 1), 1)

= Lineares Gleichungssystem

#let result = a.loese(($2x + y = 5$, $x - y = 1$), variablen: ($x$, $y$))
#a.loesungstabelle(result)

Die berechneten Werte erfüllen beide Gleichungen; diese Probe läuft beim
Übersetzen automatisch.

= Graph des Steckbriefmodells

Die auf der ersten Seite bestimmte Funktion wird direkt gezeichnet:

#plot2d.diagramm(x-bereich: (-2, 22), y-bereich: (0, 12), x-schritt: 5,
  y-schritt: 2, gitter: "haupt", size: (9, 4), {
    plot2d.graph(f, bereich: (-2, 22))
  },
)
