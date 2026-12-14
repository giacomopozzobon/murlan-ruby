require_relative "test_helper"

class CardTest < Minitest::Test
  def test_normal_order_puts_twos_and_jokers_on_top
    assert card("3S") < card("4S")
    assert card("AS") < card("2S")
    assert card("2S") < card("BJ")
    assert card("BJ") < card("RJ")
  end

  def test_to_s_uses_symbols_and_italian_joker_names
    assert_equal "10♥", card("10H").to_s
    assert_equal "Jolly nero", card("BJ").to_s
  end

  def test_straight_value_low_and_high_ace
    assert_equal 0, card("AS").straight_value(:low)
    assert_equal 12, card("AS").straight_value(:high)
    assert_nil card("RJ").straight_value(:high)
  end

  def test_rejects_unknown_rank_and_suit
    assert_raises(ArgumentError) { Murlan::Card.new(:"1", :spades) }
    assert_raises(ArgumentError) { Murlan::Card.new(:"3", :stars) }
  end
end
