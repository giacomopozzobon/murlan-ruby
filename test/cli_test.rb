require_relative "test_helper"

class CliTest < Minitest::Test
  def run_cli(input_lines, seed: 3)
    output = StringIO.new
    cli = Murlan::Cli.new(
      input: StringIO.new(input_lines.map { |line| "#{line}\n" }.join),
      output: output,
      random: Random.new(seed),
      clear_screen: false,
      pause: 0
    )
    exit_status = begin
      cli.run
      :finished
    rescue SystemExit => e
      e.status
    end
    [exit_status, output.string]
  end

  def test_quit_during_a_hand_prints_the_table
    status, out = run_cli(["Tu", "2", "esci"])

    assert_equal 0, status
    assert_includes out, "MURLAN — tavolo CLI"
    assert_includes out, "Partita interrotta."
    assert_includes out, "Turno:"
  end

  def test_invalid_player_count_is_asked_again
    _status, out = run_cli(["Tu", "7", "1", "2", "esci"])

    assert_equal 2, out.scan("Scegli 2, 3 o 4.").size
  end

  def test_illegal_index_is_rejected_without_crashing
    _status, out = run_cli(["Tu", "2", "99", "esci"], seed: 11)

    assert_includes out, "Indici fuori intervallo"
  end

  def test_help_and_unknown_command
    _status, out = run_cli(["Tu", "2", "aiuto", "blabla", "esci"])

    assert_includes out, "suggerimento"
    assert_includes out, "Comando non riconosciuto"
  end
end
