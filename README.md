# Music Recommendation Database

> Database design and implementation for a music streaming and audio features analysis platform

In this project, we use a dataset of Spotify tracks ranging over 114 genres[^1] to build a normalized [SQLite](https://www.sqlite.org/) database. The database supports music recommendation queries over audio features (danceability, energy, valence, tempo, etc.) and simulated listening history.

## Repository layout

| Path | Description |
| --- | --- |
| [`notebook.ipynb`](notebook.ipynb) | Cleans the CSV, builds the schema, loads `data/spotify.db`, generates synthetic users/plays, and runs queries Q1–Q11 |
| [`data/dataset.csv`](data/dataset.csv) | Raw Kaggle export (~114k rows)[^1] |
| [`data/spotify.db`](data/spotify.db) | Generated SQLite database |
| [`docs/er-diagram/`](docs/er-diagram/) | ER diagram source ([Typst](docs/er-diagram/diagram.typ)) and the rendered [PDF](docs/er-diagram/diagram.pdf) |
| [`docs/presentation/`](docs/presentation/) | Project slides ([Typst](docs/presentation/slides.typ)) and the rendered [PDF](docs/presentation/slides.pdf) |

## Schema

See the [ER diagram](docs/er-diagram/diagram.pdf). Tables derived from the Kaggle export are split into 3NF:

- `track`, `track_features` (1:1; includes derived `mood` and `is_instrumental`)
- `artist`, `track_artist` (many-to-many, ordered by `position`)
- `album`
- `genre`, `track_genre` (many-to-many)

Tables added by us to model usage:

- `user`
- `play` (user listening events, with derived `completion_ratio`)

| Table | Rows |
| --- | --- |
| `track` / `track_features` | 89,740 |
| `artist` | 29,858 |
| `album` | 46,589 |
| `genre` | 114 |
| `user` | 1,000 |
| `play` | 79,743 |

## Data notes

- The Kaggle dataset has no users or listening history, so `user` and `play` are synthetic. They are generated in the notebook with a fixed seed (`4710`) using per-user genre tastes, popularity-weighted track choice, and evening-heavy listening times. This code was AI-generated.
- Rows missing artist, album, or track name are dropped. A track that appears under several genres is kept once, with its highest-popularity row, and linked to each genre through `track_genre`.
- The same song on different compilation albums has different `track_id`s; these are intentionally kept as separate tracks.
- `mood` is derived by splitting `valence` and `energy` at 0.5 (`happy`, `calm`, `intense`, `sad`); `is_instrumental` is `instrumentalness > 0.5`.

## Usage

Requires Python 3 with `pandas`, `numpy`, and Jupyter.

```bash
jupyter notebook notebook.ipynb
```

Run all cells from the repository root. This rebuilds `data/spotify.db` from `data/dataset.csv`. To render the ER diagram and slides:

```bash
cd docs && make
```

## Example Queries

The [notebook](notebook.ipynb) has query results.

**Q1.** What are the top 10 most popular tracks across all genres?

```sql
SELECT track_name FROM track
ORDER BY popularity DESC
LIMIT 10
```

**Q2.** Which 5 artists have the highest average track popularity?

```sql
SELECT artist_name, AVG(popularity) as avg_popularity
FROM artist
JOIN track_artist ON artist.artist_id = track_artist.artist_id
JOIN track ON track_artist.track_id = track.track_id
GROUP BY artist_name
ORDER BY avg_popularity DESC
LIMIT 5
```

**Q3.** What is the average song duration (in minutes) for each genre?

```sql
SELECT genre_name, AVG(duration_ms / 60000) as dur_min
FROM genre
JOIN track_genre ON genre.genre_id = track_genre.genre_id
JOIN track ON track_genre.track_id = track.track_id
GROUP BY genre_name
ORDER BY dur_min DESC
```

**Q4.** Which albums contain more than 10 tracks?

```sql
SELECT album.album_name, COUNT(track.track_id) as track_count
FROM album
JOIN track ON album.album_id = track.album_id
GROUP BY album.album_name
HAVING track_count > 10
ORDER BY track_count DESC
```

**Q5.** What are the top 5 most danceable tracks with energy scores above 0.8?

```sql
SELECT DISTINCT track_name, danceability, energy
FROM track
JOIN track_features ON track.track_id = track_features.track_id
WHERE energy > 0.8
ORDER BY danceability DESC
LIMIT 5
```

**Q6.** Which genre has the highest average valence (happiness score)?

```sql
SELECT genre_name, AVG(valence) AS avg_happiness
FROM genre
JOIN track_genre ON track_genre.genre_id = genre.genre_id
JOIN track ON track_genre.track_id = track.track_id
JOIN track_features ON track_features.track_id = track.track_id
GROUP BY track_genre.genre_id
ORDER BY avg_happiness DESC
LIMIT 5
```

**Q7.** What are the top 5 longest tracks recorded in the database?

```sql
SELECT track_name, duration_ms
FROM track
ORDER BY duration_ms DESC
LIMIT 5
```

**Q8.** What genres do users like to listen to the most?

```sql
SELECT genre_name, COUNT(*) as play_count
FROM play
JOIN track_genre ON play.track_id = track_genre.track_id
JOIN genre ON genre.genre_id = track_genre.genre_id
GROUP BY genre_name
ORDER BY play_count DESC
LIMIT 5
```

**Q9.** Which artists have released tracks across more than 3 distinct genres?

```sql
SELECT artist_name, COUNT(DISTINCT genre_id) as GENRE_COUNT
FROM artist
JOIN track_artist ON track_artist.artist_id = artist.artist_id
JOIN track_genre ON track_genre.track_id = track_artist.track_id
GROUP BY artist_name
HAVING GENRE_COUNT > 3
ORDER BY GENRE_COUNT DESC
```

**Q10.** What songs are most prevalent in user song plays?

```sql
SELECT track.track_name, COUNT(play.play_id) AS play_count
FROM play
JOIN track ON play.track_id = track.track_id
GROUP BY track.track_id
ORDER BY play_count DESC
LIMIT 10
```

**Q11.** Find all tracks whose tempo falls within a user-specified range (`:min` to `:max` BPM; the notebook uses 140–160).

```sql
SELECT DISTINCT track_name, tempo
FROM track
JOIN track_features ON track.track_id = track_features.track_id
WHERE tempo BETWEEN :min AND :max
```

_References_

[^1]: Maharshi Pandya. (n.d.). 🎹 Spotify Tracks Dataset [Data set]. Kaggle. [https://doi.org/10.34740/KAGGLE/DSV/4372070](https://doi.org/10.34740/KAGGLE/DSV/4372070)
