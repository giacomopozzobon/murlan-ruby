require_relative "deck"

module Murlan
  # Ciò che un giocatore può sapere: la sua mano, il tavolo, il numero di carte degli avversari
  # e le carte già giocate. Le CPU ragionano solo su questa vista.
  class PlayerView
    FULL_DECK = Deck.new.cards.freeze
    Opponent = Struct.new(:name, :card_count, :finished, keyword_init: true)

    attr_reader :hand, :table, :opponents, :cards_seen

    def initialize(hand:, table:, opponents:, cards_seen:)
      @hand = hand.dup.freeze
      @table = table
      @opponents = opponents.freeze
      @cards_seen = cards_seen.dup.freeze
    end

    def table_empty? = table.nil?
    def my_card_count = hand.size
    def active_opponents = opponents.reject(&:finished)

    def all_active_opponents_have_at_most?(count)
      active_opponents.all? { |opponent| opponent.card_count <= count }
    end

    def known_cards = hand + cards_seen
    def red_joker_accounted? = known_cards.any?(&:red_joker?)
    def black_joker_accounted? = known_cards.any?(&:black_joker?)
    def both_jokers_accounted? = red_joker_accounted? && black_joker_accounted?
    def all_twos_accounted? = known_cards.count { |card| card.rank == :"2" } >= 4

    # Carte ancora nelle mani altrui: l'insieme, senza sapere chi le ha. Calcolato una volta per vista.
    def unknown_cards
      @unknown_cards ||= begin
        pool = FULL_DECK.dup
        known_cards.each do |card|
          index = pool.index(card)
          raise "Carta assente dal mazzo completo: #{card}" if index.nil?

          pool.delete_at(index)
        end
        pool.freeze
      end
    end
  end
end
