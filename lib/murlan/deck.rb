require_relative "card"

module Murlan
  # Mazzo da 54 carte: 52 standard + jolly nero + jolly rosso.
  class Deck
    attr_reader :cards

    def initialize
      standard = Card::SUITS.flat_map { |suit| Card::RANKS.map { |rank| Card.new(rank, suit) } }
      @cards = standard + [Card.black_joker, Card.red_joker]
    end

    def shuffle!(random:)
      @cards.shuffle!(random: random)
      self
    end

    # Distribuisce tutte le carte a +count+ giocatori, una alla volta, partendo da +start_index+.
    def deal(count, start_index: 0)
      hands = Array.new(count) { [] }
      @cards.each_with_index { |card, i| hands[(start_index + i) % count] << card }
      hands
    end
  end
end
