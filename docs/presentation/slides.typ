// slides.typ — project presentation. Styles and slide helpers live in
// slide-template-tufte.typ.
//
// Compile from the repository root (the ER diagram lives in a sibling folder,
// so the root has to be `docs`):
//
//   typst compile --root docs docs/presentation/slides.typ

#import "slide-template-tufte.typ": *

// The accent colours match the table kinds in docs/er-diagram/diagram.typ.
#let kaggle = rgb("#56949f")   // tables from the Kaggle export
#let ours = rgb("#d7827e")     // tables added by us

#show: tufte-slides.with(
  title: "Music Recommendation Database",
  author: "CSCI 4710 Group 1",
  running-head: [music recommendation database],
)

// ---------------------------------------------------------------- 1. title
#title-slide(
  eyebrow: "CSCI 4710 · Final project · Group 1",
  [Music Recommendation Database],
  subtitle: [
    Database design and implementation for a music streaming and
    audio features analysis platform.
  ],
)

// ---------------------------------------------------------------- 2. the idea
#slide(
  title: [From one wide CSV to a normalized database],
  margin: [
    #note(1)[Maharshi Pandya. _Spotify Tracks Dataset_. Kaggle.
    doi:10.34740/KAGGLE/DSV/4372070]

    #v(0.4cm)
    Audio features are Spotify's own scores, mostly on a 0–1 scale:
    danceability, energy, valence (happiness), acousticness, speechiness,
    instrumentalness, liveness. Tempo is in BPM, loudness in dB.
  ],
)[
  We start from a Kaggle export of Spotify tracks spanning
  *114 genres*, roughly 114,000 rows.#super[1]
  Every row repeats its artist, album and genre, so the same facts appear
  over and over.

  We split it into a normalized #link("https://www.sqlite.org/")[SQLite]
  database that supports recommendation queries over audio features ---
  danceability, energy, valence, tempo --- and over a simulated listening
  history.

  #v(0.4cm)
  #grid(
    columns: (auto, 1fr), column-gutter: 0.6cm, row-gutter: 0.35cm,
    text(fill: muted)[in], [`data/dataset.csv` --- raw Kaggle export],
    text(fill: muted)[build], [`notebook.ipynb` --- clean, create schema, load, simulate, query],
    text(fill: muted)[out], [`data/spotify.db` --- the SQLite database],
  )
]

// ---------------------------------------------------------------- 3. ER diagram
#figure-slide(
  image("../er-diagram/diagram-slide.pdf", width: 100%, height: 100%, fit: "contain"))

// ---------------------------------------------------------------- 4. schema
// Row counts, with a thin bar for scale (all bars share one axis).
#let counts = (
  ("track / track_features", 89740, kaggle),
  ("album", 46589, kaggle),
  ("artist", 29858, kaggle),
  ("genre", 114, kaggle),
  ("play", 79743, ours),
  ("user", 1000, ours),
)
#let max-count = 89740

#slide(
  title: [Eight tables in third normal form],
  margin: [
    The Kaggle export has no users or plays. #text(fill: ours)[`user`] and
    #text(fill: ours)[`play`] are ours, generated so the database has a
    listening history to recommend from.

    #v(0.4cm)
    Bars share one axis: the 114 genres are barely a mark next to
    about 90k tracks.
  ],
)[
  #text(fill: kaggle)[From the Kaggle export]
  #v(-0.2cm)
  - #tbl("track"), #tbl("track_features") --- one-to-one; features include
    derived #tbl("mood") and #tbl("is_instrumental")
  - #tbl("artist"), #tbl("track_artist") --- many-to-many, ordered by #tbl("position")
  - #tbl("album")
  - #tbl("genre"), #tbl("track_genre") --- many-to-many

  #text(fill: ours)[Added by us]
  #v(-0.2cm)
  - #tbl("user"), #tbl("play") --- listening events, with derived #tbl("completion_ratio")

  #v(0.3cm)
  #set text(size: 11pt)
  #grid(
    columns: (5.2cm, 1.7cm, 1fr), column-gutter: 0.3cm, row-gutter: 0.22cm,
    align: (left, right, left + horizon),
    ..counts.map(((name, n, c)) => (
      tbl(name),
      text(number-width: "tabular", {
        let s = str(n)
        if n >= 1000 { s.slice(0, s.len() - 3) + "," + s.slice(s.len() - 3) } else { s }
      }),
      box(width: 100%, line(length: calc.max(n / max-count, 0.004) * 100%, stroke: 3pt + c)),
    )).flatten(),
  )
]

