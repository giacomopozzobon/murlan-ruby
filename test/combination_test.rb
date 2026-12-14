require_relative "test_helper"

class CombinationTest < Minitest::Test
  def test_recognises_basic_types
    assert_equal :single, combo("9S").type
    assert_equal :pair, combo("7S", "7H").type
    assert_equal :triple, combo("4S", "4H", "4D").type
    assert_equal :bomb, combo("4S", "4H", "4D", "4C").type
    assert_equal :straight, combo("3S", "4H", "5D", "6C", "7S").type
    assert_equal :straight_flush, combo("5H", "6H", "7H", "8H", "9H").type
  end

  def test_jokers_only_as_single
    assert combo("BJ").valid?
    refute combo("BJ", "RJ").valid?
    refute combo("BJ", "7S").valid?
  end

  def test_pair_must_share_rank
    refute combo("7S", "8H").valid?
  end

  def test_straight_needs_five_cards
    refute combo("3S", "4H", "5D", "6C").valid?
  end

  def test_ace_works_low_and_high
    assert combo("AS", "2H", "3D", "4C", "5S").valid?
    assert combo("10S", "JH", "QD", "KC", "AS").valid?
  end

  def test_ace_cannot_wrap_around
    refute combo("JS", "QH", "KD", "AC", "2S").valid?
    refute combo("QS", "KH", "AD", "2C", "3S").valid?
  end

  def test_straight_beats_only_same_length_and_higher_top
    assert combo("4S", "5H", "6D", "7C", "8S").beats?(combo("3S", "4H", "5D", "6C", "7S"))
    refute combo("4S", "5H", "6D", "7C", "8S", "9H").beats?(combo("3S", "4H", "5D", "6C", "7S"))
  end

  def test_pairs_and_singles_compare_by_value
    assert combo("8S", "8H").beats?(combo("7S", "7H"))
    refute combo("7S", "7H").beats?(combo("8S", "8H"))
    refute combo("8S", "8H").beats?(combo("9S"))
  end

  def test_red_joker_is_top_single
    assert combo("RJ").beats?(combo("2S"))
    assert combo("BJ").beats?(combo("2S"))
    refute combo("2S").beats?(combo("BJ"))
  end

  def test_bomb_beats_normal_but_not_straight_flush
    assert combo("4S", "4H", "4D", "4C").beats?(combo("2S"))
    assert combo("8S", "8H", "8D", "8C").beats?(combo("4S", "4H", "4D", "4C"))
    refute combo("4S", "4H", "4D", "4C").beats?(combo("5H", "6H", "7H", "8H", "9H"))
  end

  def test_straight_flush_beats_bomb_and_nothing_normal_beats_it
    assert combo("5H", "6H", "7H", "8H", "9H").beats?(combo("4S", "4H", "4D", "4C"))
    refute combo("2S").beats?(combo("4S", "4H", "4D", "4C"))
    refute combo("5S", "6S", "7S", "8S", "9S").beats?(combo("5H", "6H", "7H", "8H", "9H"))
  end
end
