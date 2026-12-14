require_relative "test_helper"

class GameTest < Minitest::Test
  def build(hands, starter: 0)
    players = hands.map.with_index do |codes, i|
      Murlan::Player.new("P#{i}").tap { |player| player.receive(cards(*codes)) }
    end
    Murlan::Game.new(players, starter: starter)
  end

  def test_deal_splits_all_cards_and_starts_with_three_of_spades
    game = Murlan::Game.start(%w[A B C D], random: Random.new(7))

    assert_equal 54, game.players.sum(&:card_count)
    assert_equal [13, 13, 14, 14], game.players.map(&:card_count).sort
    assert game.current_player.holds?(card("3S"))
  end

  def test_first_play_must_contain_three_of_spades
    game = Murlan::Game.start(%w[A B C], random: Random.new(3))
    starter_hand = game.current_player.hand
    other = starter_hand.reject { |c| c == card("3S") }.first

    assert_match(/3♠/, game.illegal_reason([other]))
    assert game.legal_plays.all? { |play| play.include?(card("3S")) }
  end

  def test_cannot_pass_on_empty_table
    game = build([%w[3S 4S], %w[5D 6D], %w[7C 8C]])

    assert_raises(Murlan::Game::IllegalMove) { game.pass! }
  end

  def test_last_card_ends_hand_and_ranks_remaining_player
    game = build([%w[3S], %w[4H 5H]])

    event = game.play!(cards("3S"))

    assert_equal 1, event[:place]
    assert event[:hand_over]
    assert_equal %w[P0 P1], game.ranking.map(&:name)
  end

  def test_round_ends_after_everyone_else_passes_and_winner_leads
    game = build([%w[3S 4S], %w[5D 6D], %w[7C 8C]])

    game.play!(cards("3S"))
    game.pass!
    assert_equal card("3S"), game.table.cards.first # un solo passaggio: il giro è ancora aperto
    assert_equal 1, game.round

    game.pass!
    assert_nil game.table
    assert_equal "P0", game.current_player.name
    assert_equal 2, game.round
  end

  def test_finished_player_does_not_block_the_round
    game = build([%w[3S], %w[4H 9D], %w[5C 6C]])

    game.play!(cards("3S"))  # P0 finisce; resta leader del giro
    game.pass!               # P1 passa
    game.pass!               # P2 passa: tutti gli attivi hanno passato

    assert_equal "P1", game.current_player.name
    assert_nil game.table
  end

  def test_legal_play_must_beat_table
    game = build([%w[3S 4S], %w[3H 9D], %w[7C 8C]])
    game.play!(cards("3S"))

    assert_match(/non può battere/, game.illegal_reason(cards("3H")))
    assert_nil game.illegal_reason(cards("9D"))
  end

  def test_view_hides_opponent_hands_but_counts_cards
    game = build([%w[3S 4S], %w[5D 9D], %w[7C 8C]])
    view = game.view_for(game.players.first)

    assert_equal 2, view.my_card_count
    assert_equal [2, 2], view.opponents.map(&:card_count)
    assert view.unknown_cards.size > 0
  end
end
