module Murlan
  # Traduce l'evento di una mossa (da +Game#play!+ / +Game#pass!+) in una frase per la CLI.
  module Narrator
    module_function

    def call(event)
      name = event[:player].name
      parts = []

      if event[:kind] == :pass
        parts << "#{name} passa."
      else
        combo = event[:combination]
        parts << "#{name} gioca #{combo.label}: #{combo.cards.map(&:to_s).join(' ')}."
      end

      parts << "#{name} ha finito (#{event[:place]}° posto)!" if event[:place]
      parts << "Fine giro — riparte #{event[:next_player].name}." if event[:round_winner]
      parts << "Mano terminata." if event[:hand_over]
      parts.join("  ")
    end
  end
end
