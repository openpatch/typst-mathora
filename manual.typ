#import "@preview/tidy:0.4.3"
#import "@preview/cetz:0.5.2"
#import "plot3d.typ"
#import "solids.typ"
#import "equations.typ"
#import "analysis.typ"
#import "lib.typ": algebra, geometrie, stochastik, ergebnisse, unterricht, bereiche, plot2d

#set document(title: "mathora Manual", author: "Mike Barkmin")
#set page(paper: "a4", margin: 2cm, numbering: "1")
#set heading(numbering: "1.")
#set text(size: 11pt)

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
  supplement: [Figure],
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
  #text(size: 14pt, style: "italic")[Math Worksheet Toolkit for Typst]
  \
  #v(0.3em)
  #text(size: 11pt)[Version 0.1.0 · #link("https://github.com/openpatch/typst-mathora")]
]

#v(1.5em)
#line(length: 100%)
#v(0.5em)

A library for creating mathematics worksheets, exams, self-check answers,
marking criteria and worked solutions in Typst. Define the mathematical inputs
once and reuse them for calculations, task text and drawings.

#v(1em)
#outline(depth: 2)
#pagebreak()

= `analysis` Module

The `analysis` module provides German helpers for school mathematics. Define a
function once and reuse its exact formula for calculations, solutions and graphs.
The teacher API wraps #link("https://typst.app/universe/package/symbolica")[Symbolica 0.1.0]
and requires Typst 0.14.0 or newer.

== Steckbriefaufgaben

```typ
#import "@local/mathora:0.1.0": analysis as a

#let f = a.steckbrief(grad: 3,
  a.punkt(0, 10),
  a.steigung(0, 0),
  a.punkt(20, 5),
  a.kruemmung(20),
)

#a.loesung(f)
// #a.rechenweg(f) // For the full worked solution instead.
```

The following result is computed while compiling this manual. The four conditions
and the coefficient solution are checked by substitution:

#pagebreak()
#let teacher-function = analysis.steckbrief(grad: 3,
  analysis.punkt(0, 10), analysis.steigung(0, 0),
  analysis.punkt(20, 5), analysis.kruemmung(20),
)
#analysis.rechenweg(teacher-function)

The result also exposes `f.koeffizienten.a`, `f.koeffizienten.b`, etc.
Use `analysis.loesung(f)` for just the final function equation, or
`analysis.loesung(f, block: false)` inside a paragraph. The stored name and
variable are preserved, including for derivatives, tangents and antiderivatives.
Use `symmetrie: "y-achse"` or `symmetrie: "ursprung"` for an even or odd
polynomial ansatz. Insufficient, contradictory or geometrically invalid
conditions produce an error instead of an answer key.

#pagebreak()
== Conditions and calculations

#table(columns: (1fr, 1fr),
  table.header([*Helper*], [*Meaning*]),
  [`punkt(2, 5)`], [$f(2) = 5$],
  [`nullstelle(2)`], [$f(2) = 0$],
  [`steigung(2, -1.5)`], [$f'(2) = -1.5$],
  [`kruemmung(2)`], [$f''(2) = 0$],
  [`hochpunkt(2, y: 5)`], [Point and stationary value; maximum verified],
  [`tiefpunkt(2, y: 5)`], [Point and stationary value; minimum verified],
  [`extrempunkt(2, y: 5)`], [Point and stationary value; extremum verified],
  [`wendepunkt(2, y: 5)`], [Point and zero curvature; curvature change verified],
  [`sattelpunkt(2, y: 5)`], [Stationary inflection point verified],
)

The optional `y` can be omitted when only the x-coordinate is known. A bare
`kruemmung(2)` checks only the stated second derivative. A `wendepunkt(2)`
additionally requires an actual change of curvature. A zero second derivative
alone does not establish an inflection point. Likewise, `integral` computes a
signed integral, while `flaeche` computes a nonnegative geometric area.

```typ
#let g = a.funktion($x^3 - 3x + 2$)
#let dg = a.ableitung(g)
#let F = a.stammfunktion(g)

$ g'(x) = #dg.formel $
$ N = #a.loesungsmenge(a.nullstellen(g)) $
#a.punkttabelle(a.extrempunkte(g))
#a.punkttabelle(a.wendepunkte(g))
$ integral_0^2 g(x) dif x = #a.integral(g, 0, 2) $
#a.pruefe(a.wert(g, 2), 4)
```

`wert` returns exact math content; `zahl` returns a numerical value.
`ableitung(f, ordnung: 2)` and `tangente(f, 2)` return functions with `.formel`
and `.graph`. `stammfunktion` returns a concrete antiderivative without a free
constant and verifies it by differentiation; add $C$ in the displayed formula
when describing the whole family.

