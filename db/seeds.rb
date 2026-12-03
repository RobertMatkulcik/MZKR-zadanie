# Catalogue of a music store: categories and their products.
#
# The seed is idempotent - records are matched by a natural key (category slug,
# product brand + name) and updated in place, so it can be run repeatedly
# (bin/rails db:seed) without creating duplicates.

CATALOGUE = {
  "Electric Guitars" => [
    { brand: "Yamaha", name: "Pacifica 112V", price_cents: 27_900, stock: 8,
      description: "Versatile electric guitar with an alder body and HSS pickup configuration." },
    { brand: "Epiphone", name: "Les Paul Standard 50s", price_cents: 59_900, stock: 4,
      description: "Mahogany body with a maple top and two humbuckers for a warm, thick tone." },
    { brand: "Squier", name: "Classic Vibe 60s Stratocaster", price_cents: 42_900, stock: 6,
      description: "Vintage-inspired guitar with three single-coil pickups and tremolo bridge." },
    { brand: "Ibanez", name: "RG421", price_cents: 34_900, stock: 0,
      description: "Fast, thin neck and two humbuckers aimed at rock and metal players." }
  ],
  "Acoustic Guitars" => [
    { brand: "Yamaha", name: "F310", price_cents: 13_900, stock: 15,
      description: "Popular dreadnought for beginners with a spruce top." },
    { brand: "Fender", name: "CD-60S", price_cents: 19_900, stock: 9,
      description: "Dreadnought with a solid spruce top and easy-to-play neck." },
    { brand: "Cort", name: "AD810", price_cents: 12_900, stock: 12,
      description: "Affordable acoustic guitar with a balanced, open sound." },
    { brand: "Yamaha", name: "C40", price_cents: 11_900, stock: 20,
      description: "Full-size classical guitar with nylon strings." }
  ],
  "Bass Guitars" => [
    { brand: "Squier", name: "Affinity Precision Bass PJ", price_cents: 27_900, stock: 5,
      description: "Four-string bass with a split-coil and a single-coil pickup." },
    { brand: "Ibanez", name: "GSR200", price_cents: 23_900, stock: 7,
      description: "Lightweight bass with a slim neck and active bass boost." },
    { brand: "Yamaha", name: "TRBX304", price_cents: 37_900, stock: 3,
      description: "Active four-string bass with a five-way performance EQ switch." }
  ],
  "Keyboards & Pianos" => [
    { brand: "Yamaha", name: "P-45", price_cents: 39_900, stock: 6,
      description: "Compact digital piano with 88 weighted keys." },
    { brand: "Casio", name: "CT-S300", price_cents: 16_900, stock: 10,
      description: "Portable keyboard with 61 touch-sensitive keys and 400 tones." },
    { brand: "Roland", name: "FP-30X", price_cents: 69_900, stock: 2,
      description: "Digital piano with a hammer-action keyboard and Bluetooth." },
    { brand: "Arturia", name: "MiniLab 3", price_cents: 9_900, stock: 14,
      description: "25-key MIDI controller with pads, knobs and faders." }
  ],
  "Drums & Percussion" => [
    { brand: "Roland", name: "TD-07DMK", price_cents: 79_900, stock: 2,
      description: "Electronic drum kit with mesh heads for quiet practice." },
    { brand: "Pearl", name: "Roadshow 22", price_cents: 64_900, stock: 1,
      description: "Complete five-piece acoustic drum set including hardware and cymbals." },
    { brand: "Meinl", name: "Headliner Cajon", price_cents: 10_900, stock: 11,
      description: "Cajon with adjustable snare wires and a punchy bass tone." },
    { brand: "Vic Firth", name: "American Classic 5A", price_cents: 1_290, stock: 60,
      description: "Pair of hickory drumsticks with a wooden tip." }
  ],
  "Studio & Recording" => [
    { brand: "Focusrite", name: "Scarlett 2i2 4th Gen", price_cents: 18_900, stock: 9,
      description: "USB audio interface with two inputs and two outputs." },
    { brand: "Shure", name: "SM58", price_cents: 10_900, stock: 18,
      description: "Dynamic vocal microphone, a stage standard for decades." },
    { brand: "Audio-Technica", name: "ATH-M50x", price_cents: 14_900, stock: 7,
      description: "Closed-back studio headphones with detailed sound." },
    { brand: "PreSonus", name: "Eris 3.5", price_cents: 11_900, stock: 0,
      description: "Pair of compact active studio monitors." }
  ],
  "Accessories" => [
    { brand: "Ernie Ball", name: "Regular Slinky 10-46", price_cents: 790, stock: 120,
      description: "Set of nickel-wound strings for electric guitar." },
    { brand: "D'Addario", name: "EJ16 Phosphor Bronze", price_cents: 990, stock: 80,
      description: "Set of light-gauge strings for acoustic guitar." },
    { brand: "Boss", name: "TU-3 Chromatic Tuner", price_cents: 9_900, stock: 13,
      description: "Pedal tuner with a bright LED meter." },
    { brand: "Dunlop", name: "Tortex Standard 0.73 (12 pcs)", price_cents: 690, stock: 200,
      description: "Pack of twelve guitar picks." },
    { brand: "Hercules", name: "GS414B Plus", price_cents: 3_990, stock: 25,
      description: "Guitar stand with an auto-grip locking system." }
  ]
}.freeze

CATALOGUE.each do |category_name, products|
  category = Category.find_or_initialize_by(slug: category_name.parameterize)
  category.update!(name: category_name)

  products.each do |attributes|
    product = Product.find_or_initialize_by(brand: attributes[:brand], name: attributes[:name])
    # Stock is set only for new products, so re-running the seed does not
    # overwrite stock levels changed by orders.
    product.stock = attributes[:stock] if product.new_record?
    product.update!(attributes.except(:stock).merge(category: category))
  end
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

puts "Seeded #{Category.count} categories, #{Product.count} products, #{Customer.count} customers and #{AdminUser.count} administrators."
