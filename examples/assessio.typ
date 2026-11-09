// One calculation for the question, self-check, rubric and worked solution.
// Requires the locally installed sibling package typst-assessio.
// Compile with --input ausgabe=aufgaben|selbstkontrolle|erwartungshorizont|musterloesung.
#import "../lib.typ": analysis as a, lgs, plot2d
#import "@local/assessio:0.1.0" as assessio

#set page(paper: "a4", margin: 2cm)
#set text(lang: "de", size: 10pt)

#let ausgabe = sys.inputs.at("ausgabe", default: "aufgaben")
#assert(
  ausgabe
    in ("aufgaben", "selbstkontrolle", "erwartungshorizont", "musterloesung"),
  message: "Ausgabe: aufgaben, selbstkontrolle, erwartungshorizont oder musterloesung.",
)

// Change these values once; all four document variants use them.
#let vorgaben = (start: 0, startwert: 10, ende: 20, endwert: 5, steigung: 0)
#assert(
  vorgaben.start < vorgaben.ende,
  message: "Der Intervallanfang muss vor dem Ende liegen.",
)
#let f = a.steckbrief(
  grad: 3,
  a.punkt(vorgaben.start, vorgaben.startwert),
  a.steigung(vorgaben.start, vorgaben.steigung),
  a.punkt(vorgaben.ende, vorgaben.endwert),
  a.kruemmung(vorgaben.ende),
)

// Determine a solution viewport from endpoints and all inner extrema.
#let intervall = (vorgaben.start, vorgaben.ende)
#let extrema = (
  a
    .extrempunkte(f)
    .filter(p => (
      intervall.first() <= p.koordinaten.first()
        and p.koordinaten.first() <= intervall.last()
    ))
)
#let y-werte = (
  (a.zahl(f, vorgaben.start), a.zahl(f, vorgaben.ende))
    + extrema.map(p => p.koordinaten.last())
)
#let rand = (vorgaben.ende - vorgaben.start) / 20
#let x-bereich = (vorgaben.start - rand, vorgaben.ende + rand)
#let y-bereich = (
  calc.floor(calc.min(0, ..y-werte)) - 1,
  calc.ceil(calc.max(0, ..y-werte)) + 1,
)
#let skizze() = plot2d.diagramm(
  x-bereich: x-bereich,
  y-bereich: y-bereich,
  x-schritt: (vorgaben.ende - vorgaben.start) / 4,
  y-schritt: calc.max(1, calc.ceil(
    (y-bereich.last() - y-bereich.first()) / 6,
  )),
  gitter: "haupt",
  size: (8, 4),
  {
    // The requested mathematical interval is narrower than the padded viewport.
    plot2d.graph(f, bereich: intervall, farbe: blue)
    plot2d.punkte(
      (vorgaben.start, a.zahl(f, vorgaben.start)),
      (vorgaben.ende, a.zahl(f, vorgaben.ende)),
      farbe: red,
      beschriftung: [Vorgegebene Punkte],
      funktion: f,
    )
  },
)

= Steckbriefaufgabe

#assessio.task(1, title: [Eine Funktion bestimmen])[
  #assessio.subtask("a")[
    Bestimmen Sie eine ganzrationale Funktion dritten Grades mit
    $f(#vorgaben.start) = #vorgaben.startwert$,
    $f'(#vorgaben.start) = #vorgaben.steigung$,
    $f(#vorgaben.ende) = #vorgaben.endwert$ und $f''(#vorgaben.ende) = 0$.
    #assessio.show-points(task: 1, part: "a")

    // Descriptions are collected for the rubric and stay out of the question.
    #assessio.expectation(points: 2, label: [II])[
      Übersetzt die Vorgaben in mathematische Bedingungen.
      #a.schritt(f, "bedingungen")
    ]
    #assessio.expectation(points: 2, label: [II])[
      Verwendet den kubischen Ansatz und die benötigten Ableitungen.
      #a.schritt(f, "ansatz")
    ]
    #assessio.expectation(points: 2, label: [II])[
      Stellt das zugehörige Gleichungssystem auf.
      #a.schritt(f, "gleichungssystem")
    ]
    #assessio.expectation(points: 2, label: [I])[
      Bestimmt die Koeffizienten:
      $a = #f.koeffizienten.a$, $b = #f.koeffizienten.b$,
      $c = #f.koeffizienten.c$, $d = #f.koeffizienten.d$.
    ]
    #assessio.expectation(points: 1, label: [I])[
      Gibt die Funktionsgleichung an: #a.loesung(f, block: false).
    ]
    #assessio.expectation(points: 1, label: [II])[
      Bestätigt die ursprünglichen Bedingungen durch Einsetzen.
      #a.schritt(f, "probe")
    ]

    #if ausgabe == "selbstkontrolle" [
      *Ergebnis zur Selbstkontrolle*
      #a.loesung(f)
    ]
    #if ausgabe == "musterloesung" [
      *Musterlösung*

      #a.rechenweg(f)
    ]
  ]
  #block(breakable: false)[
    #assessio.subtask("b")[
      Skizzieren Sie den Graphen im Intervall $lr([#vorgaben.start #text(";") #vorgaben.ende])$.
      #assessio.show-points(task: 1, part: "b")
      #assessio.expectation(points: 2, label: [II])[
        Zeichnet einen passenden Graphen im angegebenen Intervall und
        berücksichtigt die vorgegebenen Funktionswerte und Steigungen.
        Die Referenzskizze verwendet dieselbe berechnete Funktion.
      ]
      #if ausgabe in ("selbstkontrolle", "musterloesung") { skizze() }
    ]
  ]
]

#if ausgabe == "erwartungshorizont" [
  #pagebreak()
  #assessio.show-rubric(mode: "all", split-parts: true)

  *Referenzskizze zu Teilaufgabe b)*
  #skizze()
]