`flaeche(f, a, b)` adds the absolute values of the integrals between successive
roots. Use `zwischen: g` for the area between two graphs. `mittelwert(f, a, b)`
computes the mean function value. `plot2d.add(f)` accepts these function values
directly, as do the tangent and area drawing helpers.

`loese(($2x + y = 5$, $x - y = 1$), variablen: ($x$, $y$))` solves a system with
one fully established real solution and verifies it by substitution. The result
provides `.werte.x`, `.werte.y` and can be displayed with `loesungstabelle`.

Root finding additionally supports certified algebraic families, affine
sin/cos/exp and polynomial times exp. Periodic searches need a finite interval.
Domain holes are preserved after cancellation; definite integrals check their
entire interval. `minimum` and `maximum` compare endpoints and all inner
candidates, including ties and constant functions. Decimal literals are converted to
exact fractions before computation; use a decimal point in source. The plain
letter $e$ is interpreted as Euler's number.

`examples/analysis.typ` provides a compilable document with graphs and solutions.
`API.md` lists all public teacher helpers, their prerequisites and supported
function families.

#pagebreak()
= Worksheets, exams and solutions

`analysis`, `algebra`, `geometrie` and `stochastik` share three presentation
helpers. Calculations and their checks run regardless of the selected output.

#table(columns: (1fr, 2fr),
  table.header([*Helper*], [*Use*]),
  [`loesung(result)`], [A short final answer for self-checking.],
  [`schritt(result, "id")`], [A particular calculated step for a marking criterion.],
  [`rechenweg(result)`], [The ordered calculation steps for a worked solution.],
)

Available steps are listed in `result.schritte`, with an `id`, `titel` and
`inhalt`. Unknown step names produce an error. The teacher chooses points,
assessment levels (AFB), contextual explanations and accepted alternative methods.
A step can be used directly in Assessio's `expectation`:

```typ
#assessio.expectation(points: 2, label: [II])[
  #analysis.schritt(f, "gleichungssystem")
]
```

== One task, four document views

`unterricht.aufgabe` displays a question and selects its solution content from
the same result. The default is the student view; `unterricht.variante` reads
the `ausgabe` compiler input.

#table(columns: (1fr, 2fr),
  table.header([*`ausgabe` value*], [*Displayed content*]),
  [`aufgaben`], [Question and any explicitly provided task drawing.],
  [`selbstkontrolle`], [Question, final answer and optional solution drawing.],
  [`erwartungshorizont`], [Question and selected criteria with calculated steps and points.],
  [`musterloesung`], [Question, worked calculation and optional solution drawing.],
)

The following complete example keeps the question's conditions, answers and
criteria together:

```typ
#import "@local/mathora:0.1.0": analysis as a, unterricht as u

#let f = a.steckbrief(grad: 3,
  a.punkt(0, 10), a.steigung(0, 0),
  a.punkt(20, 5), a.kruemmung(20),
)

#u.aufgabe(
  [Bestimmen Sie einen kubischen Funktionsterm:
   #a.schritt(f, "bedingungen")],
  f,
  kriterien: (
    u.kriterium("system", "gleichungssystem", punkte: 3, afb: "II"),
    u.kriterium("probe", "probe", punkte: 2, afb: "II"),
  ),
)
```

Save the example as `aufgabe.typ` and select a view when compiling:

```sh
typst compile --input ausgabe=aufgaben aufgabe.typ aufgaben.pdf
typst compile --input ausgabe=selbstkontrolle aufgabe.typ selbstkontrolle.pdf
typst compile --input ausgabe=erwartungshorizont aufgabe.typ erwartungshorizont.pdf
typst compile --input ausgabe=musterloesung aufgabe.typ musterloesung.pdf
```

Use `aufgabenbild: () => ...` for a drawing needed to solve the task and
`skizze: () => ...` for a solution drawing. A solution drawing appears only in
the self-check and worked-solution views.

For Assessio, supply `registrieren: (punkte, afb, beschreibung) =>
assessio.expectation(points: punkte, label: if afb == none { [] } else { text(afb) }, beschreibung)` inside
the corresponding task or subtask. Assessio then collects the criteria for its
rubric. Specify both `task:` and `part:` when using `show-points`.
Criterion IDs must be unique within each `unterricht.aufgabe` call.

`examples/kapitel.typ` contains exercises grouped by mathematical subject;
`examples/klausur.typ` combines function analysis, geometry and binomial
probabilities with Assessio. Each source generates all four views.

== Algebra and geometry

`algebra.gauss` displays actual elementary row operations and free parameters.
It checks solutions against every original equation. `algebra.loese` also
supports fully established finite nonlinear solution sets; `analysis.loese`
requires a unique solution.

