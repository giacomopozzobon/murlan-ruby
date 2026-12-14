require_relative "combination"
require_relative "move_generator"

module Murlan
  # Euristiche della CPU esperta. Sceglie una giocata tra quelle legali, oppure nil (= passa).
  # Lavora solo sulla PlayerView: non conosce le carte in mano agli avversari.
  class Strategy
    def pick(plays, view, pass_allowed: false)
      return nil if plays.empty?

      _best_score, best = plays.map { |cards| [score(cards, view), cards] }.max_by(&:first)
      return nil if pass_allowed && prefer_pass?(best, view)

      best
    end

    def score(cards, view)
      combo = Combination.new(cards)
      [
        base_economy(combo),
        cards_dumped_bonus(cards, view),
        conserve_specials(combo, view),
        endgame_control_then_orphan(cards, combo, view),
        safe_control_lead(cards, combo, view),
        dynamic_ceiling_value(cards, combo, view),
        long_straight_bonus(combo, view),
        conserve_power_sets(cards, combo, view),
        structure_break_penalty(cards, combo, view),
        fragile_black_joker_penalty(cards, combo, view),
        control_then_clear_bonus(cards, combo, view),
        pair_vs_short_hands(combo, view),
        pressing_bonus(combo, view)
      ].sum
    end

    private

    def base_economy(combo)
      special = combo.special? ? -40.0 : 0.0
      type_penalty = case combo.type
                     when :bomb then -25.0
                     when :straight_flush then -20.0
                     else 0.0
                     end
      value_penalty = -(combo.value || 0) * 0.5
      size_penalty = -(combo.length * 0.05)
      special + type_penalty + value_penalty + size_penalty
    end

    def cards_dumped_bonus(cards, view)
      return 0.0 unless view.table_empty?

      bonus = cards.size * 1.5
      bonus += 80.0 if view.my_card_count == cards.size
      bonus
    end

    def ceiling_burn?(cards)
      combo = Combination.new(cards)
      return true if combo.special?
      return true if combo.type == :single && cards.first.joker?
      # Coppia/tris di 2: capitale di controllo. Il singolo 2 resta giocabile.
      return true if %i[pair triple].include?(combo.type) && cards.first.rank == :"2"

      false
    end

    def conserve_power_sets(cards, combo, view)
      return 0.0 unless %i[pair triple].include?(combo.type)
      return 0.0 if cards.size >= view.my_card_count

      rank = combo.cards.first.rank

      if rank == :"2"
        penalty = combo.type == :triple ? -60.0 : -38.0
        penalty -= 18.0 unless view.both_jokers_accounted?
        penalty -= 12.0 if view.table_empty? && view.my_card_count > 4
        return penalty
      end

      if rank == :A && !(view.both_jokers_accounted? && view.all_twos_accounted?)
        return combo.type == :triple ? -28.0 : -16.0
      end

      0.0
    end

    def conserve_specials(combo, view)
      return 0.0 unless view.table_empty?

      penalty = 0.0
      penalty -= 15.0 if combo.type == :bomb
      penalty -= 12.0 if combo.type == :straight_flush
      penalty -= 10.0 if combo.type == :single && combo.cards.first.joker?
      penalty
    end

    def control_then_clear_bonus(cards, combo, view)
      return 0.0 unless view.table_empty?
      return 0.0 unless combo.type == :single
      return 0.0 unless unbeatable_single?(cards.first, view)

      remaining = hand_without(view.hand, cards)
      return 0.0 if remaining.empty?
      return 0.0 unless only_complete_sets?(remaining)

      55.0
    end

    def dynamic_ceiling_value(cards, combo, view)
      return 0.0 unless combo.type == :single

      card = cards.first
      if view.table_empty? && unbeatable_single?(card, view) && view.my_card_count > 5
        return -8.0
      end
      if !view.table_empty? && card.rank == :"2" && view.both_jokers_accounted?
        return 3.0
      end
      if !view.table_empty? && card.rank == :A && view.both_jokers_accounted? && view.all_twos_accounted?
        return 3.0
      end

      0.0
    end

    def endgame_control_then_orphan(cards, combo, view)
      return 0.0 unless view.table_empty?
      return 0.0 unless combo.type == :single
      return 0.0 unless view.my_card_count - cards.size == 1
      return 35.0 if unbeatable_single?(cards.first, view)

      0.0
    end

    def fragile_black_joker_penalty(cards, combo, view)
      return 0.0 unless combo.type == :single
      return 0.0 unless cards.first.black_joker?
      return 0.0 if view.red_joker_accounted?
      return 0.0 if cards.size >= view.my_card_count

      -42.0
    end

    def hand_without(hand, cards)
      remaining = hand.dup
      cards.each do |card|
        index = remaining.index(card)
        raise ArgumentError, "Carta assente dalla mano: #{card}" if index.nil?

        remaining.delete_at(index)
      end
      remaining
    end

    def long_straight_bonus(combo, view)
      return 0.0 unless view.table_empty?
      return 0.0 unless combo.type == :straight
      return combo.length * 0.8 if combo.length < 6

      12.0 + (combo.length - 5) * 2.0
    end

    def only_complete_sets?(hand)
      return false if hand.any?(&:joker?)

      hand.group_by(&:rank).all? { |_rank, group| [2, 3, 4].include?(group.size) }
    end

    def pair_vs_short_hands(combo, view)
      return 0.0 unless view.table_empty?
      return 0.0 unless view.all_active_opponents_have_at_most?(1)
      return 0.0 unless %i[pair triple].include?(combo.type)
      return 0.0 if combo.cards.first.rank == :"2"

      40.0 + combo.length * 2.0
    end

    # Passa per conservare la carta forte, solo con mano larga e senza avversari quasi usciti.
    def prefer_pass?(cards, view)
      return false if view.table_empty?
      return false if cards.size >= view.my_card_count
      return false if view.my_card_count < 8
      return false if view.active_opponents.any? { |opponent| opponent.card_count <= 3 }

      ceiling_burn?(cards)
    end

    def pressing_bonus(combo, view)
      return 0.0 unless view.table_empty?
      return 0.0 unless view.active_opponents.any? { |opponent| opponent.card_count == 1 }

      case combo.type
      when :bomb, :straight_flush
        15.0
      when :pair, :triple
        view.all_active_opponents_have_at_most?(1) ? 0.0 : 8.0
      when :single
        unbeatable_single?(combo.cards.first, view) ? 18.0 : (combo.value || 0) * 0.3
      else
        5.0
      end
    end

    def safe_control_lead(cards, combo, view)
      return 0.0 unless view.table_empty?
      return 0.0 unless combo.type == :single
      return 0.0 unless unbeatable_single?(cards.first, view)

      remaining = view.my_card_count - 1
      return 25.0 if remaining.positive? && remaining <= 4

      10.0
    end

    def set_break_penalty(cards, combo, view)
      return 0.0 unless %i[single pair triple].include?(combo.type)

      groups = view.hand.group_by(&:rank)
      played = cards.reject(&:joker?).group_by(&:rank)
      penalty = 0.0

      played.each do |rank, played_cards|
        in_hand = groups.fetch(rank, []).size
        played_count = played_cards.size
        next if played_count >= in_hand

        penalty += case in_hand
                   when 4 then -55.0
                   when 3 then played_count == 1 ? -45.0 : -30.0
                   when 2 then -26.0
                   else 0.0
                   end
      end

      penalty
    end

    def straight_break_penalty(cards, combo, view)
      return 0.0 if %i[straight straight_flush].include?(combo.type)

      before_length, before_top = best_straight_in(view.hand)
      return 0.0 if before_length < Combination::MIN_STRAIGHT_LENGTH

      after_length, = best_straight_in(hand_without(view.hand, cards))
      return 0.0 if after_length >= before_length

      lost = before_length - after_length
      height_bonus = [before_top - Card::NORMAL_ORDER.index(:"10"), 0].max * 1.5
      -(lost * 11.0 + height_bonus)
    end

    def structure_break_penalty(cards, combo, view)
      return 0.0 if cards.size >= view.my_card_count

      set_break_penalty(cards, combo, view) + straight_break_penalty(cards, combo, view)
    end

    # [lunghezza, valore alto] della scala più lunga (a parità, la più alta) in +hand+; [0, 0] se non c'è.
    # Calcolato sulle sequenze di valori invece che enumerando tutte le giocate: molto più veloce.
    def best_straight_in(hand)
      best = [0, 0]
      %i[high low].each do |mode|
        values = hand.reject(&:joker?).map { |card| card.straight_value(mode) }.uniq.sort
        MoveGenerator.runs(values).each do |run|
          candidate = [run.size, high_value(run.last, mode)]
          best = candidate if (candidate <=> best) == 1
        end
      end
      best
    end

    # Converte il valore di una scala in ordine :low nel corrispondente valore in ordine :high.
    def high_value(value, mode)
      return value if mode == :high

      Card::HIGH_STRAIGHT_ORDER.index(Card::LOW_STRAIGHT_ORDER[value])
    end

    def unbeatable_single?(card, view)
      return true if card.red_joker?
      return true if card.black_joker? && view.red_joker_accounted?

      unknown_cards_beating_single(card, view).empty?
    end

    def unknown_cards_beating_single(card, view)
      view.unknown_cards.select do |other|
        Combination.new([other]).beats?(Combination.new([card]))
      end
    end
  end
end
