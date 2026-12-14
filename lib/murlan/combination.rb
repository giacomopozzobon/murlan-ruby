module Murlan
  # Combinazione giocata: riconosce tipo e valore di confronto, e dice se batte un'altra.
  #
  # Gerarchia: scala colore > bomba > giocate normali (singola, coppia, tris, scala).
  class Combination
    MIN_STRAIGHT_LENGTH = 5
    NORMAL_TYPES = %i[single pair triple straight].freeze
    SPECIAL_TYPES = %i[straight_flush bomb].freeze
    LABELS = {
      single: "singola",
      pair: "coppia",
      triple: "tris",
      straight: "scala",
      straight_flush: "scala colore",
      bomb: "bomba"
    }.freeze
    INVALID = [:invalid, nil].freeze

    attr_reader :cards, :type, :value

    def initialize(cards)
      @cards = cards.dup.freeze
      @type, @value = detect(@cards)
    end

    def valid? = type != :invalid
    def invalid? = !valid?
    def special? = SPECIAL_TYPES.include?(type)
    def normal? = NORMAL_TYPES.include?(type)
    def length = cards.size
    def label = LABELS.fetch(type)

    def beats?(other)
      return false if other.nil? || invalid? || other.invalid?

      if special? || other.special?
        return false unless special?
        return true if other.normal?
        return true if type == :straight_flush && other.type == :bomb
        return value > other.value if type == other.type

        return false
      end

      type == other.type &&
        (type != :straight || length == other.length) &&
        value > other.value
    end

    private

    def detect(list)
      return INVALID if list.empty?

      if list.all?(&:joker?)
        return list.size == 1 ? [:single, list.first.normal_value] : INVALID
      end
      return INVALID if list.any?(&:joker?)

      case list.size
      when 1 then [:single, list.first.normal_value]
      when 2 then same_rank?(list) ? [:pair, list.first.normal_value] : INVALID
      when 3 then same_rank?(list) ? [:triple, list.first.normal_value] : straight(list)
      when 4 then bomb?(list) ? [:bomb, list.first.normal_value] : straight(list)
      else straight(list)
      end
    end

    def bomb?(list)
      same_rank?(list) && list.map(&:suit).uniq.size == 4
    end

    def same_rank?(list)
      list.map(&:rank).uniq.size == 1
    end

    def straight(list)
      return INVALID if list.size < MIN_STRAIGHT_LENGTH

      top = straight_top(list, :high) || straight_top(list, :low)
      return INVALID if top.nil?

      flush = list.size == 5 && list.map(&:suit).uniq.size == 1
      [flush ? :straight_flush : :straight, top]
    end

    # Valore più alto della scala (in ordine :high), oppure nil se le carte non sono consecutive.
    def straight_top(list, mode)
      values = list.map { |card| card.straight_value(mode) }
      return nil if values.uniq.size != values.size
      # Valori distinti: sono consecutivi se e solo se lo span (max - min) è n - 1.
      return nil unless values.max - values.min == values.size - 1

      if mode == :low && list.any?(&:ace?)
        list.reject(&:ace?).map { |card| card.straight_value(:high) }.max
      else
        list.map { |card| card.straight_value(:high) }.max
      end
    end
  end
end
