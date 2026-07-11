#import "@preview/cetz:0.5.2"
#import "@preview/cetz-plot:0.1.4": plot
#import "@preview/physica:0.9.8": *

#let preview-args = json(bytes(sys.inputs.at("x-preview", default: "{}")))
#let preview-theme = preview-args.at("theme", default: "light")

#let theme = (
  text: black,
  bg: white,
  stroke: black,
  stroke-muted: gray,
  plot-stroke: gray,
)
#if preview-theme == "dark" {
  theme.text = rgb("#ecd1d7")
  theme.bg = rgb("#18130b")
  theme.stroke = rgb("#abb2bf")
  theme.stroke-muted = rgb("#5c6370")
  theme.plot-stroke = rgb("#5c6370")
}

#let SURNAME_NAME = ""
#let STUDY_GROUP = ""

#set page(
  paper: "a4",
  fill: theme.bg,
  margin: (top: 2em, bottom: 2.5em, rest: 0.6cm),
  footer: context align(center)[
    #counter(page).display(
      "— 1 / 1 —",
      both: true,
    )
  ],
)
#set text(fill: theme.text)

#let double-line = block(width: 100%)[
  #block(spacing: 0pt, line(length: 100%, stroke: theme.stroke))
  #v(2.5pt)
  #block(spacing: 0pt, line(length: 100%, stroke: theme.stroke))
]
#let hl(eqtn) = rect(
  stroke: theme.stroke-muted,
  inset: (top: 10pt, bottom: 10pt),
  $display(eqtn.body)$,
)

#let TBL_THICK = 0.3pt

#show heading: it => grid(
  columns: (1fr, auto, auto, 1fr),
  align: horizon + center,
  column-gutter: 5pt,
  double-line, it.body, [\[Случайные процессы и сезонная декомпозиция\]], double-line,
)

#set heading(numbering: none)
#set table(stroke: (x, y) => (paint: theme.stroke-muted, thickness: TBL_THICK))

#let round(x) = if type(x) == float { calc.round(x, digits: 3) } else { x }

#let linear-regression(x-values, y-values, x-var: $t_i$, y-var: $X(t_i)$) = {
  assert(x-values.len() == y-values.len())
  let n = x-values.len()
  let sum-x = x-values.sum()
  let sum-y = y-values.sum()
  let sum-xy = x-values.zip(y-values).map(pair => pair.at(0) * pair.at(1)).sum()
  let sum-xx = x-values.map(x => x * x).sum()

  let slope = (n * sum-xy - sum-x * sum-y) / (n * sum-xx - sum-x * sum-x)
  let intercept = (sum-y - slope * sum-x) / n

  let r(x) = calc.round(x, digits: 2)

  return (
    slope: r(slope),
    slope-f: $(N sum #x-var #y-var - sum #x-var sum #y-var)
    / (N sum #x-var^2 - (sum #x-var)^2)$,
    slope-f-1: $#r(n * sum-xy - sum-x * sum-y)
    / #(n * sum-xx - sum-x * sum-x)$,

    intercept: r(intercept),
    intercept-f: $(sum #y-var - b sum #x-var) / N$,
    intercept-f-1: $#r(sum-y - slope * sum-x) / #n$,

    predict: t => intercept + slope * t,
  )
}

#let heat-color(norm) = {
  rgb(
    0,
    50% + norm * 100%,
    90% - norm * 150%,
    30%,
  )
}

=== Задание 1

#let YN = 4
#let QN = 4
#let years = range(YN).map(x => 2000 + x)
#let ts = range(YN * 4).map(x => x + 1)
#let Xs = (
  ..(232.7, 309.2, 310.7, 293.0),
  ..(205.1, 234.4, 285.4, 258.7),
  ..(193.2, 263.7, 292.5, 315.2),
  ..(178.3, 274.5, 295.4, 286.4),
)

#let (Xs-max, Xs-min) = (calc.max(..Xs), calc.min(..Xs))
#assert(Xs.len() == YN * 4)

#show table.cell.where(x: 0): strong
#show table.cell.where(y: 0): strong

