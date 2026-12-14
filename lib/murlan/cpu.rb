require_relative "strategy"

module Murlan
  # CPU esperta: sceglie la mossa del suo turno con la strategia, senza vedere le carte altrui.
  class Cpu
    attr_reader :player

    def initialize(player, strategy: Strategy.new)
      @player = player
      @strategy = strategy
    end

    # Restituisce le carte da giocare, oppure nil per passare.
    def choose(game)
      raise ArgumentError, "Non è il turno di #{player.name}" unless game.current_player.equal?(player)

      plays = game.legal_plays
      table = game.table
      raise "Nessuna mossa legale per #{player.name}" if plays.empty? && table.nil?
      return nil if plays.empty?

      @strategy.pick(plays, game.view_for(player), pass_allowed: !table.nil?)
    end
  end
end
