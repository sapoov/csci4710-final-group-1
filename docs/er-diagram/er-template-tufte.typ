// er-template-tufte.typ — er-template.typ, restyled after Edward Tufte.
//
// Drop-in replacement: same exports, same arguments, same geometry.
//
//   #import "er-template-tufte.typ": er-diagram, er-table, er-rel
//
// What changes, and why (VDQI: "erase non-data-ink"):
//   - no filled header bars, no card fill, no rounded boxes. A table is set like
//     a book table: a heavy rule on top, a hairline under the name, a rule below.
//   - kind (e.g. "added by us") is carried by one thing, the colour of the top
//     rule and the table name. Legend swatches are the same short rule.
//   - serif text on a warm paper ground, thin connectors, one accent colour
//     (what we added). Everything else is ink and grey.
//   - headings in sentence case / small caps instead of all caps.
//
// Theme keys are the same as er-template.typ. Differences in how they are read:
//   kinds.<k>.fill  colour of the top rule and table name (was: header fill)
//   kinds.<k>.text  ignored (there is no filled header to put text on)
//   card            fill behind a table body; none by default (transparent)
//   bg              paper colour; also fills the "zero" circles on connectors
//
// Units: all positions and sizes are in cm. Tables are 4.4 wide by default,
// so a column pitch of ~5.2 leaves room for connectors.

// ---------------------------------------------------------------- theme
#let default-theme = (
  bg: rgb("#fffff8"),      // paper
  card: none,              // table body fill (none = paper shows through)
  ink: rgb("#111111"),     // text
  line: rgb("#3b3b3b"),    // rules and connectors
  muted: rgb("#777777"),
  accent: rgb("#a00000"),  // the one colour: marks what is ours
  // Rule styles. Any table can use any kind by name; entries with a `label`
  // appear in the legend.
  kinds: (
    default: (fill: rgb("#111111"), text: white, label: "from the export"),
    added: (fill: rgb("#a00000"), text: white, label: "added by us"),
  ),
  // Column markers. Used in column specs, e.g. "case_number pk fk".
  keymap: (
    pk: (label: "PK", color: rgb("#111111"), desc: "primary key"),
    fk: (label: "FK", color: rgb("#111111"), desc: "foreign key"),
    uq: (label: "UQ", color: rgb("#777777"), desc: "unique"),
    drv: (label: "*", color: rgb("#777777"), desc: "derived column"),
  ),
)

// ---------------------------------------------------------------- constructors

/// A table.
/// - name: table name (also the id used in relations)
/// - at: (x, y) in cm, or (col: n) to place it in column n. Tables in the same
///   column stack top to bottom in declaration order, `row-gap` apart. Optional
///   extras: `(col: n, dy: cm)` nudges the table down from its stacked position,
///   `(col: n, y: cm)` pins the y position exactly.
/// - kind: rule style, a key of `theme.kinds` ("default", "added", ...)
/// - cols: column specs, either "name key key" strings or ("name", "key key") pairs
/// - num: optional reference number, set small and muted before the name
#let er-table(name, at: (0, 0), kind: "default", cols: (), num: none) = (
  name: name, pos: at, kind: kind, cols: cols, num: num,
)

/// A relationship between two endpoints.
/// Endpoints are "table.column" (attaches to that row's edge, side chosen
/// automatically) or "table@side" / "table@side:0.4" with side one of
/// left, right, top, bottom and an optional position along the edge (0 to 1).
/// - kinds: end symbols for (a, b): "one", "one-many" (one or more), "many",
///   "zero-one" (optional), "zero-many" (zero or more)
/// - label: optional text (used for self-references)
/// - bend: where the elbow's middle segment sits, as a fraction of the distance
///   from a to b (default 0.5). Give parallel connectors different values so
///   their vertical runs don't overlap.
/// For left/right edges the fraction after `:` is the height along the edge.
/// For a self-reference (same table on both ends) a is the referenced column
/// (drawn left), b the referencing column (drawn right), above the table.
#let er-rel(a, b, kinds: ("one", "many"), label: none, bend: 0.5) = (
  a: a, b: b, kinds: kinds, label: label, bend: bend,
)

// ---------------------------------------------------------------- internals
#let _parse-col(c) = {
  if type(c) == str {
    let p = c.split(" ").filter(s => s != "")
    (name: p.first(), keys: p.slice(1))
  } else {
    (name: c.at(0), keys: c.at(1, default: "").split(" ").filter(s => s != ""))
  }
}

