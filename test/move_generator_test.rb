require_relative "test_helper"

class MoveGeneratorTest < Minitest::Test
  def generate(codes, table: nil)
    Murlan::MoveGenerator.legal(cards(*codes), table && combo(*table))
  end

  def test_finds_bombs_pairs_triples_and_straights
    plays = generate(%w[3S 3H 3D 3C 4S 5S 6S 7S 8S])

    assert plays.any? { |p| p.size == 4 && p.map(&:rank).uniq == [:"3"] }, "bomba di 3"
    assert plays.any? { |p| p.size == 3 && p.map(&:rank).uniq == [:"3"] }, "tris di 3"
    assert plays.any? { |p| p.size == 5 && p.map(&:rank).sort == %i[4 5 6 7 8].sort }, "scala 4-8"
  end

  def test_table_filters_only_beating_plays
    plays = generate(%w[4S 9H KD], table: %w[7S])

    assert_equal [[card("9H")], [card("KD")]], plays
  end

  def test_straights_do_not_include_jokers
    plays = generate(%w[3S 4S 5S 6S 7S BJ RJ])

    refute plays.any? { |p| p.any?(&:joker?) && p.size > 1 }
  end

  def test_ace_low_straight_is_generated
    plays = generate(%w[AS 2H 3D 4C 5S])

    assert plays.any? { |p| p.size == 5 }
  end

  def test_generated_plays_are_valid_and_unique
    random_hands.each do |hand|
      plays = Murlan::MoveGenerator.all(hand)

      assert plays.all? { |p| Murlan::Combination.new(p).valid? }, "giocata non valida generata"
      keys = plays.map { |p| p.map { |c| [c.rank, c.suit] }.sort }
      assert_equal keys.size, keys.uniq.size, "giocate duplicate"
    end
  end

  def test_legal_matches_reference_filter
    random_hands.each do |hand|
      all = Murlan::MoveGenerator.all(hand)
      tables = [nil] + all.sample(6, random: Random.new(hand.size)).map { |p| Murlan::Combination.new(p) }

      tables.each do |table|
        expected = all.select do |p|
          combo = Murlan::Combination.new(p)
          combo.valid? && (table.nil? || combo.beats?(table))
        end

        assert_equal expected, Murlan::MoveGenerator.legal(hand, table), "tavolo #{table&.cards.inspect}"
      end
    end
  end

  def test_full_ace_run_is_generated_once
    run = cards(*%w[2S 3S 4S 5S 6S 7S 8S 9S 10S JS QS KS AS])
    plays = Murlan::MoveGenerator.all(run)
    full = plays.select { |p| p.size == 13 }

    assert_equal 1, full.size
  end

  private

  # Mani piccole e fisse (seme casuale ma ripetibile): veloci e riproducibili.
  def random_hands
    rng = Random.new(2026)
    deck = Murlan::Deck.new.cards

    Array.new(40) { deck.sample(rng.rand(3..12), random: rng) }
  end
end
