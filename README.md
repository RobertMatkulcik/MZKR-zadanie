# E-shop

Jednoduchý e-shop s hudobnými nástrojmi v Ruby on Rails 8.1 (Ruby 3.4,
PostgreSQL 17). Zákazník si prezrie produkty podľa kategórií, vloží ich do
košíka a odošle objednávku; obchodník v administrácii spravuje kategórie,
produkty a objednávky. Obchod je dvojjazyčný (angličtina, slovenčina) a predáva
v dvoch menách (EUR, CZK).

## Ako projekt spustiť

Jediný predpoklad je Docker s Docker Compose.

```bash
docker compose up --build
```

Spustí sa aplikácia, databáza PostgreSQL a služba, ktorá sťahuje aktuálne
kurzy mien. Aplikácia beží na
<http://localhost:3000>. Pri prvom štarte sa automaticky vytvorí databáza,
spustia sa migrácie a seeder nahrá kategórie a produkty, takže aj čistá
inštancia má naplnený katalóg.

| Čo | Kde |
| --- | --- |
| Obchod | <http://localhost:3000> |
| Prihlásenie zákazníka | <http://localhost:3000/session/new> |
| Administrácia | <http://localhost:3000/admin> (vlastné prihlásenie) |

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

- **Katalóg** – kategórie, zoznam produktov a detail so značkou, cenou,
  dostupnosťou a parametrami.
- **Parametre kategórií** – každá kategória má vlastné parametre (napr. počet
  pražcov pri gitarách) a produkty v nej k nim majú hodnoty.
- **Jazyky** – angličtina a slovenčina, prepínač v hlavičke. Preložené je
  rozhranie, validačné hlášky, názvy kategórií a parametrov a popisy produktov.
- **Meny** – EUR a CZK, prepínač v hlavičke. Objednávka si pamätá menu aj kurz.
- **Košík** – pridanie, zmena množstva, odobratie; množstvo je obmedzené skladom.
- **Objednávka** – formulár s doručovacími údajmi, validácie, potvrdzovacia
  stránka s číslom objednávky.
- **Sklad** – objednávka zníži stav skladu; ak sa tovar medzičasom vypredal,
  objednávka sa odmietne ako celok a nič sa nezapíše.
- **Zľavy** – zľavnená cena produktu (pôvodná cena je prečiarknutá) a zľavové
  kupóny: percentuálne alebo na pevnú sumu, s platnosťou od – do a voľbou, či
  platia aj na už zľavnené produkty.
- **Stavy objednávky** – prijatá, zaplatená, vybavuje sa, odoslaná, doručená,
  zrušená, vrátená; každá zmena sa zapisuje do histórie, ktorú vidí zákazník aj
  administrátor ako časovú os.
- **Faktúry a dobropisy** – pri odoslaní objednávky vznikne faktúra, pri
  vrátení tovaru dobropis. Doklady sú tlačové stránky dostupné z detailu objednávky.
- **Zákaznícky účet** – registrácia, prihlásenie, odhlásenie, história
  vlastných objednávok a predvyplnené údaje pri objednávke. Nákup bez
  registrácie ostáva možný.
- **Administrácia** – úvodný prehľad (objednávky na odoslanie, tržby podľa
  meny, posledné objednávky, nízky sklad, kurzy), správa kategórií vrátane ich parametrov, správa
  produktov (cena, sklad, preklady, hodnoty parametrov), zľavové kupóny, nastavenia (ponúkané
  a predvolené jazyky a meny, ručné stiahnutie kurzov, ručný kurz), zoznam a detail
  objednávok so zmenou stavu a históriou. Má
  vlastné prihlásenie oddelené od zákazníckeho.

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
- Ceny sú konečné, DPH sa osobitne nepočíta.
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

**Jazyky a meny**

- Ktoré jazyky a meny obchod ponúka a ktoré sú predvolené, nastavuje
  administrátor (Settings); bez nastavenia sú zapnuté všetky a predvolená je
  angličtina a euro. Ktoré jazyky a meny vôbec existujú, určuje aplikácia
  (preklady v `config/locales`, zoznam mien v `config/currencies.yml`).
- Nastavenia sa čítajú tolerantne: chýbajúce alebo neplatné hodnoty znamenajú
  „všetko zapnuté", takže obchod má vždy aspoň jeden jazyk a menu.
- Jazyk a mena sú voľbou návštevníka uloženou v session. Jazyk v URL (`/sk/...`) by bol lepší pre vyhľadávače, je
  uvedený medzi ďalšími krokmi.
- Preklady rozhrania sú v `config/locales`. Preklady obsahu katalógu sú
  v stĺpcoch podľa jazyka (`name_en`, `name_sk`); chýbajúci slovenský text sa
  nahradí anglickým. Pri dvoch jazykoch je to najjednoduchšie riešenie, pri
  väčšom počte by preklady patrili do samostatnej tabuľky.
