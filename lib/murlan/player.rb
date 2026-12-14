module Murlan
  # Giocatore con la sua mano. L'identità è l'oggetto stesso (usare +equal?+ per confrontarli).
  class Player
    attr_reader :name, :hand

    def initialize(name)
      name = name.to_s.strip
      raise ArgumentError, "Il nome non può essere vuoto" if name.empty?

      @name = name
      @hand = []
    end

    def receive(cards)
      @hand = (@hand + cards).sort
      self
    end

    def holds?(card) = @hand.include?(card)
    def card_count = @hand.size
    def finished? = @hand.empty?

    # Vero se la mano contiene davvero tutte le carte (contando le ripetizioni).
    def owns?(cards)
      available = @hand.dup
      cards.all? do |card|
        index = available.index(card)
        index && available.delete_at(index)
      end
    end

    def remove!(cards)
      raise ArgumentError, "Carte non presenti in mano" unless owns?(cards)

      cards.each { |card| @hand.delete_at(@hand.index(card)) }
      self
    end

    def to_s = name
  end
end
