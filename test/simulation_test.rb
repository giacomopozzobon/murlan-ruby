require_relative "test_helper"

# Partite complete solo CPU: verificano che finiscano sempre, senza carte perse né mosse illegali.
class SimulationTest < Minitest::Test
  MAX_TURNS = 3000

  def play_hand(seed, names)
    game = Murlan::Game.start(names, random: Random.new(seed))
    turns = 0

    until game.finished?
      cards = Murlan::Cpu.new(game.current_player).choose(game)
      if cards.nil?
        game.pass!
      else
        assert_nil game.illegal_reason(cards), "mossa legale attesa (seed #{seed})"
        game.play!(cards)
      end

      turns += 1
      flunk "partita non terminata (seed #{seed})" if turns > MAX_TURNS
    end

    game
  end

  def test_cpu_hands_always_finish_and_keep_all_cards
    [[%w[A B C D], 3], [%w[A B C], 5], [%w[A B], 9]].each do |names, seeds|
      (1..seeds).each do |seed|
        game = play_hand(seed, names)

        assert_equal names.size, game.ranking.size, "classifica completa (seed #{seed})"
        assert_equal 54, game.history.size + game.players.sum(&:card_count), "carte conservate (seed #{seed})"
      end
    end
  end
end