- Názov a značka produktu sa neprekladajú (sú to obchodné názvy), hodnoty
  parametrov tiež nie (čísla a technické označenia).
- Ceny v katalógu sú v základnej mene (EUR). Ostatné meny sa prepočítavajú
  aktuálnym kurzom, ktorý sa sťahuje z kurzového lístka NBS (záložne z ECB,
  odkiaľ NBS kurzy preberá).
- Sťahovanie robí `UpdateExchangeRatesJob`. V Docker Compose ho spúšťa služba
  `scheduler` pri štarte a potom každú hodinu; v produkcii by ho spúšťal cron
  alebo plánovač fronty úloh. Ručne: `bin/rails exchange_rates:update` alebo
  tlačidlo v administrácii (Settings).
- Zlyhanie sťahovania nesmie nič pokaziť: krátke timeouty, len HTTPS, dva
  zdroje, a kurz sa prijme len vtedy, ak je to kladné číslo, nie je starší
  než 10 dní a nelíši sa od používaného kurzu o viac než 20 %. Inak ostáva
  platiť posledný známy kurz. Kým sa nič nestiahlo (napr. bez internetu),
  použije sa záložný kurz z `config/currencies.yml`.
- Administrátor môže kurz nastaviť ručne; automatická aktualizácia ho potom
  neprepíše, kým ho neprepne späť.
- Prepočíta sa jednotková cena a zaokrúhli na celé centy/haliere, až potom sa
  násobí množstvom. Košík aj objednávka počítajú rovnako, takže sa súčty zhodujú.
- Objednávka si ukladá menu, použitý kurz a sumy v tejto mene. Neskoršia zmena
  kurzu ani prepnutie meny už existujúcu objednávku nezmení.
- Administrácia je len v angličtine a ceny sa v nej zadávajú v EUR.

**Katalóg a parametre**

- Parameter sa definuje na kategórii, hodnotu má produkt. Hodnota je text;
  typy parametrov (číslo, výber z možností) a filtrovanie podľa nich nie sú
  súčasťou.
- Zmazanie parametra zmaže aj jeho hodnoty na produktoch; presun produktu do
  inej kategórie zahodí hodnoty parametrov pôvodnej kategórie.
- Slug kategórie sa po vytvorení sám nemení, aby ostali platné odkazy.
- Sklad sa v administrácii zadáva ako absolútna hodnota.

**Zľavy a kupóny**

- Zľavnená cena je voliteľná druhá cena produktu a musí byť nižšia než bežná.
  Kým je vyplnená, produkt sa predáva za ňu; časové obmedzenie akcie nemá.
- Kupón zadáva zákazník v košíku, na objednávku sa dá použiť jeden. Kód
  nerozlišuje veľkosť písmen.
- Percentuálny kupón sa počíta zo súčtu položiek, na ktoré sa vzťahuje. Kupón
  na pevnú sumu je zadaný v EUR, prepočíta sa do meny objednávky a nikdy nie je
  vyšší než súčet týchto položiek (objednávka nemôže vyjsť do mínusu).
- Či kupón platí aj na zľavnené produkty, určuje jeho nastavenie; predvolene
  nie, aby sa zľavy nesčítavali omylom. Kupón, ktorý sa nevzťahuje na nič
  v košíku, sa dá použiť, ale zľava je nulová a zákazník to vidí.
- Platnosť je daná dátumami od – do (vrátane, oba nepovinné) a príznakom
  aktívnosti. Neznámy, expirovaný aj vypnutý kód dostane rovnakú odpoveď
  a počet pokusov je obmedzený, aby sa kódy nedali hádať.
- Platnosť sa overuje pri vložení do košíka, pri každom zobrazení a znova
  v transakcii pri vytvorení objednávky. Kupón, ktorý medzitým prestal
  platiť, z košíka vypadne.
- Objednávka si ukladá kód kupónu a výšku zľavy vo svojej mene. Neskoršia
  zmena alebo zmazanie kupónu ju nezmení.
- Nie je súčasťou: limit počtu použití kupónu, minimálna hodnota objednávky,
  kupóny viazané na kategóriu alebo zákazníka.

**Stavy objednávky**

- Objednávka sa hýbe len dopredu: prijatá → zaplatená → vybavuje sa →
  odoslaná → doručená. Krok sa dá preskočiť (dobierka nie je „zaplatená" pred
  odoslaním), ale nedá sa vrátiť späť. Povolené prechody sú na jednom mieste
  (`Order::TRANSITIONS`) a administrácia ponúka len tie.
- Zrušiť sa dá len objednávka, ktorá ešte nebola odoslaná. Zrušenie vráti
  tovar na sklad; doklad vtedy ešte neexistuje, takže sa žiadny nevystavuje.
- Odoslaná alebo doručená objednávka sa už nedá zrušiť, len vrátiť (zákazník
  zásielku neprevzal alebo odstúpil od zmluvy v zákonnej 14-dňovej lehote).
  Vrátenie vráti tovar na sklad a vystaví dobropis. Administrácia pri
  doručenej objednávke zobrazuje, dokedy lehota plynie; jej dodržanie
  posudzuje administrátor, systém vrátenie po lehote neblokuje (obchod môže
  vyhovieť aj neskôr).
