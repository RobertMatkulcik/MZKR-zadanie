# Texts translated into the languages of the storefront, stored in one column
# per language (name_en, name_sk, ...).
#
#   translates :name
#
# defines a +name+ reader returning the text in the current language, falling
# back to the default language when the translation is missing.
module Translatable
  extend ActiveSupport::Concern

  class_methods do
    def translates(*attributes)
      attributes.each do |attribute|
        define_method(attribute) do
          self[:"#{attribute}_#{I18n.locale}"].presence || self[:"#{attribute}_#{I18n.default_locale}"]
        end
      end
    end

    # Column holding the attribute in the current language, for ordering.
    def translated_column(attribute)
      arel_table[:"#{attribute}_#{I18n.locale}"]
    end
  end
end