#algebra.rechenweg(algebra.gauss(($2x+y=5$, $x-y=1$)))

`geometrie` calculates vectors, lines, planes, intersections and their relative
positions. Directions must be nonzero, and points defining a plane must span
one. Projections and shadows also check the ray parameter. Choose physical
dimensions when calculating lengths, areas and volumes; drawing parameters
control the appearance of a figure.

#let lehrer-gerade=geometrie.gerade(stuetzpunkt:(1,2,3),richtung:(1,0,-1))
#let lehrer-ebene=geometrie.koordinatenebene(normal:(0,0,1),wert:0)
#geometrie.rechenweg(geometrie.lage(lehrer-gerade,lehrer-ebene))

== Data and probability

`stochastik.daten` uses empirical variance with divisor $n$ by default.
`korrigiert: true` selects $n-1$ and the notation $s^2$/$s$. Quartiles are
medians of the lower and upper halves, excluding the overall median for an odd
sample size. Boxplot whiskers extend to the minimum and maximum. Use
`verteilung` to define a random variable from values and probabilities.

`binomial` provides distribution statistics, the probability formula and event
probabilities. Histograms and cumulative plots use the same distribution.
`mindestversuche` checks both the selected trial count and its predecessor.
`prognoseintervall` finds the smallest symmetric radius around $mu$ with the
requested coverage. `sigma-intervall` checks $sigma > 3$ and calculates the
actual binomial coverage. `simuliere` and `stichprobe` use reproducible seeds.

#let lehrer-binomial=stochastik.binomial(n:10,p:0.5)
#let lehrer-wahrscheinlichkeit=stochastik.wahrscheinlichkeit(lehrer-binomial,mindestens:3)
#stochastik.rechenweg(lehrer-wahrscheinlichkeit)
#stochastik.histogramm(lehrer-binomial,auswahl:(mindestens:3))

== Checking drawings and output

`plot2d.add` adopts the plot window and separates branches at domain holes.
Open boundaries require an explicit y-range. `add-point(..., funktion: f)`
checks point coordinates and the visibility of required points. Tangents to
Mathora functions are calculated symbolically. Axis labels use the function's
variable and optional `x-einheit:`/`y-einheit:` units. `plot3d.add-gerade`,
`add-ebene` and `add-schnitt` use the same geometric objects as the calculation.
Oblique projection changes the apparent angles; angle labels use the calculated
spatial values.

`gleiche-einheiten: true` fits the drawing into the requested size while using
the same length scale on both axes; supply `y-range:` explicitly.
`analysis.mittelwertdaten` provides the interval mean together with its
integration and normalization steps for answers, criteria and worked solutions.

`ergebnisse.zahl` rounds only the displayed value, with decimal comma, percent
and $approx$ formatting. `umrechnen` uses exact conversion factors and checks
dimensions. Month/year conversions need an explicit days convention. Numerical
methods carry approximation information; unsupported complete solution searches
produce an error. `API.md` documents the full prerequisites and limits.

Before distributing a document, inspect its final layout and drawings. The
teacher decides task suitability, interpretation and assessment; mathematical
checks apply to the documented inputs and supported function families.

#pagebreak()
= `plot3d` Module

The `plot3d` module provides a 3D coordinate system rendered via oblique cabinet
projection. Axes are labelled and support configurable grid lines, tick marks,
and range. Plot elements — points, lines, and vectors — are constructed with
dedicated helper functions and passed as positional arguments to `plot`.

The module depends on #link("https://typst.app/universe/package/cetz")[CeTZ] and
must be used inside a `cetz.canvas` call:

```typ
#import "@preview/mathora:0.1.0": plot3d
#import "@preview/cetz:0.5.2"

#cetz.canvas(length: 0.6cm, {
  plot3d.plot(
    x-min: 0, x-max: 6,
    y-min: 0, y-max: 6,
    z-min: 0, z-max: 4,
    {
      plot3d.add-vector((2, 3, 1), label: $bold(v)$)
      plot3d.add-point((0, 0, 0), label: $O$)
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

= `solids` Module

The `solids` module extends CeTZ with school-style pseudo-3D solids. Its
functions are native CeTZ elements and must be used inside one shared
`cetz.canvas`. They accept a position as their first argument and follow the
usual `name` and `anchor` conventions.

```typ
#import "@local/mathora:0.1.0": solids
#import "@preview/cetz:0.5.2"