- Vracia sa celá objednávka. Čiastočné vrátenie (len niektoré položky) a
  reklamácie nie sú súčasťou.
- Každá zmena stavu sa zapíše do histórie (z akého stavu, do akého, kedy,
  ktorý administrátor). Záznamy sa len pridávajú. Zákazník vidí časovú os bez
  mien administrátorov.
- Zmena stavu zamyká riadok objednávky, takže dve súbežné zmeny neprejdú obe.
- „Zaplatená" je stav, ktorý nastavuje administrátor ručne; platobná brána
  podľa zadania nie je implementovaná.

**Faktúry a dobropisy**

- Doklady vystavuje aplikácia sama, bez externej fakturačnej služby (napr.
  SuperFaktúra): jej API vyžaduje účet a kľúč, takže by sa projekt nedal
  spustiť bez ďalšej konfigurácie. Vystavenie dokladu je sústredené
  v `Invoice.issue_for` / `Invoice.issue_credit_note_for`, kam by sa volanie
  externej služby dalo doplniť.
- Faktúra sa vystaví pri odoslaní objednávky (ide s tovarom), v tej istej
  transakcii ako zmena stavu, so splatnosťou 14 dní. Objednávka zrušená pred
  odoslaním faktúru nemá.
- Doklad sa po vystavení nemení ani nemaže. Vrátenie tovaru faktúru opraví
  dobropisom na rovnakú sumu so záporným znamienkom; na jednu faktúru vznikne
  najviac jeden dobropis.
- Čísla dokladov tvoria súvislý rad pre každý typ a rok (`INV-2026-00001`,
  `CN-2026-00001`). Číslovanie je serializované databázovým zámkom, takže
  nevzniknú duplicity; neodoslaná objednávka číslo nespotrebuje.
- Doklad si ukladá údaje dodávateľa platné v čase vystavenia (z
  `config/shop.yml`, kde sú vzorové údaje firmy). Položky, ceny a odberateľ sa
  čítajú z objednávky, ktorá ich má uložené ako nemennú kópiu.
- Dodávateľ nie je platiteľ DPH, doklad preto DPH nerozpisuje.
- Doklad je HTML stránka upravená na tlač (uloženie do PDF cez prehliadač)
  a je dostupná len cez náhodný token objednávky. Generovanie PDF na serveri
  a posielanie e-mailom nie je súčasťou.

**Sklad a súbežnosť**

- Sklad sa rezervuje až odoslaním objednávky, nie vložením do košíka.
- Vytvorenie objednávky beží v jednej transakcii: riadky produktov sa zamknú
  (`SELECT ... FOR UPDATE`), sklad sa overí voči aktuálnym dátam, objednávka sa
  uloží a sklad sa zníži. Dvaja zákazníci tak nemôžu kúpiť ten istý posledný
  kus. Produkty sa zamykajú vždy v rovnakom poradí, aby nevznikol deadlock.
  Poslednou poistkou je `CHECK` obmedzenie v databáze (`stock >= 0`).
- Súbežnosť pokrýva test s paralelnými objednávkami z viacerých databázových
  spojení (`test/models/order_concurrency_test.rb`): posledný kus sa predá len
  raz, sklad nikdy neklesne pod nulu a objednávky s rovnakými produktmi
  v opačnom poradí sa navzájom nezablokujú.
- Pri nedostatku tovaru sa objednávka odmietne celá, čiastočné objednávky
  nevznikajú.

**Administrácia**

- Administrátori sa neregistrujú; prvého vytvára seeder z `ADMIN_EMAIL`
  a `ADMIN_PASSWORD`. Predvolené heslo existuje len pre lokálny vývoj a testy,
  inde seeder bez `ADMIN_PASSWORD` skončí chybou.
- Prihlásenie zákazníka a administrátora sú na sebe nezávislé; v jednom
  prehliadači môžu byť aktívne obe naraz.
- Katalóg sa dá spravovať v administrácii; seeder (`db/seeds.rb`) zároveň
  naplní čistú inštanciu kategóriami, parametrami a produktmi.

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
- Časy sa ukladajú v UTC a zobrazujú v časovom pásme obchodu
  (Europe/Bratislava).
- Rozhranie je HTML renderované na serveri s jedným súborom čistého CSS, bez
  JavaScriptu a bez build kroku.
- Docker image je určený na vývoj a kontrolu zadania, nie na produkčné nasadenie.

## Čo by nasledovalo

Jazyk v URL, filtrovanie podľa parametrov, vyhľadávanie, obrázky produktov,
ceny zadané osobitne pre každú menu,
potvrdzovacie e-maily, stránkovanie katalógu,
spôsoby dopravy a platby, DPH, obnova hesla a uložené adresy zákazníka.
