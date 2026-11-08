#import "../plot2d.typ"

// Reproduces the figure from xx-arbeiten/KQ2_2026_HT_Vorabi.typ (Wahlpflichtaufgabe 1):
// f dashed blue, F solid red, school-book axes, framed, minor grid at tick step.
#figure(
  plot2d.plot(
    x-range: (-1, 4),
    y-range: (-5, 41),
    x-tick-step: 1,
    y-tick-step: 10,
    grid: "both",
    size: (6, 6),
    {
      plot2d.add($f(x) = (-0.5 dot x^2 + 4.5) dot e^x$, dashed: true)
      plot2d.add($F(x) = (-0.5 dot x^2 + x + 3.5) dot e^x$)
    },
  ),
  caption: [Graphen],
)

#figure(
  plot2d.plot(
    x-range: (-3, 3),
    y-range: (-2, 4),
    x-tick-step: 1,
    y-tick-step: 1,
    size: (7, 4),
    frame: false,
    {
      plot2d.add($g(x) = x^2 - 1$, color: rgb("#eb811b"))
      plot2d.add-tangent($g(x) = x^2 - 1$, 1, color: blue, label: $t$)
      plot2d.add-point((1, 0), label: $B$)
      plot2d.hatch-area($g(x) = x^2 - 1$, -0.5, 0.5)
      plot2d.add-hline(-1, label: $y = -1$)
      plot2d.add-vline(1, label: $x = 1$)
    },
  ),
  caption: [Tangent, marked point, shaded area, auxiliary lines],
)
