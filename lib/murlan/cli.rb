require "stringio"
require_relative "game"
require_relative "cpu"
require_relative "strategy"
require_relative "board"
require_relative "narrator"

module Murlan
  # Interfaccia a riga di comando: tu contro 1–3 CPU esperte, una mano.
  class Cli
    PAUSE_BETWEEN_CPU_MOVES = 0.35
    DEFAULT_PLAYERS = 4

    def initialize(input: $stdin, output: $stdout, random: Random.new, clear_screen: nil,
                   pause: PAUSE_BETWEEN_CPU_MOVES)
      @input = input
      @output = output
      @random = random
      @clear_screen = clear_screen.nil? ? interactive? : clear_screen
      @pause = pause
      @strategy = Strategy.new
      @message = nil
    end

    def run
      say "MURLAN — tavolo CLI"
      say ""

      name = ask("Come ti chiami?", default: "Tu").strip
      name = "Tu" if name.empty?
      show_nevi_dedication if name.casecmp?("nevi")

      count = ask_player_count
      names = [name] + (1...count).map { |i| "CPU #{i}" }
      @game = Game.start(names, random: @random)
      @human = @game.players.first
      @message = "#{count} giocatori. Inizia #{@game.current_player.name}. " \
                 "La prima giocata deve includere il 3♠. Digita 'aiuto' per i comandi."

      play_loop
      show_board
      show_ranking
    end

    private

    def play_loop
      until @game.finished?
        if @game.current_player.equal?(@human)
          human_turn
        else
          cpu_turn
        end
      end
    end

    def cpu_turn
      sleep(@pause) if @pause.positive?

      cards = Cpu.new(@game.current_player, strategy: @strategy).choose(@game)
      narrate(cards.nil? ? @game.pass! : @game.play!(cards))
    end

    def human_turn
      show_board

      loop do
        tokens = ask("#{@human.name}>").split
        next if tokens.empty?

        case tokens.first.downcase
        when "aiuto", "help", "h", "?" then show_help
        when "storia", "history", "log" then show_log
        when "s", "suggerimento", "suggest", "hint" then show_suggestion
        when "passa", "pass", "p" then return if human_pass
        when "esci", "quit", "q", "exit"
          say("Partita interrotta.")
          exit 0
        else
          if tokens.all? { |token| token.match?(/\A\d+\z/) }
            return if play_by_index(tokens)
          else
            @message = "Comando non riconosciuto. Digita 'aiuto'."
            show_board
          end
        end
      end
    end

    def human_pass
      if @game.table.nil?
        @message = "Non puoi passare: il tavolo è vuoto, devi giocare qualcosa."
        show_board
        return false
      end

      narrate(@game.pass!)
      true
    end

    # +tokens+: numeri di posizione in mano (1-based), es. ["1", "4", "5"].
    def play_by_index(tokens)
      hand = @human.hand
      indices = tokens.map(&:to_i)

      if indices.any? { |index| index < 1 || index > hand.size }
        return reject("Indici fuori intervallo (1–#{hand.size}).")
      end

      cards = indices.map { |index| hand[index - 1] }
      return reject("Hai selezionato la stessa carta più di una volta.") unless cards.uniq.size == cards.size

      reason = @game.illegal_reason(cards)
      return reject(reason) if reason

      narrate(@game.play!(cards))
      true
    end

    def reject(message)
      @message = message
      show_board
      false
    end

    def show_suggestion
      @message = if @game.current_player.equal?(@human)
                   suggestion_text
                 else
                   "I suggerimenti sono disponibili solo nel tuo turno."
                 end
      show_board
    end

    def suggestion_text
      plays = @game.legal_plays
      table = @game.table
      return "Nessun suggerimento: non hai mosse legali." if plays.empty? && table.nil?
      return "Consiglio: passa." if plays.empty?

      cards = @strategy.pick(plays, @game.view_for(@human), pass_allowed: !table.nil?)
      return "Consiglio: passa (conserva il pezzo forte)." if cards.nil?

      positions = cards.map { |card| @human.hand.index(card) + 1 }.sort.join(" ")
      "Consiglio: gioca #{Combination.new(cards).label} — #{cards.map(&:to_s).join(' ')} (digita #{positions})"
    end

    def show_help
      @message = ["1 4 7 = gioca", "passa", "s = suggerimento", "storia", "aiuto / esci"].join(" · ")
      show_board
    end

    def show_log
      clear_screen if @clear_screen
      say "=== Storico mosse ==="
      say ""
      say log_lines
      say ""
      ask("Invio per tornare al tavolo")
      show_board
    end

    def log_lines
      return "(nessuna mossa ancora)" if @game.log.empty?

      @game.log.group_by { |entry| entry[:round] }.flat_map do |round, entries|
        ["Giro #{round}"] + entries.map { |entry| "  #{format_log_entry(entry)}" } + [""]
      end.join("\n").rstrip
    end

    def format_log_entry(entry)
      return "#{entry[:player]}: passa" if entry[:cards].empty?

      "#{entry[:player]}: #{entry[:cards].map(&:to_s).join(' ')}"
    end

    def show_ranking
      say "Classifica:"
      @game.ranking.each_with_index { |player, index| say "  #{index + 1}. #{player.name}" }
      say ""
      say "Grazie per aver giocato!"
    end

    def show_board
      clear_screen if @clear_screen
      say Board.new(@game, @human).render
      say "  › #{@message}" if @message
      say ""
    end

    def narrate(event)
      @message = Narrator.call(event)
      show_board
    end

    def ask_player_count
      loop do
        raw = ask("Giocatori a tavolo (#{Game::MIN_PLAYERS}-#{Game::MAX_PLAYERS})", default: DEFAULT_PLAYERS.to_s)
        count = Integer(raw, exception: false)
        return count if count && count.between?(Game::MIN_PLAYERS, Game::MAX_PLAYERS)

        say "Scegli 2, 3 o 4."
      end
    end

    def ask(prompt, default: nil)
      suffix = default ? " [#{default}]" : ""
      @output.print("#{prompt}#{suffix} ")
      @output.flush

      line = @input.gets
      exit 0 if line.nil?

      line = line.chomp
      line.empty? && !default.nil? ? default : line
    end

    def clear_screen
      # H = cursore in alto; 2J = pulisci schermo; 3J = pulisci scrollback (iTerm2/macOS)
      @output.print("\e[H\e[2J\e[3J")
      @output.flush
    end

    def interactive?
      @input.respond_to?(:tty?) && @input.tty? && @output.respond_to?(:tty?) && @output.tty?
    end

    def say(message)
      @output.puts(message)
    end

    def show_nevi_dedication
      say ""
      say "  ♥ " * 12
      say "  ♥                                             ♥"
      say "  ♥     Vai amorino!!                           ♥"
      say "  ♥     Il tuo amorino fa il tifo per te. <3    ♥"
      say "  ♥                                             ♥"
      say "  ♥ " * 12
      say ""
    end
  end
end
