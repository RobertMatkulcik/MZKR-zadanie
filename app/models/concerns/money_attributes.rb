# Money entered in forms as a decimal string ("279.90", "279,9") and stored
# as an integer number of cents.
#
#   money_attribute :price                       # price <-> price_cents
#   money_attribute :sale_price, allow_blank: true
#
# A value that is not a valid amount leaves the stored cents untouched and
# makes the record invalid; the form shows the text exactly as it was typed.
module MoneyAttributes
  extend ActiveSupport::Concern

  FORMAT = /\A\d{1,7}(\.\d{1,2})?\z/

  class_methods do
    def money_attribute(name, column: :"#{name}_cents", allow_blank: false)
      define_method(name) do
        next money_inputs[name] if money_inputs.key?(name)

        cents = self[column]
        format("%.2f", cents / 100.0) if cents
      end

      define_method(:"#{name}=") do |value|
        text = value.to_s.strip
        normalized = text.tr(",", ".")
        money_inputs[name] = text

        if text.empty? && allow_blank
          self[column] = nil
        elsif normalized.match?(FORMAT)
          self[column] = (BigDecimal(normalized) * 100).to_i
        end
      end

      validate do
        text = money_inputs[name]
        next if text.nil? || (text.empty? && allow_blank)

        errors.add(name, :invalid) unless text.tr(",", ".").match?(FORMAT)
      end
    end
  end

  private
    def money_inputs
      @money_inputs ||= {}
    end
end
