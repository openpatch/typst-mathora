#import "../analysis.typ": *

// The user's four conditions, solved and checked exactly.
#let f = steckbrief(grad: 3,
  punkt(0, 10), steigung(0, 0), punkt(20, 5), kruemmung(20),
)
#pruefe(f, $x^3/3200 - 3x^2/160 + 10$)
#pruefe(wert(f, 0), 10)
#pruefe(wert(ableitung(f), 0), 0)
#pruefe(wert(f, 20), 5)
#pruefe(wert(ableitung(f, ordnung: 2), 20), 0)
#pruefe(f.koeffizienten.a, $1/3200$)
#pruefe(steckbrief(grad: 3, punkt(0, 10), steigung(0, 0), wendepunkt(20, 5)), f)
#let system = loese(($2x + y = 5$, $x - y = 1$), variablen: ($x$, $y$))
#pruefe(system.werte.x, 2)
#pruefe(system.werte.y, 1)
#pruefe(loese((($2x$, $4$),)).werte.x, 2)

// Decimals remain exact both in conditions and in math content, including
// nested fractions, powers and roots. A different variable works too.
#let d = steckbrief(grad: 3, hochpunkt(0, 2.5), tiefpunkt(5, 0))
#pruefe(d, $x^3/25 - 3x^2/10 + 5/2$)
#pruefe(funktion($0.04 x^3 - 0.3 x^2 + 2.5$), d)
#pruefe(wert(funktion($0.6/(x + 1)$), 2), $1/5$)
#pruefe(wert(funktion($sqrt(0.25) x^2$), 2), 2)
#let h = funktion($t^3 - 3t + 2$, variable: $t$, name: $h$)
#pruefe(wert(ableitung(h), 2), 9)

// Repeated roots appear once. Higher order extrema and inflection points
// are classified instead of assuming f'' != 0 or f''' != 0.
#assert.eq(nullstellen(h).len(), 2)
#pruefe(nullstellen(h).first(), -2)
#pruefe(nullstellen(h).last(), 1)
#assert.eq(nullstellen(h, intervall: (0, 2)).len(), 1)
#assert.eq(extrempunkte(h).map(p => p.art), ("Hochpunkt", "Tiefpunkt"))
#assert.eq(extrempunkte(h).map(p => p.koordinaten), ((-1.0, 4.0), (1.0, 0.0)))
#assert.eq(extrempunkte(funktion($x^4$)).first().art, "Tiefpunkt")
#assert.eq(extrempunkte(funktion($-x^6$)).first().art, "Hochpunkt")
#assert.eq(extrempunkte(funktion($x^3$)).len(), 0)
#assert.eq(wendepunkte(funktion($x^3$)).first().art, "Sattelpunkt")
#assert.eq(wendepunkte(funktion($x^5$)).first().art, "Sattelpunkt")
#assert.eq(wendepunkte(funktion($x^4$)).len(), 0)
#assert.eq(extrempunkte(funktion($7$)).len(), 0)
#assert.eq(wendepunkte(funktion($0$)).len(), 0)
#assert.eq(nullstellen(funktion($x^2 + 1$)).len(), 0)

// Irrational roots and stationary points retain the solver's exact values.
#assert.eq(extrempunkte(funktion($x^3 - 2x$)).len(), 2)
#assert.eq(nullstellen(funktion($x^3 - 2$)).len(), 1)
#assert.eq(extrempunkte(funktion($x^4 - 8x$)).first().art, "Tiefpunkt")

// Necessary conditions are checked against the requested geometric property.
#let s = steckbrief(grad: 3, sattelpunkt(1, 2), punkt(0, 1))
#pruefe(s, $(x - 1)^3 + 2$)
#let even = steckbrief(grad: 4, symmetrie: "y-achse",
  punkt(0, 1), punkt(1, 3), steigung(1, 6),
)
#pruefe(even, $x^4 + x^2 + 1$)

