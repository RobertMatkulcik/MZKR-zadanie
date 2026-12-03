# E-shop

Jednoduchý e-shop s hudobnými nástrojmi v Ruby on Rails 8.1 (Ruby 3.4,
PostgreSQL 17). Zákazník si prezrie produkty podľa kategórií, vloží ich do
košíka a odošle objednávku; obchodník vidí objednávky v administrácii.

## Ako projekt spustiť

Jediný predpoklad je Docker s Docker Compose.

```bash
docker compose up --build
```

Spustí sa aplikácia aj databáza PostgreSQL. Aplikácia beží na
<http://localhost:3000>. Pri prvom štarte sa automaticky vytvorí databáza,
spustia sa migrácie a seeder nahrá kategórie a produkty, takže aj čistá
inštancia má naplnený katalóg.

| Čo | Kde |
| --- | --- |
| Obchod | <http://localhost:3000> |
| Prihlásenie zákazníka | <http://localhost:3000/session/new> |
| Administrácia objednávok | <http://localhost:3000/admin> (vlastné prihlásenie) |

Účty vytvorené seederom pri lokálnom behu:

| Rola | E-mail | Heslo |
| --- | --- | --- |
| Administrátor | `admin@example.com` | `admin12345` |
| Zákazník | `customer@example.com` | `customer12345` |

Nastaviteľné cez premenné prostredia: `PORT` (predvolene 3000), `ADMIN_EMAIL`,
`ADMIN_PASSWORD` (použijú sa pri vytvorení administrátora seederom).

Čistý štart (zmazanie dát vrátane databázy): `docker compose down -v`.

Opätovné nahratie katalógu: `docker compose run --rm web bin/rails db:seed`.
Seeder je idempotentný – nevytvára duplicity a neprepisuje stav skladu
existujúcich produktov.

## Kontrola projektu

```bash
bin/check
```

Skript zostaví image, v kontajneri spustí `bin/ci` (RuboCop, bundler-audit,
Brakeman, testy, seedy) a nakoniec overí, že bežiaca aplikácia odpovedá cez HTTP.

Samotné testy: `docker compose run --rm web bin/rails test`.

Kontroly sa spúšťajú lokálne. V repozitári je pripravená aj konfigurácia pre
GitHub Actions (`.github/workflows/ci.yml`) s rovnakými krokmi; Actions sú
však pre tento repozitár vypnuté.

## Čo aplikácia vie

- **Katalóg** – kategórie, zoznam produktov a detail so značkou, cenou
  a dostupnosťou.
- **Košík** – pridanie, zmena množstva, odobratie; množstvo je obmedzené skladom.
- **Objednávka** – formulár s doručovacími údajmi, validácie, potvrdzovacia
  stránka s číslom objednávky.
- **Sklad** – objednávka zníži stav skladu; ak sa tovar medzičasom vypredal,
  objednávka sa odmietne ako celok a nič sa nezapíše.
- **Zákaznícky účet** – registrácia, prihlásenie, odhlásenie, história
  vlastných objednávok a predvyplnené údaje pri objednávke. Nákup bez
  registrácie ostáva možný.
- **Administrácia** – zoznam a detail objednávok, označenie ako odoslaná,
  zrušenie (vráti tovar na sklad); má vlastné prihlásenie oddelené od
  zákazníckeho.

## Predpoklady a rozhodnutia

**Zákazník a objednávka**

- Registrácia je dobrovoľná. Hosť zadá kontaktné a doručovacie údaje priamo
  pri objednávke; prihlásenému zákazníkovi sa meno a e-mail predvyplnia
  a objednávka sa mu zapíše do histórie.
- Zákazníci a administrátori sú dva oddelené typy účtov v samostatných
  tabuľkách (`customers`, `admin_users`) s vlastným prihlásením. Dôvody:
  administrátorom sa nedá stať cez zákaznícku časť obchodu ani chybou
  v kontrole roly, každý typ má iné pravidlá (platnosť prihlásenia) a časom
  iné dáta. Spoločné správanie (heslo, e-mail) je v module `Account`.
- Platba sa nerieši (podľa zadania); predpokladá sa dobierka. Doprava je
  jediná a zadarmo.
- Ceny sú konečné a v eurách, DPH sa osobitne nepočíta.
- Doručuje sa na Slovensko a do Česka: PSČ musí mať 5 číslic. Telefón je
  nepovinný; ak je vyplnený, musí mať 9 – 15 číslic s voliteľnou predvoľbou.
- Všetky údaje objednávky sa validujú na serveri (povinné polia, formát
  e-mailu, PSČ a telefónu, maximálne dĺžky) a pred uložením sa normalizujú
  (orezanie medzier, malé písmená v e-maile, jednotný tvar PSČ). HTML atribúty
  vo formulári sú len pohodlie pre používateľa, nie ochrana.
- Potvrdzovací e-mail sa neposiela; zákazník dostane odkaz na stránku objednávky.
- Stránka objednávky je dostupná cez náhodný token v URL (nie cez poradové
  `id`), takže objednávky cudzích zákazníkov sa nedajú uhádnuť ani prechádzať.

