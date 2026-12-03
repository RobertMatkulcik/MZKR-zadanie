# Catalogue of a music store: categories, their parameters and products.
#
# The seed is idempotent - records are matched by a natural key (category slug,
# parameter name, product brand + name) and updated in place, so it can be run
# repeatedly (bin/rails db:seed) without creating duplicates.
#
# Texts are given as [English, Slovak]. Parameter values are language-neutral.

CATALOGUE = [
  {
    name: [ "Electric Guitars", "Elektrické gitary" ],
    parameters: {
      pickups: [ "Pickup configuration", "Konfigurácia snímačov" ],
      frets: [ "Number of frets", "Počet pražcov" ],
      scale: [ "Scale length", "Dĺžka menzúry" ]
    },
    products: [
      { brand: "Yamaha", name: "Pacifica 112V", price_cents: 27_900, stock: 8,
        description: [ "Versatile electric guitar with an alder body.", "Všestranná elektrická gitara s jelšovým telom." ],
        values: { pickups: "HSS", frets: "22", scale: "648 mm" } },
      { brand: "Epiphone", name: "Les Paul Standard 50s", price_cents: 59_900, stock: 4,
        description: [ "Mahogany body with a maple top for a warm, thick tone.", "Mahagónové telo s javorovou doskou pre teplý, hutný tón." ],
        values: { pickups: "HH", frets: "22", scale: "628 mm" } },
      { brand: "Squier", name: "Classic Vibe 60s Stratocaster", price_cents: 42_900, stock: 6,
        description: [ "Vintage-inspired guitar with a tremolo bridge.", "Gitara inšpirovaná šesťdesiatymi rokmi s tremolo kobylkou." ],
        values: { pickups: "SSS", frets: "21", scale: "648 mm" } },
      { brand: "Ibanez", name: "RG421", price_cents: 34_900, stock: 0,
        description: [ "Fast, thin neck aimed at rock and metal players.", "Rýchly, tenký krk pre rockových a metalových hráčov." ],
        values: { pickups: "HH", frets: "24", scale: "648 mm" } }
    ]
  },
  {
    name: [ "Acoustic Guitars", "Akustické gitary" ],
    parameters: {
      strings: [ "Number of strings", "Počet strún" ],
      frets: [ "Number of frets", "Počet pražcov" ],
      scale: [ "Scale length", "Dĺžka menzúry" ]
    },
    products: [
      { brand: "Yamaha", name: "F310", price_cents: 13_900, stock: 15,
        description: [ "Popular dreadnought for beginners with a spruce top.", "Obľúbený dreadnought pre začiatočníkov so smrekovou doskou." ],
        values: { strings: "6", frets: "20", scale: "634 mm" } },
      { brand: "Fender", name: "CD-60S", price_cents: 19_900, stock: 9,
        description: [ "Dreadnought with a solid spruce top and easy-to-play neck.", "Dreadnought s masívnou smrekovou doskou a pohodlným krkom." ],
        values: { strings: "6", frets: "20", scale: "643 mm" } },
      { brand: "Cort", name: "AD810", price_cents: 12_900, sale_price_cents: 10_900, stock: 12,
        description: [ "Affordable acoustic guitar with a balanced, open sound.", "Cenovo dostupná akustická gitara s vyváženým zvukom." ],
        values: { strings: "6", frets: "20", scale: "643 mm" } },
      { brand: "Yamaha", name: "C40", price_cents: 11_900, stock: 20,
        description: [ "Full-size classical guitar with nylon strings.", "Klasická gitara plnej veľkosti s nylonovými strunami." ],
        values: { strings: "6", frets: "18", scale: "650 mm" } }
    ]
  },
  {
    name: [ "Bass Guitars", "Basgitary" ],
    parameters: {
      strings: [ "Number of strings", "Počet strún" ],
      frets: [ "Number of frets", "Počet pražcov" ],
      scale: [ "Scale length", "Dĺžka menzúry" ]
    },
    products: [
      { brand: "Squier", name: "Affinity Precision Bass PJ", price_cents: 27_900, stock: 5,
        description: [ "Bass with a split-coil and a single-coil pickup.", "Basgitara so snímačmi split-coil a single-coil." ],
        values: { strings: "4", frets: "20", scale: "864 mm" } },
      { brand: "Ibanez", name: "GSR200", price_cents: 23_900, stock: 7,
        description: [ "Lightweight bass with a slim neck and active bass boost.", "Ľahká basgitara s tenkým krkom a aktívnym zvýraznením basov." ],
        values: { strings: "4", frets: "22", scale: "864 mm" } },
      { brand: "Yamaha", name: "TRBX304", price_cents: 37_900, stock: 3,
        description: [ "Active bass with a five-way performance EQ switch.", "Aktívna basgitara s päťpolohovým prepínačom ekvalizéra." ],
        values: { strings: "4", frets: "24", scale: "864 mm" } }
    ]
  },
  {
    name: [ "Keyboards & Pianos", "Klávesy a piána" ],
    parameters: {
      keys: [ "Number of keys", "Počet kláves" ],
      polyphony: [ "Polyphony (voices)", "Polyfónia (hlasov)" ]
    },
    products: [
      { brand: "Yamaha", name: "P-45", price_cents: 39_900, stock: 6,
        description: [ "Compact digital piano with weighted keys.", "Kompaktné digitálne piáno s váženou klaviatúrou." ],
        values: { keys: "88", polyphony: "64" } },
      { brand: "Casio", name: "CT-S300", price_cents: 16_900, sale_price_cents: 14_900, stock: 10,
        description: [ "Portable keyboard with touch-sensitive keys and 400 tones.", "Prenosný keyboard s dynamickou klaviatúrou a 400 zvukmi." ],
        values: { keys: "61", polyphony: "48" } },
      { brand: "Roland", name: "FP-30X", price_cents: 69_900, stock: 2,
        description: [ "Digital piano with a hammer-action keyboard and Bluetooth.", "Digitálne piáno s kladivkovou mechanikou a Bluetooth." ],
        values: { keys: "88", polyphony: "256" } },
      { brand: "Arturia", name: "MiniLab 3", price_cents: 9_900, stock: 14,
        description: [ "MIDI controller with pads, knobs and faders.", "MIDI kontrolér s padmi, potenciometrami a fadermi." ],
        values: { keys: "25" } }
    ]
  },
  {
    name: [ "Drums & Percussion", "Bicie a perkusie" ],
    parameters: {
      type: [ "Type", "Typ" ],
      pieces: [ "Pieces in set", "Počet kusov v sade" ]
    },
    products: [
      { brand: "Roland", name: "TD-07DMK", price_cents: 79_900, stock: 2,
        description: [ "Electronic drum kit with mesh heads for quiet practice.", "Elektronická bicia súprava so sieťovanými blanami na tiché cvičenie." ],
        values: { type: "E-drums", pieces: "5" } },
      { brand: "Pearl", name: "Roadshow 22", price_cents: 64_900, stock: 1,
        description: [ "Complete acoustic drum set including hardware and cymbals.", "Kompletná akustická bicia súprava vrátane hardvéru a činelov." ],
        values: { type: "Acoustic", pieces: "5" } },
      { brand: "Meinl", name: "Headliner Cajon", price_cents: 10_900, stock: 11,
        description: [ "Cajon with adjustable snare wires and a punchy bass tone.", "Cajon s nastaviteľnými strunami a výrazným basovým tónom." ],
        values: { type: "Cajon", pieces: "1" } },
      { brand: "Vic Firth", name: "American Classic 5A", price_cents: 1_290, stock: 60,
        description: [ "Pair of hickory drumsticks with a wooden tip.", "Pár hikorových paličiek s drevenou špičkou." ],
        values: { type: "5A", pieces: "2" } }
    ]
  },
  {
    name: [ "Studio & Recording", "Štúdio a nahrávanie" ],
    parameters: {
      connection: [ "Connection", "Pripojenie" ]
    },
    products: [
      { brand: "Focusrite", name: "Scarlett 2i2 4th Gen", price_cents: 18_900, stock: 9,
        description: [ "Audio interface with two inputs and two outputs.", "Zvuková karta s dvoma vstupmi a dvoma výstupmi." ],
        values: { connection: "USB-C" } },
      { brand: "Shure", name: "SM58", price_cents: 10_900, sale_price_cents: 9_900, stock: 18,
        description: [ "Dynamic vocal microphone, a stage standard for decades.", "Dynamický spevový mikrofón, desaťročia overený štandard na pódiách." ],
        values: { connection: "XLR" } },
      { brand: "Audio-Technica", name: "ATH-M50x", price_cents: 14_900, stock: 7,
        description: [ "Closed-back studio headphones with detailed sound.", "Uzavreté štúdiové slúchadlá s detailným zvukom." ],
        values: { connection: "3.5 mm / 6.3 mm jack" } },
      { brand: "PreSonus", name: "Eris 3.5", price_cents: 11_900, stock: 0,
        description: [ "Pair of compact active studio monitors.", "Pár kompaktných aktívnych štúdiových monitorov." ],
        values: { connection: "TRS / RCA" } }
    ]
  },
  {
    name: [ "Accessories", "Príslušenstvo" ],
    parameters: {
      pieces: [ "Pieces in pack", "Počet kusov v balení" ]
    },
    products: [
      { brand: "Ernie Ball", name: "Regular Slinky 10-46", price_cents: 790, stock: 120,
        description: [ "Set of nickel-wound strings for electric guitar.", "Sada poniklovaných strún na elektrickú gitaru." ],
        values: { pieces: "6" } },
      { brand: "D'Addario", name: "EJ16 Phosphor Bronze", price_cents: 990, stock: 80,
        description: [ "Set of light-gauge strings for acoustic guitar.", "Sada tenších strún na akustickú gitaru." ],
        values: { pieces: "6" } },
      { brand: "Boss", name: "TU-3 Chromatic Tuner", price_cents: 9_900, stock: 13,
        description: [ "Pedal tuner with a bright LED meter.", "Pedálová ladička s jasným LED ukazovateľom." ],
        values: { pieces: "1" } },
      { brand: "Dunlop", name: "Tortex Standard 0.73", price_cents: 690, stock: 200,
        description: [ "Pack of guitar picks.", "Balenie gitarových brnkátok." ],
        values: { pieces: "12" } },
      { brand: "Hercules", name: "GS414B Plus", price_cents: 3_990, stock: 25,
        description: [ "Guitar stand with an auto-grip locking system.", "Gitarový stojan so samosvorným systémom uchytenia." ],
        values: { pieces: "1" } }
    ]
  }
].freeze

