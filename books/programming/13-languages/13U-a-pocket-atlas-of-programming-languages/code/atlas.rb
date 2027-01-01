commands = %w[bytes points breaks digits present]
unless ARGV.length == 1 && commands.include?(ARGV[0])
  warn "usage error"
  exit 64
end

data = STDIN.binmode.read.force_encoding(Encoding::UTF_8)
case ARGV.first
when "bytes"
  puts data.bytesize
when "points"
  puts data.length
when "breaks"
  puts data.count("\n")
when "digits"
  puts data.count("0-9")
when "present"
  exit(data.empty? ? 1 : 0)
end