// ---------------------------------------------------------------- 5. cleaning
#slide(
  title: [What we cleaned, and what we kept],
  margin: [
    Keeping one row per track (by highest popularity) is what lets
    #tbl("track_id") be a primary key; the genres it lost are not lost,
    they move to #tbl("track_genre").
  ],
)[
  *Dropped:* rows missing artist, album or track name.

  *Deduplicated:* a track listed under several genres is kept once ---
  its highest-popularity row --- and linked to each genre through
  #tbl("track_genre").

  *Kept apart on purpose:* the same song on different compilation albums
  has different #tbl("track_id")s, so these stay separate tracks.

  *Derived:* #tbl("is_instrumental") is #tbl("instrumentalness > 0.5")\;
  #tbl("mood") splits valence and energy at 0.5.
]

// ---------------------------------------------------------------- 6. mood
// valence × energy split into quadrants, drawn as a small plot.
#let quad = {
  let s = 8cm
  box(width: s + 1.2cm, height: s + 1cm, {
    place(dx: 1.2cm, dy: 0cm, {
      // frame: two axes only
      place(line(start: (0pt, s), end: (s, s), stroke: 0.6pt + ink))
      place(line(start: (0pt, 0pt), end: (0pt, s), stroke: 0.6pt + ink))
      // the 0.5 splits
      place(line(start: (s / 2, 0pt), end: (s / 2, s), stroke: (paint: hair, thickness: 0.6pt, dash: "dashed")))
      place(line(start: (0pt, s / 2), end: (s, s / 2), stroke: (paint: hair, thickness: 0.6pt, dash: "dashed")))
      let lab(x, y, t, d) = place(dx: x, dy: y, box(width: s / 2, height: s / 2,
        align(center + horizon, [#text(size: 17pt, style: "italic", t) \ #text(size: 8.5pt, fill: muted, d)])))
      lab(0pt, 0pt, "intense", "low valence, high energy")
      lab(s / 2, 0pt, "happy", "high valence, high energy")
      lab(0pt, s / 2, "sad", "low valence, low energy")
      lab(s / 2, s / 2, "calm", "high valence, low energy")
      set text(size: 9pt, fill: muted)
      place(dx: -0.4cm, dy: s - 0.2cm, "0")
      place(dx: s / 2 - 0.2cm, dy: s + 0.15cm, "0.5")
      place(dx: s - 0.1cm, dy: s + 0.15cm, "1")
      place(dx: -0.75cm, dy: s / 2 - 0.2cm, "0.5")
      place(dx: -0.4cm, dy: -0.2cm, "1")
      place(dx: s / 2 - 0.6cm, dy: s + 0.55cm, text(fill: ink, size: 10pt)[valence →])
      place(dx: -1.25cm, dy: s / 2 + 1.6cm, rotate(-90deg, origin: top + left, text(fill: ink, size: 10pt)[energy →]))
    })
  })
}

#slide(
  title: [#tbl("mood"): two features, four words],
  margin: [
    Valence is Spotify's measure of musical positiveness; energy of
    intensity and activity. Splitting each at 0.5 turns two continuous
    scores into a label a listener would recognise --- and that a query
    can group by.
  ],
)[
  #align(center, quad)
]

// ---------------------------------------------------------------- 7. synthetic
#slide(
  title: [A simulated listening history],
  margin: [
    The generating code was AI-generated. A fixed seed makes every run of
    the notebook produce the same users and plays.
  ],
)[
  Recommendation needs listeners, and the Kaggle data has none. The
  notebook generates them:

  #v(0.2cm)
  #grid(
    columns: (auto, 1fr), column-gutter: 0.8cm, row-gutter: 0.45cm,
    text(size: 26pt)[1,000], [users, each with their own *genre tastes*],
    text(size: 26pt)[79,743], [plays, choosing tracks *weighted by popularity*,
      at *evening-heavy* times of day],
    text(size: 26pt)[4710], [the random seed],
  )

  #v(0.3cm)
  Each play records #tbl("ms_played")\; #tbl("completion_ratio") derives
  how much of the track was heard.
]

// ---------------------------------------------------------------- 8–10. queries
// Queries in order, four to a slide. A query with a comment gets a
// superscript; the comment is set as a footnote at the foot of its slide.

#query-slide([Queries 1–4], (
  query(1, [Top 10 most popular tracks across all genres.],
```sql
SELECT track_name FROM track
ORDER BY popularity DESC
LIMIT 10
```),
  query(2, [The 5 artists with the highest average track popularity.],
```sql
SELECT artist_name, AVG(popularity) as avg_popularity
FROM artist
JOIN track_artist ON artist.artist_id = track_artist.artist_id
JOIN track ON track_artist.track_id = track.track_id
GROUP BY artist_name
ORDER BY avg_popularity DESC
LIMIT 5
```),
  query(3, [Average song duration, in minutes, for each genre.],
```sql
SELECT genre_name, AVG(duration_ms / 60000) as dur_min
FROM genre
JOIN track_genre ON genre.genre_id = track_genre.genre_id
JOIN track ON track_genre.track_id = track.track_id
GROUP BY genre_name
ORDER BY dur_min DESC
```),
  query(4, [Albums containing more than 10 tracks.],
```sql
SELECT album.album_name, COUNT(track.track_id) as track_count
FROM album
JOIN track ON album.album_id = track.album_id
GROUP BY album.album_name
HAVING track_count > 10
ORDER BY track_count DESC
```),
))

