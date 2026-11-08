#import "../stochastik.typ" as s
#import "../analysis.typ" as a
#let D = s.daten((1, 2, 3, 4, 5))
#a.pruefe(D.mittelwert, 3)
#a.pruefe(D.varianz, 2)
#a.pruefe(s.daten((1, 2, 3, 4, 5), korrigiert: true).varianz, $5/2$)
#a.pruefe(D.quartile.first(), $3/2$)
#a.pruefe(D.quartile.last(), $9/2$)
#assert.eq(s.haeufigkeiten(werte: (1, 2), anzahl: (2, 2)).modalwerte.len(), 2)
#let X = s.verteilung(werte: (0, 10), wahrscheinlichkeiten: ($3/4$, $1/4$))
#a.pruefe(X.erwartungswert, $5/2$)
#a.pruefe(s.gewinn(X, einsatz: $5/2$).erwartungswert, 0)
#let T = s.vierfelder(ab: 10, a-nicht-b: 20, nicht-a-b: 20, nicht-a-nicht-b: 40)
#assert(s.unabhaengig(T))
#a.pruefe(s.wahrscheinlichkeit(T, ereignis: "A", gegeben: "B").exaktwert, $1/3$)
#let reversed = s.ereignisbaum(s.umgekehrter-baum(T))
#assert.eq(reversed.pfade.first().folge, ("B", "A"))
#a.pruefe(reversed.pfade.first().wahrscheinlichkeit, $1/9$)
#assert.eq(reversed.pfade.len(), 4)
#let zero-branch = s.ereignisbaum(s.umgekehrter-baum(s.vierfelder(
  ab: 0,
  a-nicht-b: 1,
  nicht-a-b: 0,
  nicht-a-nicht-b: 1,
)))
#assert.eq(zero-branch.pfade.len(), 3)
#let U = s.urne(anzahl: (rot: 2, blau: 1), ziehen: 2, zuruecklegen: false)
#a.pruefe(
  s.wahrscheinlichkeit(U, ereignis: path => path == ("rot", "rot")).exaktwert,
  $1/3$,
)
#a.pruefe(U.pfade.first().zweige.last(), $1/2$)
#let B = s.binomial(n: 4, p: 0.5)
#a.pruefe(s.wahrscheinlichkeit(B, genau: 2).exaktwert, $3/8$)
#a.pruefe(s.wahrscheinlichkeit(B, mehr-als: 2).exaktwert, $5/16$)
#a.pruefe(s.wahrscheinlichkeit(B, weniger-als: 2.5).exaktwert, $11/16$)
#a.pruefe(s.wahrscheinlichkeit(B, zwischen: (4, 2)).exaktwert, 0)
#a.pruefe(s.wahrscheinlichkeit(s.binomial(n: 0, p: 0), genau: 0).exaktwert, 1)
#a.pruefe(s.wahrscheinlichkeit(s.binomial(n: 5, p: 1), genau: 5).exaktwert, 1)
#assert.eq(s.binomial(n: 5, p: 0.5).modalwerte, (2, 3))
#assert.eq(s.mindestversuche(p: 0.5, sicherheit: 0.99).n, 7)
#assert.eq(s.mindestversuche(p: 0.5, erfolge: 3, sicherheit: 0.95).n, 11)
#assert.eq(s.mindestversuche(p: 0.01, sicherheit: 0.5).n, 69)
#assert.eq(s.mindestversuche(p: 0.0001, sicherheit: 0.6).n, 9163)
#a.pruefe(
  s.wahrscheinlichkeit(s.binomial(n: 100, p: 0.5, exakt: true), genau: 0),
  $2^(-100)$,
)
#assert.eq(
  s.prognoseintervall(s.binomial(n: 100, p: 0.5), sicherheit: 1).intervall,
  (0, 100),
)
#assert.eq(s.mindestversuche(p: 1, erfolge: 3, sicherheit: 1).n, 3)
#let forecast = s.prognoseintervall(s.binomial(n: 10, p: 0.3), sicherheit: 0.95)
#assert(forecast.deckung >= 0.95 and forecast.vorher < 0.95)
#assert.eq(
  s.simuliere(B, anzahl: 20, seed: 42).daten,
  s.simuliere(B, anzahl: 20, seed: 42).daten,
)
#assert.eq(
  s
    .stichprobe((1, 2, 3, 4), anzahl: 4, seed: 3, zuruecklegen: false)
    .dedup()
    .len(),
  4,
)
#let rare = s.wahrscheinlichkeit(s.binomial(n: 1000, p: 0.999), hoechstens: 990)
#assert(rare.zahl > 1e-9 and rare.zahl < 1e-6)
#s.rechenweg(T)
#s.verteilungstabelle(B, kumuliert: true)
#s.diagramm(D, art: "kreis")