CATALOGUE.each do |entry|
  name_en, name_sk = entry[:name]
  category = Category.find_or_initialize_by(slug: name_en.parameterize)
  category.update!(name_en: name_en, name_sk: name_sk)

  parameters = entry[:parameters].each_with_index.to_h do |(key, (parameter_en, parameter_sk)), position|
    parameter = category.parameters.find_or_initialize_by(name_en: parameter_en)
    parameter.update!(name_sk: parameter_sk, position: position)
    [ key, parameter ]
  end

  entry[:products].each do |attributes|
    description_en, description_sk = attributes[:description]
    product = Product.find_or_initialize_by(brand: attributes[:brand], name: attributes[:name])
    # Stock is set only for new products, so re-running the seed does not
    # overwrite stock levels changed by orders.
    product.stock = attributes[:stock] if product.new_record?
    product.update!(
      category: category,
      price_cents: attributes[:price_cents],
      sale_price_cents: attributes[:sale_price_cents],
      description_en: description_en,
      description_sk: description_sk
    )

    attributes[:values].each do |key, value|
      product.product_parameters.find_or_initialize_by(category_parameter: parameters.fetch(key)).update!(value: value)
    end
  end
end

# Sample coupons: a percentage one, a fixed one that also works on sale items
# and an expired one. Existing coupons are left as they are.
[
  { code: "WELCOME10", kind: :percent, percent_off: 10 },
  { code: "MUSIC20", kind: :fixed, amount_off_cents: 2_000, applies_to_sale_items: true,
    valid_from: Date.new(2026, 1, 1), valid_until: Date.new(2027, 12, 31) },
  { code: "SUMMER2025", kind: :percent, percent_off: 15, valid_from: Date.new(2025, 6, 1), valid_until: Date.new(2025, 8, 31) }
].each do |attributes|
  Coupon.find_or_create_by!(code: attributes[:code]) { |coupon| coupon.assign_attributes(attributes) }
end

# Administrator account. Credentials come from the environment; the defaults
# are available only in local development and tests. The password of an
# existing administrator is never overwritten.
AdminUser.find_or_create_by!(email: ENV.fetch("ADMIN_EMAIL", "admin@example.com")) do |admin|
  admin.name = "Administrator"
  admin.password = ENV.fetch("ADMIN_PASSWORD") do
    Rails.env.local? ? "admin12345" : raise(KeyError, "ADMIN_PASSWORD must be set to create the administrator")
  end
end

# Demo customer for trying the shop out locally.
if Rails.env.local?
  Customer.find_or_create_by!(email: "customer@example.com") do |customer|
    customer.name = "Jana Nováková"
    customer.password = "customer12345"
  end
end

puts "Seeded #{Category.count} categories, #{CategoryParameter.count} parameters, #{Product.count} products, " \
     "#{Coupon.count} coupons, " \
     "#{Customer.count} customers and #{AdminUser.count} administrators."
