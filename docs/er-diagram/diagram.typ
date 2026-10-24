#import "er-template-tufte.typ": er-diagram, er-table, er-rel

#let theme = (
  bg: rgb("#faf4ed"),
  kinds: (
    default: (fill: rgb("#56949f"), text: white, label: "from the Kaggle export"),
    app: (fill: rgb("#d7827e"), text: white, label: "added by us"),
  ),
  keymap: (
    pk: (label: "PK", color: rgb("#b4637a"), desc: "primary key"),
    fk: (label: "FK", color: rgb("#286983"), desc: "foreign key"),
    uq: (label: "UQ", color: rgb("#ea9d34"), desc: "unique"),
    drv: (label: " *", color: rgb("#907aa9"), desc: "derived")
  ),
)

#er-diagram(
  standalone: true,
  theme: theme,
  table-width: 5.0,
  gap: 1.6,
  eyebrow: "ER DIAGRAM",
  title: "Music Recommendation Database",
  legend: (17.7, 10.0),
  (

    // kaggle stuff

    er-table("artist", at: (col: 0, y: 0.5),
      cols: ("artist_id pk", "artist_name")),
    er-table("track_artist", at: (col: 1, y: 0),
      cols: ("track_id pk fk", "artist_id pk fk", "position")),
    er-table("track", at: (col: 2, y: 0),
      cols: ("track_id pk", "track_name", "album_id fk", "duration_ms", "explicit", "popularity")),
    er-table("track_features", at: (col: 3, y: 0),
      cols: ("track_id pk fk", "danceability", "energy", "key", "mode", "loudness",
             "speechiness", "acousticness", "instrumentalness", "liveness",
             "valence", "tempo", "time_signature", "mood drv", "is_instrumental drv")),

    er-table("genre", at: (col: 0, y: 4.4),
      cols: ("genre_id pk", "genre_name uq")),
    er-table("track_genre", at: (col: 1, y: 3.9),
      cols: ("track_id pk fk", "genre_id pk fk")),

    er-table("album", at: (col: 2),
      cols: ("album_id pk", "album_name")),

    // added by us stuff..

    er-table("play", at: (col: 1), kind: "app",
      cols: ("play_id pk", "user_id fk", "track_id fk", "played_at", "ms_played", "completion_ratio drv")),
    er-table("user", at: (col: 0, y: 7.35), kind: "app",
      cols: ("user_id pk", "created_at")),
  ),
  relations: (
    er-rel("artist.artist_id", "track_artist.artist_id", kinds: ("one", "many")),
    er-rel("track.track_id", "track_artist.track_id", kinds: ("one", "many")),
    er-rel("track.track_id", "track_features.track_id", kinds: ("one", "one")),
    er-rel("genre.genre_id", "track_genre.genre_id", kinds: ("one", "many")),
    er-rel("track.track_id", "track_genre.track_id", kinds: ("one", "many")),
    er-rel("track.track_id", "play.track_id", kinds: ("one", "zero-many")),
    er-rel("user.user_id", "play.user_id", kinds: ("one", "zero-many")),
    er-rel("album.album_id", "track.album_id", kinds: ("one", "one")),
  ),
)


