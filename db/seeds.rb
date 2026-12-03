# Sample catalogue. Idempotent, so it is safe to run repeatedly (bin/rails db:seed).
[
  { name: "Ceramic Mug", description: "Hand-glazed 350 ml mug.", price_cents: 1290, stock: 25 },
  { name: "Cotton Tote Bag", description: "Sturdy bag made of organic cotton.", price_cents: 890, stock: 40 },
  { name: "Enamel Pin Set", description: "Set of three enamel pins.", price_cents: 650, stock: 3 },
  { name: "Linen Notebook", description: "A5 dotted notebook with a linen cover.", price_cents: 1450, stock: 12 },
  { name: "Merino Beanie", description: "Warm beanie made of merino wool.", price_cents: 2490, stock: 0 },
  { name: "Steel Water Bottle", description: "Insulated 750 ml bottle.", price_cents: 2190, stock: 8 }
].each do |attributes|
  Product.find_or_create_by!(name: attributes[:name]) do |product|
    product.assign_attributes(attributes)
  end
end
