require "optparse"

# A bit hacky to couple to internal implementation details of OptionParser, namely
# the private visit method and the @stack instance variable
class OptionParser
  def summarize_without(switches_to_skip = [])
    skip_switches_long = _to_skip_hash(switches_to_skip, :long)
    skip_switches_short = _to_skip_hash(switches_to_skip, :short)

    to = []
    width = @summary_width || 1
    max = width - 1
    indent = @summary_indent || ""

    visit(:summarize, skip_switches_short, skip_switches_long, width, max, indent) do |line|
      line = "#{line}\n" unless line.end_with?("\n")

      to << line
    end

    to
  end

  private

  def _to_skip_hash(to_skip, switch_type)
    h = {}

    @stack.each do |list|
      list.send(switch_type).each_value do |switch|
        switch_text = switch.send(switch_type)

        next unless switch_text
        next unless to_skip.include?(switch.switch_name)

        switch_text.each { h[it] = true }
      end
    end

    h
  end
end
