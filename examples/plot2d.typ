#import "../plot2d.typ"

// Reproduces the figure from xx-arbeiten/KQ2_2026_HT_Vorabi.typ (Wahlpflichtaufgabe 1):
// f dashed blue, F solid red, school-book axes, framed, minor grid at tick step.
#figure(
  plot2d.diagramm(
    x-bereich: (-1, 4),
    y-bereich: (-5, 41),
    x-schritt: 1,
    y-schritt: 10,
    gitter: "beide",
    size: (6, 6),
    {
      plot2d.graph($f(x) = (-0.5 dot x^2 + 4.5) dot e^x$, gestrichelt: true)
      plot2d.graph($F(x) = (-0.5 dot x^2 + x + 3.5) dot e^x$)
    },
  ),
  caption: [Graphen],
)

#figure(
  plot2d.diagramm(
    x-bereich: (-3, 3),
    y-bereich: (-2, 4),
    x-schritt: 1,
    y-schritt: 1,
    size: (7, 4),
    rahmen: false,
    {
      plot2d.graph($g(x) = x^2 - 1$, farbe: rgb("#eb811b"))
      plot2d.tangente($g(x) = x^2 - 1$, 1, farbe: blue, beschriftung: $t$)
      plot2d.punkte((1, 0), beschriftung: $B$)
      plot2d.flaeche($g(x) = x^2 - 1$, -0.5, 0.5)
      plot2d.waagerechte(-1, beschriftung: $y = -1$)
      plot2d.senkrechte(1, beschriftung: $x = 1$)
    },
  ),
  caption: [Tangent, marked point, shaded area, auxiliary lines],
)
