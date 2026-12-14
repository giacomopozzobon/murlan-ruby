module Murlan
  # Carta del mazzo da 54: 52 standard + jolly nero + jolly rosso.
  class Card
    include Comparable

    SUITS = %i[spades hearts diamonds clubs].freeze
    RANKS = %i[3 4 5 6 7 8 9 10 J Q K A 2].freeze

    # Ordine nelle giocate normali: 3 < 4 < ... < A < 2 < jolly nero < jolly rosso
    NORMAL_ORDER = (RANKS + %i[black_joker red_joker]).freeze

    # Scale con asso basso (A-2-3...) e con asso alto (...Q-K-A)
    LOW_STRAIGHT_ORDER = %i[A 2 3 4 5 6 7 8 9 10 J Q K].freeze
    HIGH_STRAIGHT_ORDER = %i[2 3 4 5 6 7 8 9 10 J Q K A].freeze

    SUIT_SYMBOLS = { spades: "♠", hearts: "♥", diamonds: "♦", clubs: "♣" }.freeze

    attr_reader :rank, :suit

    class << self
      def black_joker = new(:black_joker)
      def red_joker = new(:red_joker)
    end

    def initialize(rank, suit = nil)
      @rank = rank.to_sym
      @suit = suit&.to_sym

      if joker?
        raise ArgumentError, "I jolly non hanno seme" unless @suit.nil?
      else
        raise ArgumentError, "Rank non valido: #{@rank}" unless RANKS.include?(@rank)
        raise ArgumentError, "Seme non valido: #{@suit}" unless SUITS.include?(@suit)
      end

      freeze
    end

    def ==(other)
      other.is_a?(Card) && rank == other.rank && suit == other.suit
    end
    alias eql? ==

    def hash
      [rank, suit].hash
    end

    def <=>(other)
      return nil unless other.is_a?(Card)

      [normal_value, suit.to_s] <=> [other.normal_value, other.suit.to_s]
    end

    def ace? = rank == :A
    def black_joker? = rank == :black_joker
    def red_joker? = rank == :red_joker
    def joker? = black_joker? || red_joker?

    def normal_value = NORMAL_ORDER.index(rank)

    # mode: :low (asso in basso) oppure :high (asso dopo il K). Nil per i jolly.
    def straight_value(mode)
      return nil if joker?

      order = mode == :high ? HIGH_STRAIGHT_ORDER : LOW_STRAIGHT_ORDER
      order.index(rank)
    end

    def to_s
      return "Jolly nero" if black_joker?
      return "Jolly rosso" if red_joker?

      "#{rank}#{SUIT_SYMBOLS.fetch(suit)}"
    end
    alias inspect to_s
  end
end
