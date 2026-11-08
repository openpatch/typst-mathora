#import "../analysis.typ" as a
#import "../bereiche.typ" as b
#let line = a.funktion($2x+1$)
#a.pruefe(a.maximum(line, intervall: (0, 3)).y, 7)
#assert.eq(
  a.maximum(a.funktion($-(x^2-1)^2$), intervall: (-2, 2)).punkte.len(),
  2,
)
#assert(a.minimum(a.funktion($7$), intervall: (-2, 2)).ueberall)
#assert.eq(a.nullstellendaten(a.funktion($(x-1)^2$)).first().vielfachheit, 2)
// dezimal: true zeigt abbrechende Koeffizienten als Dezimalzahl, auch in Ableitungen.
#let _dk = a.funktion($0.0012 x^3 - 0.232 x^2 + 44.173 x + 850$, dezimal: true)
#assert(repr(_dk.formel).contains("0,0012"))
#assert(repr(a.ableitung(_dk).formel).contains("0,0036"))
#assert(repr(a.ableitung(_dk, ordnung: 2).formel).contains("0,464"))
#assert(not repr(a.funktion($0.5 x$).formel).contains("0,5"))
#assert(not repr(a.funktion($x/3$, dezimal: true).formel).contains("0,3"))
// Three irrational real roots (implicit root(p, k)): numeric data must stay available.
#let _kubisch = a.nullstellendaten(a.funktion($-0.0012 x^3 + 0.232 x^2 + 2.827 x - 850$))
#assert.eq(_kubisch.len(), 3)
#assert(calc.abs(_kubisch.at(1).koordinaten.first() - 65.87738933) < 1e-6)
#assert(calc.abs(_kubisch.at(2).koordinaten.first() - 185.43891068) < 1e-6)
#assert.eq(
  a.nullstellendaten(a.funktion($0.000000000001 x$)).first().vielfachheit,
  1,
)
#assert(a.normale(a.funktion($x^2$), 0).vertikal)
#a.pruefe(a.normale(line, 0), $-x/2+1$)
#a.pruefe(a.sekante(a.funktion($x^2$), 1, 3), $4x-3$)
#assert.eq(a.schnittpunkte(line, line).status, "identisch")
#let B = a.bestandsfunktion(a.funktion($2x$), start: 3, bestand: 20)
#a.pruefe(B, $x^2+11$)
#a.pruefe(a.wert(B, 3), 20)
#a.pruefe(a.flaechendaten(a.funktion($x^2-1$)).exaktwert, $4/3$)
#a.pruefe(a.einsetzen(a.funktion($a x^2+b$), parameter: (a: 2, b: 3)), $2x^2+3$)
#a.pruefe(a.integral(a.funktion($e^x$), 0, 1), $e-1$)
#a.pruefe(a.wert(a.funktion($ln(x)$), 1), 0)
#a.pruefe(a.ableitung(a.funktion($ln(x)$)), $1/x$)
#assert.eq(
  a.nullstellen(a.funktion($sin(x)$), intervall: (0, 4 * calc.pi)).len(),
  5,
)
#assert.eq(a.extrempunkte(a.funktion($x^2 e^x$)).len(), 2)
#assert.eq(a.wendepunkte(a.funktion($x^2 e^x$)).len(), 2)
#a.pruefe(a.nullstellen(a.funktion($sqrt(x)-2$)).first(), 4)
#a.pruefe(a.integral(a.funktion($1/x$), 1, 2), $ln(2)$)
#a.pruefe(a.integral(a.funktion($1/x$), -2, -1), $-ln(2)$)
#assert.eq(a.nullstellen(a.funktion($sin(2x+1)$), intervall: (0, 4)).len(), 2)
#assert.eq(a._reell(a._ausdruck(a.wert(a.funktion($ln(2x+1)$), 0))), 0.0)
#let growth = a.exponentiell(anfang: 5, faktor: 2)
#a.pruefe(a.verdopplungszeit(growth), 1)
#assert(calc.abs(a._reell(a._ausdruck(a.zeitpunkt(growth, 20))) - 2) < 1e-12)
#a.pruefe(a.halbwertszeit(a.exponentiell(faktor: $1/2$)), 1)
#let limited = a.begrenztes-wachstum(grenze: 100, anfang: 20, rate: 0.5)
#a.pruefe(a.wert(limited, 0), 20)
#let pieces = a.stueckweise(((0, 2, a.funktion($3$)), (2, 4, a.funktion($-1$))))
#a.pruefe(a.wert(pieces, 2), -1)
#a.pruefe(a.integral(pieces, 0, 4), 4)
#assert(not pieces.grenzen.first().stetig)
#a.pruefe(
  a.integral(a.tabellenfunktion(stellen: (0, 1, 2), werte: (2, 2, 4)), 0, 2),
  5,
)
#a.pruefe(a.produktsumme(a.funktion($x$), 0, 1, anzahl: 2).exaktwert, $3/4$)
#let nr = a.numerische-nullstelle(a.funktion($x^2-2$), intervall: (1, 2))
#assert(calc.abs(nr.zahl - calc.sqrt(2)) <= nr.fehlergrenze + 1e-15)
#let ni = a.numerisches-integral(a.funktion($x^4$), 0, 1, anzahl: 10)
#assert(calc.abs(ni.zahl - 0.2) <= ni.fehlergrenze + 1e-14)
#a.wertetabelle(line, stellen: (0, 1, 2))
#a.rechenweg(B)
#a.rechenweg(a.flaechendaten(a.funktion($x^2-1$)))
