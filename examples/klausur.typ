// Mixed exam: shared inputs feed all four views and native Assessio criteria.
#import "../lib.typ": (
  analysis as a, ergebnisse as e, geometrie as g, plot2d, plot3d,
  stochastik as s, unterricht as u,
)
#import "@local/assessio:0.1.0" as assessio
#import "@preview/cetz:0.5.2" as cetz
#let ausgabe = u.variante()
#let eingaben = (
  amplitude: float(sys.inputs.at("amplitude", default: "1")),
  hoehe: int(sys.inputs.at("hoehe", default: "3")),
  versuche: int(sys.inputs.at("versuche", default: "20")),
  erfolgsanteil: float(sys.inputs.at("erfolgsanteil", default: "0.3")),
  schwelle: int(sys.inputs.at("schwelle", default: "5")),
)
#assert(
  eingaben.amplitude != 0 and eingaben.hoehe > 0,
  message: "Für diese Klausur eine von null verschiedene Amplitude und positive Höhe wählen.",
)
#let f = a.funktion($#eingaben.amplitude (x^3-3x)$)
#let examination = a.untersuche(
  f,
  intervall: (-2, 2),
  teile: ("nullstellen", "extrempunkte", "monotonie"),
)
#let line = g.gerade(stuetzpunkt: (1, 2, eingaben.hoehe), richtung: (1, 0, -1))
#let plane = g.ebene-durch((0, 0, 0), (6, 0, 0), (0, 6, 0))
#let intersection = g.lage(line, plane)
#let X = s.binomial(n: eingaben.versuche, p: eingaben.erfolgsanteil)
#let probability = s.wahrscheinlichkeit(X, mindestens: eingaben.schwelle)
#let y-grenzen = (
  a.minimum(f, intervall: (-2, 2)).zahl - 1,
  a.maximum(f, intervall: (-2, 2)).zahl + 1,
)
#let registrieren(punkte, afb, beschreibung) = assessio.expectation(
  points: punkte,
  label: if afb == none { [] } else { text(afb) },
  beschreibung,
)
#set page(paper: "a4", margin: 2cm)
#set text(lang: "de", size: 10pt)
= Gemischte Klausur

#assessio.task(1, title: [Funktionsanalyse])[
  #assessio.subtask("a")[
    #u.aufgabe(
      [Untersuchen Sie $f(x)=#f.formel$ auf Nullstellen, Extrempunkte und Monotonie im Intervall $[-2;2]$.],
      examination,
      ausgabe: ausgabe,
      registrieren: registrieren,
      kriterien: (
        u.kriterium("nullstellen", "nullstellen", punkte: 2, afb: "I"),
        u.kriterium("extrema", "extrempunkte", punkte: 3, afb: "II"),
        u.kriterium("monotonie", "monotonie", punkte: 3, afb: "II"),
      ),
      skizze: () => plot2d.diagramm(x-bereich: (-2, 2), y-bereich: y-grenzen, {
        plot2d.graph(f)
        plot2d.punkte(..examination.extrempunkte, funktion: f, farbe: red)
      }),
    )
    #assessio.show-points(task: 1, part: "a")
  ]
]
#assessio.task(2, title: [Gerade und Ebene])[
  #assessio.subtask("a")[
    #u.aufgabe(
      [Bestimmen Sie den Schnitt von #line.wert und #plane.wert.],
      intersection,
      ausgabe: ausgabe,
      registrieren: registrieren,
      kriterien: (u.kriterium("schnitt", "loesung", punkte: 4, afb: "II"),),
      skizze: () => cetz.canvas(length: 5mm, {
        plot3d.diagramm(
          x-max: calc.max(6, 1 + eingaben.hoehe),
          y-max: 6,
          z-max: eingaben.hoehe + 1,
          size: (8, 5),
          {
            plot3d.ebene(plane)
            plot3d.gerade(line, parameter: (0, eingaben.hoehe))
            plot3d.schnittpunkt(intersection, style: (fill: red))
          },
        )
      }),
    )
    #assessio.show-points(task: 2, part: "a")
  ]
]
#assessio.task(3, title: [Binomialmodell])[
  #assessio.subtask("a")[
    #u.aufgabe(
      [In #eingaben.versuche unabhängigen Versuchen beträgt die Trefferwahrscheinlichkeit #e.runde(eingaben.erfolgsanteil, prozent: true, naeherung: false). Berechnen Sie die Wahrscheinlichkeit für mindestens #eingaben.schwelle Treffer.],
      probability,
      ausgabe: ausgabe,
      registrieren: registrieren,
      kriterien: (
        u.kriterium("ereignis", "ereignis", punkte: 2, afb: "II"),
        u.kriterium("wert", "loesung", punkte: 2, afb: "I"),
      ),
      skizze: () => s.histogramm(
        X,
        auswahl: (mindestens: eingaben.schwelle),
        hoehe: 2.5,
      ),
    )
    #assessio.show-points(task: 3, part: "a")
  ]
]
#if ausgabe == "erwartungshorizont" [
  #pagebreak()
  #assessio.show-rubric(mode: "all", split-parts: true)
]
