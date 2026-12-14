require_relative "combination"
require_relative "card"

module Murlan
  # Giocate possibili da una mano, eventualmente filtrate su una combinazione sul tavolo.
  module MoveGenerator
    module_function

    # Tutte le giocate formabili con la mano (singole, coppie, tris, bombe, scale).
    def all(hand)
      plays = hand.map { |card| [card] }

      rank_groups(hand).each do |group|
        (2..[group.size, 3].min).each { |size| plays.concat(group.combination(size).to_a) }
        plays << group if group.size == 4
      end

      plays + straights(hand)
    end

    # Giocate legali per battere +table+ (nil = tavolo vuoto: qualsiasi giocata valida).
    # Le giocate generate da +all+ sono già valide (vedi test), quindi non serve riconvalidarle.
    def legal(hand, table)
      plays = all(hand)
      return plays if table.nil?

      plays.select do |cards|
        # Una giocata di 1–3 carte batte il tavolo solo con la stessa lunghezza (stesso tipo);
        # le giocate più corte di 4 non possono essere speciali (bomba = 4, scala colore >= 5).
        next false if cards.size < 4 && cards.size != table.length

        Combination.new(cards).beats?(table)
      end
    end

    def rank_groups(hand)
      hand.reject(&:joker?).group_by(&:rank).values
    end

    # Ogni scala compare una sola volta. Le due modalità si sovrappongono così:
    # - la modalità :low senza asso coincide con la :high (stessi valori consecutivi), quindi si salta;
    # - la finestra :low A…K (13 valori) coincide con la :high 2…A, quindi si salta;
    # resta solo la modalità :low con asso (asso basso), che :high non produce mai.
    def straights(hand)
      found = []

      %i[high low].each do |mode|
        by_value = hand.reject(&:joker?).group_by { |card| card.straight_value(mode) }

        runs(by_value.keys.sort).each do |run|
          (Combination::MIN_STRAIGHT_LENGTH..run.size).each do |length|
            run.each_cons(length) do |window|
              next if mode == :low && (window.first != ACE_LOW || length == ALL_VALUES)

              options = window.map { |value| by_value.fetch(value) }
              found.concat(options.first.product(*options.drop(1)))
            end
          end
        end
      end

      found
    end

    ACE_LOW = Card::LOW_STRAIGHT_ORDER.index(:A)
    ALL_VALUES = Card::LOW_STRAIGHT_ORDER.size

    # Sequenze di valori consecutivi di lunghezza minima una scala.
    def runs(values)
      result = []
      current = []

      values.each do |value|
        if current.empty? || value == current.last + 1
          current << value
        else
          result << current if current.size >= Combination::MIN_STRAIGHT_LENGTH
          current = [value]
        end
      end

      result << current if current.size >= Combination::MIN_STRAIGHT_LENGTH
      result
    end
  end
end
