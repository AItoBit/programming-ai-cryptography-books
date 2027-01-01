module Pricing
  def self.quote(cents, percent, rounding = 'floor')
    unless cents.is_a?(Integer) && percent.is_a?(Integer) &&
           (0..1_000_000).cover?(cents) && (0..100).cover?(percent)
      raise RangeError, 'amount or percentage exceeds contract'
    end
    scaled = cents * (100 - percent)
    case rounding
    when 'floor' then scaled.div(100)
    when 'ceil' then (scaled + 99).div(100)
    else raise RangeError, 'unknown rounding policy'
    end
  end
end
