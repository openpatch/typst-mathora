// Independent original exercises mapped to printed book pages; no copied tasks.
#import "../lib.typ": (
  algebra, analysis as a, ergebnisse as e, geometrie as g, plot2d,
  stochastik as s, unterricht as u,
)
#let ausgabe = u.variante()
#let kapitel = sys.inputs.at("kapitel", default: "alle")
#assert(kapitel in ("alle", "1", "2", "3", "4", "5", "6"))
#set page(paper: "a4", margin: 2cm)
#set text(lang: "de", size: 10pt)
#set heading(numbering: "1.")

#let aktiv(n) = kapitel == "alle" or kapitel == str(n)
#let fenster(f, von, bis) = (
  x-bereich: (von, bis),
  y-bereich: (
    calc.min(0, a.minimum(f, intervall: (von, bis)).zahl) - 1,
    calc.max(0, a.maximum(f, intervall: (von, bis)).zahl) + 1,
  ),
)

#if aktiv(1) [
  = Modellieren und Algebra
  #let f = a.steckbrief(
    grad: 3,
    a.punkt(0, 10),
    a.steigung(0, 0),
    a.punkt(20, 5),
    a.kruemmung(20),
  )
  #u.aufgabe(
    [Bestimmen Sie einen kubischen Funktionsterm mit den folgenden Bedingungen: #a.schritt(f, "bedingungen")],
    f,
    ausgabe: ausgabe,
    kriterien: (
      u.kriterium("system", "gleichungssystem", punkte: 3, afb: "II"),
      u.kriterium("probe", "probe", punkte: 2, afb: "II"),
    ),
  )
  #let system = algebra.gauss(($2x+y=5$, $x-y=1$))
  #u.aufgabe(
    [Lösen Sie das folgende System mit dem Gauß-Verfahren: #algebra.schritt(system, "gleichungssystem")],
    system,
    ausgabe: ausgabe,
    kriterien: (
      u.kriterium("matrix", "matrix", punkte: 1, afb: "I"),
      u.kriterium("loesung", "rueckwaertseinsetzen", punkte: 2, afb: "II"),
    ),
  )
]
#if aktiv(2) [
  = Integralrechnung
  #let f = a.funktion($x^2-1$)
  #let area = a.flaechendaten(f)
  #assert(
    area.teile.len() > 0,
    message: "Diese Vorlage benötigt eine endlich eingeschlossene Fläche.",
  )
  #let grenzen = (
    area.teile.first().koordinaten.first(),
    area.teile.last().koordinaten.last(),
  )
  #u.aufgabe(
    [Berechnen Sie die Fläche, die #a.loesung(f, block: false) mit der x-Achse einschließt.],
    area,
    ausgabe: ausgabe,
    kriterien: (
      u.kriterium("grenzen", "schnittstellen", punkte: 2, afb: "I"),
      u.kriterium("integral", "teilintegrale", punkte: 3, afb: "II"),
    ),
    skizze: () => plot2d.diagramm(
      ..fenster(f, grenzen.first() - 0.5, grenzen.last() + 0.5),
      {
        plot2d.graph(f)
        plot2d.flaeche(f, ..grenzen)
        plot2d.punkte(..a.nullstellendaten(f), funktion: f)
      },
    ),
  )
  #let sum-f = a.funktion($x^2$)
  #let sum-eingaben = (von: 0, bis: 2, anzahl: 4)
  #let sum = a.produktsumme(
    sum-f,
    sum-eingaben.von,
    sum-eingaben.bis,
    anzahl: sum-eingaben.anzahl,
    stuetzstelle: "rechts",
  )
  #u.aufgabe(
    [Bestimmen Sie die rechte Produktsumme für #a.loesung(sum-f, block: false) auf $[#sum-eingaben.von #text(";") #sum-eingaben.bis]$ mit #sum-eingaben.anzahl Rechtecken.],
    sum,
    ausgabe: ausgabe,
    kriterien: (u.kriterium("summe", "summe", punkte: 2, afb: "II"),),
    skizze: () => plot2d.diagramm(
      ..fenster(sum-f, sum-eingaben.von, sum-eingaben.bis),
      {
        plot2d.produktsumme(sum)
        plot2d.graph(sum-f)
      },
    ),
  )
]
#if aktiv(3) [
  = Wachstum
  #let wachstum = (anfang: 50, verdopplungszeit: 3)
  #let model = a.exponentiell(..wachstum)
  #u.aufgabe(
    [Ein Bestand beginnt mit #wachstum.anfang und verdoppelt sich alle #wachstum.verdopplungszeit Tage. Bestimmen Sie sein kontinuierliches Wachstumsmodell.],
    model,
    ausgabe: ausgabe,
    kriterien: (
      u.kriterium("rate", "rate", punkte: 2, afb: "II"),
      u.kriterium("modell", "loesung", punkte: 1, afb: "I"),
    ),
  )
  #let f = a.funktion($x^2 e^x$)
  #let df = a.ableitung(f)
  #u.aufgabe(
    [Leiten Sie #a.loesung(f, block: false) mithilfe der Produktregel ab.],
    df,
    ausgabe: ausgabe,
    kriterien: (
      u.kriterium("produkt", "produktregel-1", punkte: 2, afb: "II"),
      u.kriterium("resultat", "loesung", punkte: 1, afb: "I"),
    ),
  )
]
#if aktiv(4) [
  = Analytische Geometrie
  #let line = g.gerade(stuetzpunkt: (1, 2, 3), richtung: (1, 0, -1))
  #let plane = g.koordinatenebene(normal: (0, 0, 1), wert: 0)
  #let result = g.lage(line, plane)
  #u.aufgabe(
    [Bestimmen Sie die Lage und den Schnitt von #g.loesung(line) und #g.loesung(plane).],
    result,
    ausgabe: ausgabe,
    kriterien: (u.kriterium("schnitt", "loesung", punkte: 3, afb: "II"),),
  )
]
#if aktiv(5) [
  = Daten und Zufall
  #let values = (2, 3, 3, 5, 7)
  #let data = s.daten(values)
  #u.aufgabe(
    [Bestimmen Sie Mittelwert, empirische Varianz und Quartile von #values.map(str).join([; ]).],
    data,
    ausgabe: ausgabe,
    kriterien: (
      u.kriterium("mittel", "mittelwert", punkte: 1, afb: "I"),
      u.kriterium("varianz", "varianz", punkte: 2, afb: "II"),
      u.kriterium("quartile", "quartile", punkte: 2, afb: "II"),
    ),
    skizze: () => s.boxplot(data),
  )
  #let T = s.vierfelder(
    ab: 12,
    a-nicht-b: 8,
    nicht-a-b: 18,
    nicht-a-nicht-b: 12,
  )
  #let conditional = s.wahrscheinlichkeit(T, ereignis: "A", gegeben: "B")
  #u.aufgabe(
    [Die gemeinsame Häufigkeitstabelle lautet: #T.wert #parbreak() Bestimmen Sie $P(A|B)$.],
    conditional,
    ausgabe: ausgabe,
    kriterien: (
      u.kriterium("wahrscheinlichkeit", "loesung", punkte: 2, afb: "II"),
    ),
  )
]
#if aktiv(6) [
  = Binomialverteilung
  #let X = s.binomial(n: 20, p: 0.3)
  #let schwelle = 5
  #let result = s.wahrscheinlichkeit(X, mindestens: schwelle)
  #u.aufgabe(
    [Für $X tilde B(#X.n #text(";") #e.runde(X.p, naeherung: false))$ bestimmen Sie $P(X>=#schwelle)$.],
    result,
    ausgabe: ausgabe,
    kriterien: (
      u.kriterium("ereignis", "ereignis", punkte: 1, afb: "I"),
      u.kriterium("wahrscheinlichkeit", "loesung", punkte: 2, afb: "II"),
    ),
    skizze: () => s.histogramm(X, auswahl: (mindestens: schwelle)),
  )
  #let sicherheit = 0.95
  #let forecast = s.prognoseintervall(X, sicherheit: sicherheit)
  #u.aufgabe(
    [Bestimmen Sie das kleinste symmetrische Prognoseintervall um den Erwartungswert mit mindestens #e.runde(sicherheit, prozent: true, naeherung: false) Deckung.],
    forecast,
    ausgabe: ausgabe,
    kriterien: (
      u.kriterium("deckung", "deckung", punkte: 2, afb: "II"),
      u.kriterium("minimal", "minimalitaet", punkte: 2, afb: "III"),
    ),
  )
]
