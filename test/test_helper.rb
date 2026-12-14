# Minitest carica i plugin di tutte le gemme installate (es. Rails in altre Ruby): qui non servono.
ENV["MT_NO_PLUGINS"] ||= "1"

require "minitest/autorun"
require "stringio"
require_relative "../lib/murlan"

module CardHelpers
  SUITS = { "S" => :spades, "H" => :hearts, "D" => :diamonds, "C" => :clubs }.freeze

  # "3S", "10H", "AD", "BJ" (jolly nero), "RJ" (jolly rosso)
  def card(code)
    return Murlan::Card.black_joker if code == "BJ"
    return Murlan::Card.red_joker if code == "RJ"

    Murlan::Card.new(code[0..-2].to_sym, SUITS.fetch(code[-1]))
  end

  def cards(*codes)
    codes.map { |code| card(code) }
  end

  def combo(*codes)
    Murlan::Combination.new(cards(*codes))
  end
end

Minitest::Test.include(CardHelpers)
