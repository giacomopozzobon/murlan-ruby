require_relative "deck"
require_relative "player"
require_relative "combination"
require_relative "move_generator"
require_relative "player_view"

module Murlan
  # Una mano di Murlan: distribuzione, turni, giri, passaggi e classifica.
  #
  # Ogni azione (+play!+ / +pass!+) restituisce un evento (Hash) che la CLI traduce in testo.
  class Game
    MIN_PLAYERS = 2
    MAX_PLAYERS = 4
    THREE_OF_SPADES = Card.new(:"3", :spades).freeze

    class IllegalMove < StandardError; end

    attr_reader :players, :ranking, :history, :log, :round

    # Crea una mano mescolata e distribuita; inizia chi ha il 3♠.
    def self.start(names, random: Random.new)
      players = names.map { |name| Player.new(name) }
      hands = Deck.new.shuffle!(random: random).deal(players.size, start_index: random.rand(players.size))
      players.zip(hands) { |player, hand| player.receive(hand) }
      new(players)
    end

    # +players+: giocatori già con la mano. +starter+: indice di chi apre (default: chi ha il 3♠).
    def initialize(players, starter: nil)
      unless (MIN_PLAYERS..MAX_PLAYERS).cover?(players.size)
        raise ArgumentError, "Servono da #{MIN_PLAYERS} a #{MAX_PLAYERS} giocatori"
      end

      @players = players
      @opening = players.any? { |player| player.holds?(THREE_OF_SPADES) }
      @current = starter || players.index { |player| player.holds?(THREE_OF_SPADES) } || 0
      @leader = @current
      @table = nil
      @passes = 0
      @ranking = []
      @history = []
      @log = []
      @round = 1
    end

    def current_player = players[@current]
    def table = @table
    def table_leader = players[@leader]
    def active_players = players.reject(&:finished?)
    def finished? = active_players.size <= 1

    # Motivo per cui la giocata non è valida per il giocatore di turno, oppure nil se è valida.
    def illegal_reason(cards)
      return "La partita è finita." if finished?
      return "Non possiedi tutte queste carte." unless current_player.owns?(cards)

      combination = Combination.new(cards)
      return "Queste carte non formano una combinazione valida." unless combination.valid?
      return "La prima giocata deve includere il 3♠." if @opening && !cards.include?(THREE_OF_SPADES)
      return nil if @table.nil?
      return nil if combination.beats?(@table)

      "Questa combinazione non può battere quella sul tavolo."
    end

    # Tutte le giocate legali per il giocatore di turno.
    def legal_plays
      return [] if finished?

      # MoveGenerator.legal già garantisce mano posseduta, combinazione valida e che batta il tavolo:
      # resta solo la regola di apertura (il 3♠ nella prima giocata).
      plays = MoveGenerator.legal(current_player.hand, @table)
      return plays unless @opening

      plays.select { |cards| cards.include?(THREE_OF_SPADES) }
    end

    def play!(cards)
      reason = illegal_reason(cards)
      raise IllegalMove, reason if reason

      player = current_player
      combination = Combination.new(cards)
      player.remove!(cards)
      @history.concat(combination.cards)
      @log << { round: @round, player: player.name, cards: combination.cards }
      @table = combination
      @leader = @current
      @passes = 0
      @opening = false

      event = { kind: :play, player: player, combination: combination }
      if player.finished?
        @ranking << player
        event[:place] = @ranking.size
      end
      advance_or_finish!(event)
    end

    def pass!
      raise IllegalMove, "La partita è finita." if finished?
      raise IllegalMove, "Non puoi passare: il tavolo è vuoto, devi giocare qualcosa." if @table.nil?

      player = current_player
      @log << { round: @round, player: player.name, cards: [] }
      @passes += 1

      event = { kind: :pass, player: player }
      if round_complete?
        event.merge!(end_round!)
      else
        @current = next_active_index(@current)
      end
      event
    end

    # Vista lecita per +player+: mano, tavolo, avversari e carte già giocate.
    def view_for(player)
      opponents = players.reject { |other| other.equal?(player) }.map do |other|
        PlayerView::Opponent.new(name: other.name, card_count: other.card_count, finished: other.finished?)
      end

      PlayerView.new(hand: player.hand, table: @table, opponents: opponents, cards_seen: @history)
    end

    private

    def advance_or_finish!(event)
      if finished?
        remaining = active_players.first
        @ranking << remaining if remaining
        event[:hand_over] = true
      else
        @current = next_active_index(@current)
      end
      event
    end

    # Il giro finisce quando tutti gli altri giocatori attivi hanno passato
    # (se chi ha aperto il giro ha già finito le carte, devono passare tutti gli attivi).
    def round_complete?
      return false if @table.nil?

      needed = players[@leader].finished? ? active_players.size : active_players.size - 1
      @passes >= needed
    end

    def end_round!
      winner = players[@leader]
      starter = winner.finished? ? next_active_index(@leader) : @leader

      @table = nil
      @passes = 0
      @leader = starter
      @current = starter
      @round += 1
      { round_winner: winner, next_player: players[starter] }
    end

    def next_active_index(from)
      size = players.size
      (1..size).each do |offset|
        index = (from + offset) % size
        return index unless players[index].finished?
      end
      raise "Nessun giocatore attivo"
    end
  end
end