**Dáta**

- Peniaze sú uložené ako celé číslo v centoch (`price_cents`), aby nevznikali
  zaokrúhľovacie chyby.
- Položka objednávky si ukladá kópiu názvu a ceny produktu. Neskoršia zmena
  katalógu tak nemení už vytvorené objednávky.
- Produkt, ktorý už bol objednaný, sa nedá zmazať; rovnako kategória, ktorá
  má produkty.
- Každý produkt patrí práve do jednej kategórie; kategórie sú jednoúrovňové
  a v URL vystupujú pod čitateľným slugom (`/categories/electric-guitars`).
- Košík je v session (cookie) a obsahuje len `id` produktov a množstvá; ceny
  a názvy sa vždy čítajú z databázy. Netreba tak tabuľku košíkov ani upratovanie
  opustených košíkov; nevýhodou je, že košík sa neprenáša medzi zariadeniami.

**Sklad a súbežnosť**

- Sklad sa rezervuje až odoslaním objednávky, nie vložením do košíka.
- Vytvorenie objednávky beží v jednej transakcii: riadky produktov sa zamknú
  (`SELECT ... FOR UPDATE`), sklad sa overí voči aktuálnym dátam, objednávka sa
  uloží a sklad sa zníži. Dvaja zákazníci tak nemôžu kúpiť ten istý posledný
  kus. Produkty sa zamykajú vždy v rovnakom poradí, aby nevznikol deadlock.
  Poslednou poistkou je `CHECK` obmedzenie v databáze (`stock >= 0`).
- Pri nedostatku tovaru sa objednávka odmietne celá, čiastočné objednávky
  nevznikajú.

**Administrácia**

- Administrátori sa neregistrujú; prvého vytvára seeder z `ADMIN_EMAIL`
  a `ADMIN_PASSWORD`. Predvolené heslo existuje len pre lokálny vývoj a testy,
  inde seeder bez `ADMIN_PASSWORD` skončí chybou.
- Prihlásenie zákazníka a administrátora sú na sebe nezávislé; v jednom
  prehliadači môžu byť aktívne obe naraz.
- Správa katalógu cez UI nie je súčasťou; kategórie a produkty sa plnia cez
  seeder (`db/seeds.rb`).

**Bezpečnosť**

- Heslá sa ukladajú len ako bcrypt hash, minimálna dĺžka je 8 znakov.
- Prihlásenie trvá rovnako dlho pre existujúci aj neexistujúci e-mail a vracia
  rovnakú hlášku, takže neprezrádza, ktoré účty existujú.
- Session je v šifrovanej cookie, ktorá sa na serveri nedá zneplatniť. Preto sa
  pri každej požiadavke overuje, že účet stále existuje a že session nebola
  nečinná dlhšie než limit: 30 minút pre administrátora, 14 dní pre zákazníka.
- Pri prihlásení sa session vymení za novú (ochrana proti session fixation),
  košík sa pritom zachová.
- Počet pokusov je obmedzený podľa IP adresy: prihlásenie 10 za 3 minúty,
  registrácia 10 za 10 minút, vytvorenie objednávky 10 za 10 minút (brzda
  proti hromadnému vykupovaniu skladu skriptom).
- Content Security Policy povoľuje len vlastný pôvod, skripty sú zakázané
  úplne a stránky sa nedajú vložiť do rámu.
- Stránky s osobnými údajmi (objednávka, administrácia) sa neukladajú do cache
  a stránka objednávky je vylúčená z vyhľadávačov. Osobné údaje z objednávky
  sa nezapisujú do logov.
- Ceny, názvy a sklad sa nikdy neberú z požiadavky klienta, vždy z databázy;
  formulár objednávky prijíma len vymenované polia.
- Známe obmedzenia: chýba obnova a zmena hesla, overenie e-mailu pri
  registrácii, dvojfaktorové overenie a audit log administrácie. Registrácia
  prezradí, že e-mail je už použitý. Limit pokusov je viazaný na IP adresu.
  Kto pozná odkaz na objednávku, vidí jej údaje (aby fungoval aj nákup hosťa).

**Technické**

- Databáza je PostgreSQL, beží ako samostatná služba v Docker Compose.
  Prístupové údaje sa berú z premenných prostredia (`DB_HOST`, `DB_USER`,
  `DB_PASSWORD`); hodnoty v `compose.yaml` sú určené len na lokálny beh.
- Rozhranie je HTML renderované na serveri s jedným súborom čistého CSS, bez
  JavaScriptu a bez build kroku, v angličtine.
- Docker image je určený na vývoj a kontrolu zadania, nie na produkčné nasadenie.

## Čo by nasledovalo

Správa katalógu v administrácii, vyhľadávanie a filtrovanie, obrázky produktov,
potvrdzovacie e-maily, stránkovanie katalógu,
spôsoby dopravy a platby, DPH, obnova hesla a uložené adresy zákazníka.