#grid(
  columns: (1.2fr, 1fr),
  [ В таблице приведены данные объемов продаж компании X. \
    Провести сезонную декомпозицию. \
    Сделать прогноз на следующий год.
  ],
  align(center, table(
    columns: (auto,) * (YN + 1),
    align: center,
    ..([Квартал], ..years).map(x => [*#x*]),
    ..range(QN)
      .map(q => (
        q + 1,
        ..range(YN).map(y => Xs.at(y * YN + q)),
      ))
      .flatten()
      .map(x => if x <= QN {
        [#x]
      } else {
        table.cell(fill: heat-color((x - Xs-min) / Xs-max))[#round(x)]
      }),
  )),
)

*Решение*

#let moving-sum = Xs.windows(QN).map(w => w.sum())
#let centered-moving-avg = moving-sum.windows(2).map(w => w.sum() / (QN * 2))
#let deviations = centered-moving-avg.enumerate().map(e => Xs.at(e.at(0) + 2) / e.at(1))

#let columnar-data = (
  years.map(y => (y, none, none, none)).flatten(),
  range(1, QN + 1) * 4,
  range(1, Xs.len() + 1),
  Xs,
  (none, ..moving-sum, none, none).map(round),
  (none, none, ..centered-moving-avg, none, none).map(round),
  (none, none, ..deviations, none, none).map(round),
  (0,) * Xs.len(),
)

#let k-columnar-data = (
  (
    (none, none, none, none, $sum arrow.b$, $sum arrow.b slash #(QN - 1)$),
  )
    + range(QN)
      .map(q => (
        ..range(YN).map(y => columnar-data.at(-2).at(y * YN + q)),
      ))
      .map(a => (
        ..a,
        a.sum(),
        a.sum() / a.len(),
      ))
)

#let avg-sums = k-columnar-data.slice(1).map(col => col.at(-1))
#let sum-avg-sums = calc.round(avg-sums.sum(), digits: 6)
#let coef = 4 / sum-avg-sums
#let indices = avg-sums.map(s => s * coef)
#let Xs-div = Xs.enumerate().map(e => e.at(1) / indices.at(calc.rem(e.at(0), QN)))
#let regression = linear-regression(ts, Xs-div)
#let predict = regression.predict

#columns(2, gutter: 0%, {
  set table(stroke: (x, y) => if x == 0 and y < 5 {
    0pt
  } else if y == 5 {
    (top: (paint: theme.stroke-muted, thickness: 1pt), rest: (paint: theme.stroke-muted, thickness: TBL_THICK))
  } else {
    (paint: theme.stroke-muted, thickness: TBL_THICK)
  })
  align(center, table(
    columns: (auto,) * (1 + QN),
    align: center,
    none,
    ..range(4).map(x => $K_#(x + 1)$),
    ..range(YN + 2).map(row => k-columnar-data.map(c => c.at(row))).flatten().map(x => [#round(x)]),
    $sum (sum arrow.b slash 3)$,
    table.cell(colspan: 4)[#round(sum-avg-sums)]
  ))

  [Проверим: $4 slash #sum-avg-sums = #coef$ \ ]
  let check = calc.round(avg-sums.map(s => s * coef).sum(), digits: 14)
  assert(check == 4)

  align(center, {
    math.cases(
      reverse: true,
      gap: 1em,
      ..avg-sums
        .enumerate()
        .map(e => (
          "I_" + str(e.at(0) + 1),
          " &= ",
          calc.round(e.at(1), digits: 7),
          " &dot",
          coef,
          " &=",
          round(indices.at(e.at(0))),
        )
          .map(str)
          .join(" "))
        .map(it => math.display(eval(mode: "math", it))),
    )
    [$sum = #check$.]
  })

  [
    Занесём индексы сезонности $I_1,dots,I_4$ в
    последнюю колонку таблицы по кварталам. \
    Найдём коэффициенты линейной регрессии.
  ]

  let _ = columnar-data.pop()
  columnar-data.push(indices * YN)

  $
    b & = #regression.slope-f
        = #regression.slope-f-1
        = #regression.slope, \
    a & = #regression.intercept-f
        = #regression.intercept-f-1
        = #regression.intercept.
  $

  years.push(years.at(-1) + 1)
  for k in range(QN) {
    let t-next = Xs.len() + 1 + k
    let X-pred = predict(t-next)
    let X-next = X-pred * indices.at(k)

    columnar-data.at(0).push(if k == 0 { years.at(-1) } else { none })
    columnar-data.at(1).push(k + 1)
    columnar-data.at(2).push(t-next)
    columnar-data.at(3).push(X-next)
    columnar-data.at(4).push(none)
    columnar-data.at(5).push(none)
    columnar-data.at(6).push(none)
    columnar-data.at(7).push(indices.at(k))
  }

  colbreak()

  set table(stroke: (x, y) => (
    top: if x == 0 and 1 <= calc.rem(y - 1, 4) and calc.rem(y - 1, 4) <= 4 {
      0pt
    } else if y == 1 or y == Xs.len() + 1 {
      (paint: theme.stroke-muted, thickness: 1pt)
    } else {
      (paint: theme.stroke-muted, thickness: TBL_THICK)
    },
    rest: (paint: theme.stroke-muted, thickness: TBL_THICK),
  ))
  align(center, table(
    columns: (auto,) * 8,
    align: center,
    ..([Год], $K$, $t$, $X(t)$, $sum$, $"ЦСС"$, $X(t)/"ЦСС"$, $I_s$).map(x => [#x]),
    ..range(years.len() * QN)
      .map(row => columnar-data.map(c => c.at(row)))
      .flatten()
      .enumerate()
      .map(n-x => {
        let (n, x) = n-x
        if x == none { return none }
        if calc.rem(n, 8) == 3 {
          table.cell(fill: heat-color((x - Xs-min) / Xs-max))[#round(x)]
        } else {
          [#round(x)]
        }
      }),
  ))
})

Сделаем прогноз на #years.at(-1) год и занесём данные в таблицу.

#align(center, cetz.canvas({
  cetz.draw.set-style(
    axes: (
      stroke: (paint: theme.plot-stroke, dash: "solid", thickness: 0.1mm),
      tick: (stroke: theme.plot-stroke + .5pt),
    ),
    legend: (stroke: none, fill: theme.bg, orientation: ltr, item: (spacing: 1), scale: 80%),
  )
  plot.plot(
    name: "plt1",
    size: (17.5, 7),
    axis-style: "school-book",
    legend: "south",
    x-min: 0,
    x-label: $t$,
    x-tick-step: 1,
    x-format: v => {
      set text(size: 8pt)
      v
    },
    y-label: $X(t)$,
    y-format: v => {
      set text(size: 8pt)
      v
    },
    {
      plot.add(
        range(Xs.len()).map(k => (k + 1, columnar-data.at(3).at(k))),
        mark: "o",
        mark-size: 0.15,
        style: (
          stroke: (paint: theme.stroke, dash: "solid"),
        ),
        label: $X(t)$,
      )
      plot.add(
        range(QN + 1).map(k => (Xs.len() + k, columnar-data.at(3).at(Xs.len() + k - 1))),
        mark: "o",
        mark-size: 0.15,
        style: (
          stroke: (paint: theme.stroke, dash: "dash-dotted"),
        ),
        label: $hat(X)(t)$,
      )
      plot.add(
        range(Xs.len()).map(k => (k + 1, columnar-data.at(5).at(k))).filter(e => e.at(1) != none),
        mark: "o",
        mark-size: 0.15,
        style: (
          stroke: (paint: theme.stroke, dash: "dashed"),
        ),
        label: [ЦСС (центрированное скользящее среднее)],
      )
      plot.add(
        range(ts.len() + QN).map(k => (k + 1, predict(k + 1))),
        style: (
          stroke: (paint: theme.stroke, dash: "dotted"),
        ),
        label: [$R(t) =
        #round(regression.intercept) + (#round(regression.slope)) t$],
      )
    },
  )
}))