// Oriented integral versus geometric area, including crossings and reversed
// bounds. Exact rational values are checked, not rounded floats.
#let p = funktion($x^3 - 3x + 2$)
#pruefe(ableitung(stammfunktion(p)), p)
#pruefe(integral(p, 0, 2), 2)
#pruefe(integral(p, 2, 0), -2)
#pruefe(integral(p, 1, 1), 0)
#pruefe(flaeche(funktion($x$), -1, 1), 1)
#pruefe(flaeche(funktion($x$), -1, 1, zwischen: funktion($-x$)), 2)
#pruefe(flaeche(p, 0, 2, zwischen: p), 0)
#pruefe(flaeche(funktion($0$), -1, 1), 0)
#pruefe(mittelwert(funktion($x^2$), 0, 3), 3)
#pruefe(tangente(p, 0), $-3x + 2$)

// The symbolic derivative and primitive also support common non-polynomial
// school functions, while exact root/area helpers deliberately require polynomials.
#pruefe(ableitung(funktion($e^x$)), $e^x$)
#pruefe(ableitung(stammfunktion(funktion($e^x$))), $e^x$)
#assert.eq(zahl(funktion($e^x$), 0), 1.0)
#pruefe(ableitung(stammfunktion(funktion($sin(x)$))), $sin(x)$)

// Lösungsverben: Punkte als Paar, Dezimalanzeige, Filter, Art eines Punktes.
#pruefe(
  steckbrief(grad: 4, symmetrie: "y-achse", punkt((0, 0)), hochpunkt((1, 1))),
  steckbrief(grad: 4, symmetrie: "y-achse", punkt(0, 0), hochpunkt(1, 1)),
)
#let rampe = steckbrief(grad: 3, punkt(0, 0), steigung(0, 0), punkt(2, 0.8),
  steigung(2, 0.6), dezimal: true)
#pruefe(rampe, $-0.05 x^3 + 0.3 x^2$)
#assert.eq(rampe.koeffizienten.a, text("−0,05"))
#assert.eq(rampe.bedingungen.at(2).last(), text("0,8"))
#assert.eq(ableitung(rampe).at("_dezimal"), true)
#let steil = extrempunkte(ableitung(rampe), art: "Hochpunkt").first()
#assert.eq(steil.koordinaten, (2.0, 0.6))
#assert.eq(steil.y, text("0,6"))
#assert.eq(extrempunkte(funktion($x^3 - 3x$), art: "tiefpunkt").len(), 1)
#assert.eq(extrempunkte(funktion($x^3 - 3x$), bei: -1).art, "Hochpunkt")
#assert.eq(wendepunkte(funktion($x^3 - 3x$), bei: 0).art, "Wendepunkt")
#let lena = steckbrief(grad: 3, punkt(0, -4), punkt(2, 0), steigung(2, 0), kruemmung(3),
  name: $g$, dezimal: true)
#assert.eq(art(lena, 2), "Hochpunkt")
#assert.eq(art(funktion($x^3$), 0), "Sattelpunkt")
#assert.eq(art(funktion($x^3 - 3x$), 0), "Wendepunkt")
#assert.eq(art(funktion($x^2$), 1), none)
// Die Verben liefern setzbaren Inhalt (kein Array, kein Dictionary).
#for v in (
  zeige(lena), zeige(lena, ableitung: 2), zeige(lena, ableitung: 2, an: 2, vorzeichen: true),
  zeige(lena, an: 1, stellen: 2), zeige(steil, name: $S$), zeige((1, 0.5), name: $P$),
  zeige(steil, stellen: 1), bedingungen(lena), bedingungen(lena, block: true),
  gleichungen(lena), gleichungen(lena, nummern: true), koeffizienten(lena), probe(lena),
  zeige(schar($x^3 - k x$, parameter: ($k$,)), ableitung: 1, an: 2), runde(3.14159, stellen: 2),
) { assert.eq(type(v), content) }

// Produkt aus Polynom und e-Funktion: Nullstellen über den Polynomfaktor.
#let pe = funktion($(x - 1) e^(1 - x)$)
#assert.eq(nullstellen(pe).len(), 1)
#pruefe(nullstellen(pe).first(), 1)
#assert.eq(type(ableitung(pe).formel), content)

Alle mathematischen Prüfungen bestanden.
