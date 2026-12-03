# E-shop

Jednoduchý e-shop v Ruby on Rails 8.1 (Ruby 3.4, SQLite).

## Ako projekt spustiť

Jediný predpoklad je Docker s Docker Compose.

```bash
docker compose up --build
```

Aplikácia beží na <http://localhost:3000>. Pri prvom štarte sa automaticky
vytvorí databáza, spustia sa migrácie a nahrajú sa vzorové dáta.

Iný port: `PORT=3001 docker compose up --build`.

## Kontrola projektu

```bash
bin/check
```

Skript zostaví image, v kontajneri spustí `bin/ci` (RuboCop, bundler-audit,
Brakeman, testy, seedy) a nakoniec overí, že bežiaca aplikácia odpovedá cez HTTP.

Samotné testy: `docker compose run --rm web bin/rails test`.

## Predpoklady

_Doplní sa priebežne._
