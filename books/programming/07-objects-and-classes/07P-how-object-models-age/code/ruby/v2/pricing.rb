module Pricing
  def self.quote(cents, percent)
    unless cents.is_a?(Integer) && percent.is_a?(Integer) &&
           (0..1_000_000).cover?(cents) && (0..100).cover?(percent)
      raise RangeError, 'amount or percentage exceeds contract'
    end
    (cents * (100 - percent) + 99).div(100)
  end
end