#query-slide([Queries 5–8], (
  query(5, [The 5 most danceable tracks with energy above 0.8.#super[2]],
```sql
SELECT DISTINCT track_name, danceability, energy
FROM track
JOIN track_features ON track.track_id = track_features.track_id
WHERE energy > 0.8
ORDER BY danceability DESC
LIMIT 5
```),
  query(6, [The genre with the highest average valence (happiness).],
```sql
SELECT genre_name, AVG(valence) AS avg_happiness
FROM genre
JOIN track_genre ON track_genre.genre_id = genre.genre_id
JOIN track ON track_genre.track_id = track.track_id
JOIN track_features ON track_features.track_id = track.track_id
GROUP BY track_genre.genre_id
ORDER BY avg_happiness DESC
LIMIT 5
```),
  query(7, [The 5 longest tracks in the database.],
```sql
SELECT track_name, duration_ms
FROM track
ORDER BY duration_ms DESC
LIMIT 5
```),
  query(8, [The genres users listen to most.],
```sql
SELECT genre_name, COUNT(*) as play_count
FROM play
JOIN track_genre ON play.track_id = track_genre.track_id
JOIN genre ON genre.genre_id = track_genre.genre_id
GROUP BY genre_name
ORDER BY play_count DESC
LIMIT 5
```),
), notes: (
  ("2", [The same track on different compilation albums has different
    #tbl("track_id")s. We leave these in on purpose: they tell a
    recommender which albums a track appears on.]),
))

#query-slide([Queries 9–11], (
  query(9, [Artists with tracks in more than 3 distinct genres.],
```sql
SELECT artist_name, COUNT(DISTINCT genre_id) as GENRE_COUNT
FROM artist
JOIN track_artist ON track_artist.artist_id = artist.artist_id
JOIN track_genre ON track_genre.track_id = track_artist.track_id
GROUP BY artist_name
HAVING GENRE_COUNT > 3
ORDER BY GENRE_COUNT DESC
```),
  query(10, [The songs most prevalent in user plays.],
```sql
SELECT track.track_name, COUNT(play.play_id) AS play_count
FROM play
JOIN track ON play.track_id = track.track_id
GROUP BY track.track_id
ORDER BY play_count DESC
LIMIT 10
```),
  query(11, [Tracks whose tempo falls in a user-specified range.#super[3]],
```sql
SELECT DISTINCT track_name, tempo
FROM track
JOIN track_features ON track.track_id = track_features.track_id
WHERE tempo BETWEEN :min AND :max
```),
), notes: (
  ("3", [#tbl(":min") and #tbl(":max") are tempo bounds in BPM, bound as
    query parameters; the notebook uses 120 to 130.]),
))

// ---------------------------------------------------------------- 11. reproduce
#slide(
  title: [Reproducing it],
  margin: [
    #note(1)[Maharshi Pandya. (n.d.). _Spotify Tracks Dataset_ \[Data set\].
    Kaggle. #link("https://doi.org/10.34740/KAGGLE/DSV/4372070")[doi:10.34740/KAGGLE/DSV/4372070]]
  ],
)[
  Requires Python 3 with #tbl("pandas"), #tbl("numpy") and Jupyter. Run
  all cells from the repository root; this rebuilds #tbl("data/spotify.db")
  from #tbl("data/dataset.csv").

  ```bash
  jupyter notebook notebook.ipynb
  ```

  The ER diagram and these slides are written in Typst:

  ```bash
  typst compile docs/er-diagram/diagram.typ
  typst compile --root docs docs/presentation/slides.typ
  ```
]
