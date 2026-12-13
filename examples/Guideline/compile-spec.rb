require "psych"
require "json"

# Preserve scalar spellings. YAML 1.1 otherwise interprets English labels like "Yes" as booleans.
def read_node(node)
  case node
  when Psych::Nodes::Mapping
    node.children.each_slice(2).to_h { |key, value| [key.value, read_node(value)] }
  when Psych::Nodes::Sequence
    node.children.map { |value| read_node(value) }
  when Psych::Nodes::Scalar
    node.value
  end
end

def validate_copy(copy, languages, field)
  unless copy.keys.sort == languages.sort && copy.values.all? { |text| text.is_a?(String) && !text.empty? }
    abort "Invalid localizations for #{field}: expected #{languages.join(', ')}"
  end
end

spec = read_node(Psych.parse_file(ARGV.fetch(0)).root)
languages = spec.fetch("languages")
components = spec.fetch("components")
components.each do |family, component|
  validate_copy(component.fetch("purpose"), languages, "#{family}.purpose")
  component.fetch("cards").each do |card|
    id = "#{family}.#{card.fetch('id')}"
    %w[title description].each { |key| validate_copy(card.fetch(key), languages, "#{id}.#{key}") }
    validate_copy(card["group"], languages, "#{id}.group") if card.key?("group")
    card.fetch("options", []).each do |option|
      field = "#{id}.#{option.fetch('key')}"
      validate_copy(option.fetch("title"), languages, field)
      option["values"] = option.fetch("values").map do |value|
        choice = value.is_a?(Hash) ? value : { "value" => value, "label" => languages.to_h { |lang| [lang, value] } }
        validate_copy(choice.fetch("label"), languages, "#{field}.#{choice.fetch('value')}")
        choice
      end
      unless option["values"].any? { |value| value.fetch("value") == option.fetch("default") }
        abort "Unknown default in #{field}"
      end
    end
  end
end
File.write(ARGV.fetch(1), JSON.generate(components))