#let _tname(s) = s.split(regex("[.@]")).first()

#let _kinds-ok = ("one", "1", "many", "n", "*", "one-many", "zero-one", "zero-many")

// End symbols the legend can explain, in display order: (kind, label).
#let _end-labels = (
  ("one", "one"),
  ("one-many", "one or many"),
  ("zero-one", "zero or one"),
  ("zero-many", "zero or many"),
  ("many", "many"),
)
#let _norm-kind(k) = if k == "1" { "one" } else if k in ("n", "*") { "many" } else { k }

// ---------------------------------------------------------------- main
#let er-diagram(
  tables,
  relations: (),
  title: none,
  eyebrow: none,
  legend: none,        // (x, y) in cm to show a legend there, or none
  theme: (:),          // override any key of `default-theme`
  font: "ETBookOT",    // Tufte used ET Book; pass font: "ET Book" if installed
  size: 10pt,
  table-width: 4.4,
  header-height: 0.75,
  row-height: 0.5,
  gap: 0.8,            // horizontal gap between columns
  row-gap: 1.0,        // vertical gap between tables stacked in a column
  width: auto,         // a length scales the whole diagram to that width
  standalone: false,   // true: emit a page sized to the diagram (for `typst compile`)
  margin: 1.4cm,
) = {
  let th = default-theme + theme
  let tw = table-width
  let hh = header-height
  let rh = row-height
  // connectors: thin, same weight as the hairlines inside tables
  let st = (paint: th.line, thickness: 0.6pt, cap: "round")

  // --- normalise tables
  let tbls = ()
  let col-bottom = (:)   // column number -> y where its last table ends
  for t in tables {
    let p = t.pos
    let cols = t.cols.map(_parse-col)
    let h = hh + rh * cols.len() + 0.2
    let x = 0
    let y = 0
    if type(p) == dictionary {
      let key = str(p.col)
      x = p.col * (tw + gap)
      let below = col-bottom.at(key, default: none)
      let base = if "y" in p { p.y } else if below == none { 0 } else { below + row-gap }
      y = base + p.at("dy", default: 0)
      col-bottom.insert(key, y + h)
    } else {
      x = p.at(0)
      y = p.at(1)
    }
    tbls.push((name: t.name, num: t.at("num", default: none), kind: t.kind, x: x, y: y, cols: cols))
  }
  let T = (:)
  for t in tbls { T.insert(t.name, t) }
  let get(name) = {
    let t = T.at(name, default: none)
    if t == none { panic("er-diagram: unknown table `" + name + "`") }
    t
  }
  let tbl-h(t) = hh + rh * t.cols.len() + 0.2

  // --- vertical room for title and self-reference loops
  let has-self = relations.any(r => _tname(r.a) == _tname(r.b))
  let head = (if title != none or eyebrow != none { 2.6 } else { 0.0 }) + (if has-self { 0.9 } else { 0.0 })

  // --- legend size
  let kind-labels = th.kinds.pairs().filter(p => p.at(1).at("label", default: none) != none)
  let used-ends = relations.map(r => r.kinds.map(_norm-kind)).flatten()
  let ends = _end-labels.filter(e => e.at(0) in used-ends)
  if ends.len() == 0 { ends = (_end-labels.at(0), _end-labels.last()) }
  let keys-y = 0.6 * ends.len() + 0.7
  let leg-h = keys-y + 0.5 * (th.keymap.len() - 1) + 0.92 + 0.7 * calc.max(kind-labels.len() - 1, 0) + 0.3

  // --- overall extent
  let W = calc.max(..tbls.map(t => t.x + tw))
  let H = calc.max(..tbls.map(t => head + t.y + tbl-h(t)))
  if legend != none {
    W = calc.max(W, legend.at(0) + 4)
    H = calc.max(H, head + legend.at(1) + leg-h)
  }

  // --- drawing primitives (coordinates in cm, origin top-left)
  let ln(a, b) = place(top + left, line(
    start: (a.at(0) * 1cm, a.at(1) * 1cm),
    end: (b.at(0) * 1cm, b.at(1) * 1cm),
    stroke: st))

  let txt(x, y, body) = place(top + left, dx: x * 1cm, dy: (y - 0.2) * 1cm,
    block(height: 0.4cm, align(horizon + left, body)))

  // deg: direction the line runs away from the table (0 right, 180 left, 90 down, -90 up)
  let sym(kind, p, deg) = {
    assert(kind in _kinds-ok, message: "er-rel: unknown end kind `" + repr(kind) + "`")
    let d = (calc.cos(deg * 1deg), calc.sin(deg * 1deg))
    let n = (-d.at(1), d.at(0))
    let pt(k, s) = (p.at(0) + d.at(0) * k + n.at(0) * s, p.at(1) + d.at(1) * k + n.at(1) * s)
    if kind in ("one", "1", "zero-one") {
      ln(pt(0.3, -0.14), pt(0.3, 0.14))
    }
    if kind in ("many", "n", "*", "zero-many", "one-many") {
      ln(pt(0.32, 0), pt(0, 0.16))
      ln(pt(0.32, 0), pt(0, -0.16))
      ln(pt(0.32, 0), pt(0, 0))
    }
    if kind == "one-many" {
      ln(pt(0.5, -0.14), pt(0.5, 0.14))
    }
    if kind in ("zero-one", "zero-many") {
      let c = pt(0.55, 0)
      place(top + left, dx: (c.at(0) - 0.09) * 1cm, dy: (c.at(1) - 0.09) * 1cm,
        circle(radius: 0.09cm, fill: th.bg, stroke: st))
    }
  }

  // --- tables
  let key-cell(keys) = {
    let items = keys.map(k => {
      let d = th.keymap.at(k, default: (label: upper(k), color: th.muted))
      text(size: 0.85em, fill: d.color, d.label)
    })
    box(items.join(h(0.3em)))
  }

  // Set like a book table: heavy rule on top (in the kind colour), the name,
  // a hairline, the columns, a light closing rule. No sides, no fill.
  let draw-table(t) = {
    let k = th.kinds.at(t.kind)
    place(top + left, dx: t.x * 1cm, dy: (head + t.y) * 1cm,
      block(
        width: tw * 1cm, height: tbl-h(t) * 1cm,
        fill: th.card,
        stroke: (top: 1.4pt + k.fill, bottom: 0.6pt + th.line), {
          block(width: 100%, height: hh * 1cm,
            stroke: (bottom: 0.4pt + th.line), inset: (x: 0.2cm),
            align(horizon + left, {
              if t.num != none { text(size: 0.85em, fill: th.muted, str(t.num)); h(0.35em) }
              text(size: 1.1em, fill: k.fill, t.name)
            }))
          pad(top: 0.05cm, grid(
            columns: (1fr, auto),
            rows: (rh * 1cm,) * t.cols.len(),
            align: (x, y) => if x == 0 { horizon + left } else { horizon + right },
            inset: (x: 0.2cm),
            ..t.cols.map(c => (c.name, key-cell(c.keys))).flatten()))
        }))
  }

  // --- anchors
  let row-y(t, col) = {
    let i = t.cols.position(c => c.name == col)
    if i == none { panic("er-diagram: no column `" + col + "` in table `" + t.name + "`") }
    head + t.y + hh + 0.05 + rh * (i + 0.5)
  }

  let parse-ep(s) = {
    if "@" in s {
      let parts = s.split("@")
      let rest = parts.at(1).split(":")
      (t: get(parts.at(0)), col: none, side: rest.at(0),
       frac: if rest.len() > 1 { float(rest.at(1)) } else { 0.5 })
    } else {
      let parts = s.split(".")
      (t: get(parts.at(0)), col: parts.at(1), side: auto, frac: 0.5)
    }
  }

  let edge-pt(ep, side) = {
    let t = ep.t
    let mid-y = if ep.col != none { row-y(t, ep.col) } else { head + t.y + ep.frac * tbl-h(t) }
    if side == "right" { (t.x + tw, mid-y) }
    else if side == "left" { (t.x, mid-y) }
    else if side == "top" { (t.x + ep.frac * tw, head + t.y) }
    else { (t.x + ep.frac * tw, head + t.y + tbl-h(t)) }
  }

  let auto-sides(ta, tb) = {
    if ta.x + tw <= tb.x + 0.001 { ("right", "left") }
    else if tb.x + tw <= ta.x + 0.001 { ("left", "right") }
    else if ta.y <= tb.y { ("bottom", "top") }
    else { ("top", "bottom") }
  }

  let ang(side) = (right: 0, left: 180, bottom: 90, top: -90).at(side)
  let horiz(s) = s in ("left", "right")

  // --- relationships
  let draw-rel(r) = {
    let ea = parse-ep(r.a)
    let eb = parse-ep(r.b)
    if ea.t.name == eb.t.name {
      // self-reference loop above the table
      let ty = head + ea.t.y
      let x1 = ea.t.x + 0.27 * tw
      let x2 = ea.t.x + 0.73 * tw
      ln((x1, ty), (x1, ty - 0.5))
      ln((x1, ty - 0.5), (x2, ty - 0.5))
      ln((x2, ty - 0.5), (x2, ty))
      sym(r.kinds.at(0), (x1, ty), -90)
      sym(r.kinds.at(1), (x2, ty), -90)
      if r.label != none { txt(x2 + 0.2, ty - 0.5, text(style: "italic", r.label)) }
    } else {
      let auto-s = auto-sides(ea.t, eb.t)
      let sa = if ea.side == auto { auto-s.at(0) } else { ea.side }
      let sb = if eb.side == auto { auto-s.at(1) } else { eb.side }
      let pa = edge-pt(ea, sa)
      let pb = edge-pt(eb, sb)
      if horiz(sa) and horiz(sb) {
        let facing-r = sa == "right" and sb == "left" and pa.at(0) <= pb.at(0)
        let facing-l = sa == "left" and sb == "right" and pa.at(0) >= pb.at(0)
        let facing = facing-r or facing-l
        let xm = if facing { pa.at(0) + (pb.at(0) - pa.at(0)) * r.bend }
          else if sa == "right" { calc.max(pa.at(0), pb.at(0)) + 0.6 }
          else { calc.min(pa.at(0), pb.at(0)) - 0.6 }
        ln(pa, (xm, pa.at(1)))
        ln((xm, pa.at(1)), (xm, pb.at(1)))
        ln((xm, pb.at(1)), pb)
      } else if horiz(sa) {
        ln(pa, (pb.at(0), pa.at(1)))
        ln((pb.at(0), pa.at(1)), pb)
      } else if horiz(sb) {
        ln(pa, (pa.at(0), pb.at(1)))
        ln((pa.at(0), pb.at(1)), pb)
      } else {
        let ym = pa.at(1) + (pb.at(1) - pa.at(1)) * r.bend
        ln(pa, (pa.at(0), ym))
        ln((pa.at(0), ym), (pb.at(0), ym))
        ln((pb.at(0), ym), pb)
      }
      sym(r.kinds.at(0), pa, ang(sa))
      sym(r.kinds.at(1), pb, ang(sb))
    }
  }

  // --- legend
  let draw-legend() = {
    let lx = legend.at(0)
    let ly = head + legend.at(1)
    txt(lx, ly, text(fill: th.muted, smallcaps(lower("How to read it"))))
    for (i, (k, label)) in ends.enumerate() {
      let yy = ly + 0.6 * (i + 1)
      ln((lx, yy), (lx + 1.1, yy)); sym(k, (lx + 1.1, yy), 180); txt(lx + 1.5, yy, label)
    }
    for (i, (k, d)) in th.keymap.pairs().enumerate() {
      txt(lx, ly + keys-y + 0.5 * i, [#text(size: 0.85em, fill: d.color)[#d.label] #d.desc])
    }
    let y0 = ly + keys-y + 0.5 * (th.keymap.len() - 1) + 0.92
    for (i, (k, d)) in kind-labels.enumerate() {
      // the swatch is the table's own top rule
      place(top + left, dx: lx * 1cm, dy: (y0 + 0.7 * i) * 1cm,
        line(length: 0.45cm, stroke: 1.4pt + d.fill))
      txt(lx + 0.65, y0 + 0.7 * i, d.label)
    }
  }

  // --- assemble
  let body = block(width: W * 1cm, height: H * 1cm, {
    if eyebrow != none {
      txt(0, 0.2, text(size: 1.2em, fill: th.muted, tracking: 0.04em, smallcaps(lower(eyebrow))))
    }
    if title != none {
      txt(0, 1.3, text(size: 24pt, style: "italic", title))
    }
    for t in tbls { draw-table(t) }
    for r in relations { draw-rel(r) }
    if legend != none { draw-legend() }
  })

  let scaled = if width == auto { body } else {
    scale(width / (W * 1cm) * 100%, reflow: true, body)
  }

  let styled = {
    set text(font: font, size: size, fill: th.ink)
    set block(spacing: 0pt)
    scaled
  }

  if standalone {
    page(width: auto, height: auto, margin: margin, fill: th.bg, styled)
  } else {
    block(fill: th.bg, inset: 1.2cm, styled)
  }
}
