require File.expand_path(ARGV.fetch(0))
begin
  puts Pricing.quote(Integer(ARGV.fetch(1)), Integer(ARGV.fetch(2)))
rescue RangeError
  puts 'domain-error'
end
