module Murlan
  # Disegna il tavolo in Unicode per la CLI. Il giocatore umano è sempre in basso.
  class Board
    WIDTH = 68
    SIDE = 18
    CENTER = WIDTH - (SIDE * 2)
    CARD_BACK = "▪".freeze

    def initialize(game, human)
      @game = game
      @human = human
    end

    def render
      lines = [top_border]
      lines.concat(north_rows)
      lines << box("")
      lines.concat(middle_rows)
      lines << box("")
      lines.concat(south_rows)
      lines << bottom_border
      lines << ""
      lines << footer
      lines.join("\n")
    end

    private

    attr_reader :game, :human

    # Posti degli avversari in base al numero di giocatori (l'umano è sempre a sud).
    def seats
      others = game.players.reject { |player| player.equal?(human) }
      case others.size
      when 1 then { north: others[0] }
      when 2 then { west: others[0], east: others[1] }
      else { west: others[0], north: others[1], east: others[2] }
      end
    end

    def north_rows
      player = seats[:north]
      return Array.new(3) { box("") } if player.nil?

      [
        box(center(title(player))),
        box(center(backs(player, 14))),
        box(center(count_label(player)))
      ]
    end

    def middle_rows
      left = side_rows(seats[:west])
      right = side_rows(seats[:east])
      table = table_rows
      height = [left.size, right.size, table.size].max

      Array.new(height) do |i|
        box(pad(left[i] || "", SIDE) + pad_center(table[i] || "", CENTER) + pad(right[i] || "", SIDE))
      end
    end

    def south_rows
      rows = [box(center(title(human))), box(center(count_label(human)))]
      hand_lines.each { |line| rows << box(center(line)) }
      rows
    end

    def table_rows
      return empty_table_rows if game.table.nil?

      faces = game.table.cards.map { |card| "[#{face(card)}]" }.join(" ")
      ["da: #{game.table_leader.name}", faces, ""]
    end

    def empty_table_rows
      waiting = if game.current_player.equal?(human)
                  "gioca liberamente"
                else
                  "attende #{game.current_player.name}"
                end
      ["", "· tavolo vuoto ·", waiting]
    end

    def side_rows(player)
      return ["", "", ""] if player.nil?

      [
        pad_center(title(player), SIDE),
        pad_center(backs(player, 10), SIDE),
        pad_center(count_label(player), SIDE)
      ]
    end

    def hand_lines
      return ["(hai finito le carte)"] if human.finished?

      human.hand.each_with_index.each_slice(6).map do |slice|
        slice.map { |card, index| "#{index + 1}:[#{face(card)}]" }.join(" ")
      end
    end

    def footer
      "  Turno: #{game.current_player.name}   ·   1 4 7 · passa · suggerimento · storia · aiuto · esci"
    end

    def title(player)
      return "#{short_name(player)} ✓" if player.finished?

      marker = player.equal?(game.current_player) ? "◀" : ""
      "#{short_name(player)} #{marker}".strip
    end

    def count_label(player)
      player.card_count == 1 ? "1 carta" : "#{player.card_count} carte"
    end

    def backs(player, max)
      return "·" if player.finished?

      row = CARD_BACK * [player.card_count, max].min
      player.card_count > max ? "#{row}…" : row
    end

    def short_name(player)
      player.name.length > 12 ? "#{player.name[0, 11]}…" : player.name
    end

    def face(card)
      return "JN" if card.black_joker?
      return "JR" if card.red_joker?

      card.to_s
    end

    def top_border = "┌#{'─' * WIDTH}┐"
    def bottom_border = "└#{'─' * WIDTH}┘"
    def box(content) = "│#{pad(content, WIDTH)}│"
    def center(text) = pad_center(text, WIDTH)

    def pad(text, width)
      text = text.to_s
      return text[0, width] if text.length >= width

      text + (" " * (width - text.length))
    end

    def pad_center(text, width)
      text = text.to_s
      return text[0, width] if text.length >= width

      left = (width - text.length) / 2
      (" " * left) + text + (" " * (width - text.length - left))
    end
  end
end