#cetz.canvas(length: 7mm, {
  solids.set-mode(mode: "color")
  solids.cylinder(
    (0, 0),
    radius: 1.2,
    height: 2.5,
    name: "body",
    anchor: "south-face",
  )
})
```

The default palette can be changed per drawing. Only the keys that should
differ need to be supplied:

```typ
#cetz.canvas({
  solids.set-mode(mode: "color")
  solids.sphere(
    (0, 0),
    colors: (accent: rgb("#d9b44a"), line: rgb("#6b5520")),
  )
})
```

The available solids are `cylinder`, `cone`, `sphere`, `hemisphere`, `cuboid`,
`cube`, `pyramid`, and `prism`.

Cuboids, cubes, pyramids, and prisms use cabinet-style depth projection. Their
receding edges default to half their geometric depth. Change this with
`depth-scale`; for example, `depth-scale: 0.65` gives a deeper projection.

Each named solid exposes semantic topology anchors independently of its
projected bounds. All solids have `center`; ambiguous bare compass and
bounding-box anchors are deliberately omitted.

- Cylinder: `north-face`, `south-face`, `side-face`, `north-edge`,
  `south-edge`; four `north-*-point` and four `south-*-point` rim landmarks;
  `east-surface`, `west-surface`, `front-surface`, `back-surface`
- Cone: `south-face`, `side-face`, `south-edge`, `north-point`, and four
  `south-*-point` rim landmarks
- Sphere: `north-point`, `south-point`, `east-point`, `west-point`,
  `front-point`, and `back-point`
- Hemisphere: `south-face`, `curved-face`, `south-edge`, `north-point`, and
  four `south-*-point` rim landmarks

This allows compound drawings to use ordinary CeTZ anchor coordinates:

```typ
#cetz.canvas(length: 7mm, {
  solids.set-mode(mode: "color")
  solids.cylinder(
    (0, 0),
    radius: radius,
    height: 1.5,
    ellipse: ellipse,
    top-face: false,
    rings: 3,
    name: "body",
    anchor: "south-face",
  ),
  solids.hemisphere(
    "body.north-face",
    radius: radius,
    ellipse: ellipse,
    base-face: false,
    name: "roof",
    anchor: "south-face",
  ),
})
```

Cuboids and cubes expose their complete projected 3D topology. Face centres
use one direction, such as `north-face`, `south-face`, or `front-face`. Edge
centres combine two directions, such as `north-front-edge` or
`south-east-edge`. Vertices combine three directions, such as
`north-east-front-point`. All six faces, twelve edges, and eight vertices are
available this way.

- Faces: `north-face`, `south-face`, `east-face`, `west-face`, `front-face`,
  `back-face`
- Edges: `north-front-edge`, `north-back-edge`, `north-east-edge`,
  `north-west-edge`, `south-front-edge`, `south-back-edge`,
  `south-east-edge`, `south-west-edge`, `east-front-edge`, `east-back-edge`,
  `west-front-edge`, `west-back-edge`
- Points: `north-east-front-point`, `north-west-front-point`,
  `north-east-back-point`, `north-west-back-point`,
  `south-east-front-point`, `south-west-front-point`,
  `south-east-back-point`, `south-west-back-point`

The square pyramid exposes `south-face`, the four lateral face centres, four
`south-*-edge` base edges, four `north-*-edge` lateral edges, `north-point`,
and four `south-*-point` base vertices. The triangular prism exposes
`front-face`, `back-face`, `south-face`, `east-face`, and `west-face`; its nine
edge centres and six vertices follow the same directional naming scheme.

```typ
solids.cube(
  (0, 0),
  anchor: "south-face",
  edge-length: 2 * radius,
  depth-scale: 0.5,
  name: "body",
)
solids.hemisphere(
  "body.north-face",
  anchor: "south-face",
  radius: radius,
  projection: "top",
  depth-scale: 0.5,
  name: "roof",
)
```

For a hemisphere resting on a cuboid face, `projection: "top"` projects its
base circle into the same cabinet plane. When both solids use the same
`depth-scale`, a diameter equal to the cube edge touches the centres of all
four edges of the north face.

`dimension` accepts any two CeTZ coordinates. It resolves their direction and
automatically rotates its end ticks, offset, and label placement:

```typ
#cetz.canvas(length: 7mm, {
  // ... named body and roof from the previous example
  solids.dimension(
    start: "body.south-face",
    end: "roof.north-point",
    offset: -(radius + 0.35),
    label: $10 upright(m)$,
    label-anchor: "east",
  ),
  solids.dimension(
    start: "body.south-face",
    end: "body.south-east-point",
    offset: 0.3,
    label: $r$,
    label-anchor: "north",
  ),
})
```

Positive `offset` points clockwise-normal to `start` → `end`: right of an
upward dimension and below a rightward one. Use `ticks: "both"`, `"end"`, or
`"none"`; `extensions: true` adds witness lines back to the measured anchors.

#align(center, cetz.canvas(length: 7mm, {
  solids.set-mode(mode: "color")
  solids.cylinder((0, 0), radius: 0.65, height: 1.5, ellipse: 0.16,
    top-face: false, rings: 3, name: "body", anchor: "south-face")
  solids.hemisphere("body.north-face", radius: 0.65, ellipse: 0.16,
    base-face: false, name: "roof", anchor: "south-face")
  solids.dimension(start: "body.south-face", end: "roof.north-point",
    offset: -0.95, label: $10 upright(m)$, label-anchor: "east")
  solids.dimension(start: "body.south-east-point", end: "body.north-east-point",
    offset: 0.3, label: $h$, label-anchor: "east")
  solids.dimension(start: "body.south-face", end: "body.south-east-point",
    offset: 0.3, label: $r$, label-anchor: "north")
}))

#pagebreak()

== Anchor atlas

The numbered markers below are placed by resolving the actual CeTZ anchors.
Consequently, these drawings also serve as executable examples of every
documented anchor.

=== Cylinder

#anchor-figure(
  [Cylinder faces and lateral-surface landmarks],
  "anchor-cylinder-faces",
  {
    solids.set-mode(mode: "color")
    solids.cylinder((0, 0), radius: 1.4, height: 2.8, ellipse: 0.28,
      name: "anchor-cylinder-faces", anchor: "south-face")
  },
  (
    "center", "north-face", "south-face", "side-face",
    "east-surface", "west-surface", "front-surface", "back-surface",
  ),
  columns: 2,
)

#anchor-figure(
  [Cylinder circular edges and rim points],
  "anchor-cylinder-rim",
  {
    solids.set-mode(mode: "color")
    solids.cylinder((0, 0), radius: 1.4, height: 2.8, ellipse: 0.28,
      name: "anchor-cylinder-rim", anchor: "south-face")
  },
  (
    "north-edge", "south-edge",
    "north-east-point", "north-west-point", "north-front-point", "north-back-point",
    "south-east-point", "south-west-point", "south-front-point", "south-back-point",
  ),
  columns: 2,
)

=== Cone

#anchor-figure(
  [Cone faces, circular edge, and points],
  "anchor-cone",
  {
    solids.set-mode(mode: "color")
    solids.cone((0, 0), radius: 1.4, height: 2.8, ellipse: 0.28,
      name: "anchor-cone", anchor: "south-face")
  },
  (
    "center", "south-face", "side-face", "south-edge", "north-point",
    "south-east-point", "south-west-point", "south-front-point", "south-back-point",
  ),
  columns: 2,
)

=== Sphere

#anchor-figure(
  [Sphere centre and directional surface points],
  "anchor-sphere",
  {
    solids.set-mode(mode: "color")
    solids.sphere((0, 0), radius: 1.5, name: "anchor-sphere")
  },
  (
    "center", "north-point", "south-point", "east-point", "west-point",
    "front-point", "back-point",
  ),
  columns: 2,
)

=== Hemisphere

#anchor-figure(
  [Hemisphere faces and circular edge],
  "anchor-hemisphere-faces",
  {
    solids.set-mode(mode: "color")
    solids.hemisphere((0, 0), radius: 1.5, projection: "top",
      name: "anchor-hemisphere-faces", anchor: "south-face")
  },
  ("center", "south-face", "curved-face", "south-edge"),
  columns: 2,
)

#anchor-figure(
  [Hemisphere apex and base-rim points (`projection: "top"`)],
  "anchor-hemisphere-points",
  {
    solids.set-mode(mode: "color")
    solids.hemisphere((0, 0), radius: 1.5, projection: "top",
      name: "anchor-hemisphere-points", anchor: "south-face")
  },
  (
    "north-point", "south-east-point", "south-west-point",
    "south-front-point", "south-back-point",
  ),
  columns: 2,
)

#pagebreak()

=== Cuboid

#anchor-figure(
  [Cuboid face centres],
  "anchor-cuboid-faces",
  {
    solids.set-mode(mode: "color")
    solids.cuboid((0, 0), width: 3.4, height: 2.2, depth: 2.4,
      name: "anchor-cuboid-faces", anchor: "south-face")
  },
  ("center", "north-face", "south-face", "east-face", "west-face", "front-face", "back-face"),
  columns: 2,
)

#anchor-figure(
  [Cuboid edge centres],
  "anchor-cuboid-edges",
  {
    solids.set-mode(mode: "color")
    solids.cuboid((0, 0), width: 3.4, height: 2.2, depth: 2.4,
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
  [Cuboid vertices],
  "anchor-cuboid-points",
  {
    solids.set-mode(mode: "color")
    solids.cuboid((0, 0), width: 3.4, height: 2.2, depth: 2.4,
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

=== Cube

#anchor-figure(
  [Cube face centres],
  "anchor-cube-faces",
  {
    solids.set-mode(mode: "color")
    solids.cube((0, 0), edge-length: 2.8,
      name: "anchor-cube-faces", anchor: "south-face")
  },
  ("center", "north-face", "south-face", "east-face", "west-face", "front-face", "back-face"),
  columns: 2,
)

#anchor-figure(
  [Cube edge centres],
  "anchor-cube-edges",
  {
    solids.set-mode(mode: "color")
    solids.cube((0, 0), edge-length: 2.8,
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
  [Cube vertices],
  "anchor-cube-points",
  {
    solids.set-mode(mode: "color")
    solids.cube((0, 0), edge-length: 2.8,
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

=== Pyramid

#anchor-figure(
  [Pyramid face centres],
  "anchor-pyramid-faces",
  {
    solids.set-mode(mode: "color")
    solids.pyramid((0, 0), width: 3.4, height: 3, depth: 2.5,
      name: "anchor-pyramid-faces", anchor: "south-face")
  },
  ("center", "south-face", "front-face", "east-face", "back-face", "west-face"),
  columns: 2,
)

#anchor-figure(
  [Pyramid edge centres],
  "anchor-pyramid-edges",
  {
    solids.set-mode(mode: "color")
    solids.pyramid((0, 0), width: 3.4, height: 3, depth: 2.5,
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
  [Pyramid vertices],
  "anchor-pyramid-points",
  {
    solids.set-mode(mode: "color")
    solids.pyramid((0, 0), width: 3.4, height: 3, depth: 2.5,
      name: "anchor-pyramid-points", anchor: "south-face")
  },
  (
    "north-point", "south-east-front-point", "south-west-front-point",
    "south-east-back-point", "south-west-back-point",
  ),
  columns: 2,
)

=== Triangular prism

#anchor-figure(
  [Prism face centres],
  "anchor-prism-faces",
  {
    solids.set-mode(mode: "color")
    solids.prism((0, 0), width: 3.2, height: 2.5, depth: 2.4,
      name: "anchor-prism-faces", anchor: "south-face")
  },
  ("center", "front-face", "back-face", "south-face", "east-face", "west-face"),
  columns: 2,
)

#anchor-figure(
  [Prism edge centres],
  "anchor-prism-edges",
  {
    solids.set-mode(mode: "color")
    solids.prism((0, 0), width: 3.2, height: 2.5, depth: 2.4,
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
  [Prism vertices],
  "anchor-prism-points",
  {
    solids.set-mode(mode: "color")
    solids.prism((0, 0), width: 3.2, height: 2.5, depth: 2.4,
      name: "anchor-prism-points", anchor: "south-face")
  },
  (
    "south-west-front-point", "south-east-front-point", "north-front-point",
    "south-west-back-point", "south-east-back-point", "north-back-point",
  ),
  columns: 2,
)

#pagebreak()

== Visual parameter reference

Every example below is rendered by the documented parameter values. Parameters
that only identify or place an element—`position`, `name`, and `anchor`—are
demonstrated by the compositions and anchor atlas above.

=== Common style parameters

#grid(
  columns: (1fr, 1fr),
  gutter: 8pt,
  solid-example("mode: outline", {
    solids.set-mode(mode: "outline")
    solids.sphere((0, 0), radius: 1.25)
  }),
  solid-example("mode: color", {
    solids.set-mode(mode: "color")
    solids.sphere((0, 0), radius: 1.25)
  }),
  solid-example("colors: (accent: gold, line: brown)", {
    solids.set-mode(mode: "color")
    solids.sphere((0, 0), radius: 1.25,
      colors: (accent: rgb("#d9b44a"), line: rgb("#6b5520")))
  }),
  solid-example("per-solid mode: outline", {
    solids.set-mode(mode: "color")
    solids.sphere((0, 0), radius: 1.25, mode: "outline")
  }),
)

`solids.set-mode` changes the canvas default. A solid's own `mode` or `colors`
argument overrides that default locally.

=== Cylinder

#grid(
  columns: (1fr, 1fr, 1fr),
  gutter: 6pt,
  solid-example("radius: 0.8, height: 2.8", {
    solids.set-mode(mode: "color")
    solids.cylinder((0, 0), radius: 0.8, height: 2.8, anchor: "south-face")
  }, length: 5mm),
  solid-example("radius: 1.3, height: 1.8", {
    solids.set-mode(mode: "color")
    solids.cylinder((0, 0), radius: 1.3, height: 1.8, anchor: "south-face")
  }, length: 5mm),
  solid-example("ellipse: 0.45", {
    solids.set-mode(mode: "color")
    solids.cylinder((0, 0), radius: 1.1, height: 2.2, ellipse: 0.45,
      anchor: "south-face")
  }, length: 5mm),
  solid-example("top-face: false", {
    solids.set-mode(mode: "color")
    solids.cylinder((0, 0), radius: 1.1, height: 2.2, top-face: false,
      anchor: "south-face")
  }, length: 5mm),
  solid-example("rings: 3", {
    solids.set-mode(mode: "color")
    solids.cylinder((0, 0), radius: 1.1, height: 2.2, rings: 3,
      anchor: "south-face")
  }, length: 5mm),
  solid-example("ellipse: auto", {
    solids.set-mode(mode: "color")
    solids.cylinder((0, 0), radius: 1.1, height: 2.2, ellipse: auto,
      anchor: "south-face")
  }, length: 5mm),
)

=== Cone and sphere

#grid(
  columns: (1fr, 1fr, 1fr),
  gutter: 6pt,
  solid-example("cone: radius and height", {
    solids.set-mode(mode: "color")
    solids.cone((0, 0), radius: 1.2, height: 2.8, anchor: "south-face")
  }, length: 5mm),
  solid-example("cone: ellipse: 0.5", {
    solids.set-mode(mode: "color")
    solids.cone((0, 0), radius: 1.2, height: 2.8, ellipse: 0.5,
      anchor: "south-face")
  }, length: 5mm),
  solid-example("sphere: radius: 1.3", {
    solids.set-mode(mode: "color")
    solids.sphere((0, 0), radius: 1.3)
  }, length: 5mm),
  solid-example("equator: true", {
    solids.set-mode(mode: "color")
    solids.sphere((0, 0), radius: 1.2, equator: true)
  }, length: 5mm),
  solid-example("equator: false", {
    solids.set-mode(mode: "color")
    solids.sphere((0, 0), radius: 1.2, equator: false)
  }, length: 5mm),
)

#pagebreak()

=== Hemisphere projection and base

#grid(
  columns: (1fr, 1fr),
  gutter: 8pt,
  solid-example("projection: front, ellipse: 0.3", {
    solids.set-mode(mode: "color")
    solids.hemisphere((0, 0), radius: 1.3, ellipse: 0.3,
      projection: "front", anchor: "south-face")
  }),
  solid-example("projection: front, base-face: true", {
    solids.set-mode(mode: "color")
    solids.hemisphere((0, 0), radius: 1.3, ellipse: 0.3,
      projection: "front", base-face: true, anchor: "south-face")
  }),
  solid-example("projection: top, depth-scale: 0.3", {
    solids.set-mode(mode: "color")
    solids.hemisphere((0, 0), radius: 1.3, projection: "top",
      depth-scale: 0.3, anchor: "south-face")
  }),
  solid-example("projection: top, depth-scale: 0.7", {
    solids.set-mode(mode: "color")
    solids.hemisphere((0, 0), radius: 1.3, projection: "top",
      depth-scale: 0.7, anchor: "south-face")
  }),
)

`projection: "front"` uses `ellipse` for the base. `projection: "top"` uses
the cabinet projection and `depth-scale`; use the same value on the supporting
cuboid, cube, pyramid, or prism.

#solid-example("matching cube and hemisphere: projection: top, depth-scale: 0.5", {
  solids.set-mode(mode: "color")
  solids.cube((0, 0), edge-length: 2.6, depth-scale: 0.5,
    name: "parameter-cube", anchor: "south-face")
  solids.hemisphere("parameter-cube.north-face", radius: 1.3,
    projection: "top", depth-scale: 0.5, anchor: "south-face")
}, length: 5mm)

=== Cuboid and cube

#grid(
  columns: (1fr, 1fr, 1fr),
  gutter: 6pt,
  solid-example("width: 3.5, height: 1.8, depth: 1.5", {
    solids.set-mode(mode: "color")
    solids.cuboid((0, 0), width: 3.5, height: 1.8, depth: 1.5,
      anchor: "south-face")
  }, length: 4.5mm),
  solid-example("width: 2.5, height: 2.8, depth: 2.2", {
    solids.set-mode(mode: "color")
    solids.cuboid((0, 0), width: 2.5, height: 2.8, depth: 2.2,
      anchor: "south-face")
  }, length: 4.5mm),
  solid-example("cube: edge-length: 2.5", {
    solids.set-mode(mode: "color")
    solids.cube((0, 0), edge-length: 2.5, anchor: "south-face")
  }, length: 4.5mm),
  solid-example("depth-scale: 0.25", {
    solids.set-mode(mode: "color")
    solids.cube((0, 0), edge-length: 2.5, depth-scale: 0.25,
      anchor: "south-face")
  }, length: 4.5mm),
  solid-example("depth-scale: 0.75", {
    solids.set-mode(mode: "color")
    solids.cube((0, 0), edge-length: 2.5, depth-scale: 0.75,
      anchor: "south-face")
  }, length: 4.5mm),
)

#pagebreak()

=== Pyramid and triangular prism

#grid(
  columns: (1fr, 1fr, 1fr),
  gutter: 6pt,
  solid-example("pyramid: width: 3, height: 2.8, depth: 2", {
    solids.set-mode(mode: "color")
    solids.pyramid((0, 0), width: 3, height: 2.8, depth: 2,
      anchor: "south-face")
  }, length: 4.5mm),
  solid-example("pyramid: depth-scale: 0.25", {
    solids.set-mode(mode: "color")
    solids.pyramid((0, 0), width: 3, height: 2.8, depth: 2,
      depth-scale: 0.25, anchor: "south-face")
  }, length: 4.5mm),
  solid-example("pyramid: depth-scale: 0.75", {
    solids.set-mode(mode: "color")
    solids.pyramid((0, 0), width: 3, height: 2.8, depth: 2,
      depth-scale: 0.75, anchor: "south-face")
  }, length: 4.5mm),
  solid-example("prism: width: 3, height: 2.4, depth: 2", {
    solids.set-mode(mode: "color")
    solids.prism((0, 0), width: 3, height: 2.4, depth: 2,
      anchor: "south-face")
  }, length: 4.5mm),
  solid-example("prism: depth-scale: 0.25", {
    solids.set-mode(mode: "color")
    solids.prism((0, 0), width: 3, height: 2.4, depth: 2,
      depth-scale: 0.25, anchor: "south-face")
  }, length: 4.5mm),
  solid-example("prism: depth-scale: 0.75", {
    solids.set-mode(mode: "color")
    solids.prism((0, 0), width: 3, height: 2.4, depth: 2,
      depth-scale: 0.75, anchor: "south-face")
  }, length: 4.5mm),
)

=== Dimension parameters

#grid(
  columns: (1fr, 1fr),
  gutter: 8pt,
  solid-example("ticks: both, label-anchor: east", {
    solids.cube((0, 0), edge-length: 2.2, name: "dimension-a",
      anchor: "south-face")
    solids.dimension(start: "dimension-a.south-west-front-point",
      end: "dimension-a.north-west-front-point", offset: -0.35,
      label: $h$, label-anchor: "east")
  }),
  solid-example("ticks: end, extensions: true", {
    solids.cube((0, 0), edge-length: 2.2, name: "dimension-b",
      anchor: "south-face")
    solids.dimension(start: "dimension-b.south-front-edge",
      end: "dimension-b.south-east-front-point", offset: 0.45,
      ticks: "end", extensions: true, tick-size: 0.28,
      label: $r$, label-offset: 0.12, label-anchor: "north",
      label-fill: white, label-padding: 0.08)
  }),
)

The dimension line accepts arbitrary CeTZ coordinates. `offset` moves it away
from the measured anchors; `label-offset` then moves the label relative to the
dimension line. `ticks`, `tick-size`, and `extensions` control its construction,
while `stroke`, `label-fill`, `label-padding`, and `label-anchor` control its
appearance. `name` names the main dimension line for further CeTZ references.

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

= `equations` Module

The `equations` module collects the notation used in German maths lessons when
a calculation is developed step by step: a system of equations enclosed by two
vertical bars, the terms that are about to disappear picked out in colour, and
a note next to each equation saying what is done to it.

```typ
#import "@preview/mathora:0.1.0": lgs, mark, note, transform-arrow

#lgs(
  labels: true,
  ($mark(2x) + 2y + 3z$, $15$),
  ($mark(-x) + y + 2z$, $1$, note[$dot 2$, dann $+$ (I)]),
  ($mark(-x) - 3y - 3z$, $-10$, note[$dot 2$, dann $+$ (I)]),
)
```

Unlike `plot3d`, these functions are re-exported at the top level of the
package, so they can be imported by name or with `*`.

#let equations-docs = tidy.parse-module(
  read("equations.typ"),
  name: "equations",
  scope: (
    equations: equations,
    lgs: equations.lgs,
    mark: equations.mark,
    note: equations.note,
    badge: equations.badge,
    transform-arrow: equations.transform-arrow,
    accent: equations.accent,
    accent-light: equations.accent-light,
    accent-dark: equations.accent-dark,
  ),
)

#tidy.show-module(
  equations-docs,
  style: tidy.styles.default,
  omit-private-definitions: true,
  omit-empty-param-descriptions: false,
)
