def put_id(n : Int32) : String
  raise ArgumentError.new("id range") unless 0 <= n <= 65535
  String.new(Bytes[(n >> 8).to_u8, (n & 255).to_u8])
end
def put_text(s : String) : String
  raise ArgumentError.new("label width") if s.bytesize > 16
  raise ArgumentError.new("label ASCII") unless s.bytes.all? { |b| b <= 127 }
  String.new(Bytes[s.bytesize.to_u8]) + s
end
macro serializer(spec)
  {% if spec == "id:u16,label:text" %}
    def encode(id : Int32, label : String) : String
      put_id(id) + put_text(label)
    end
  {% elsif spec == "label:text,id:u16" %}
    def encode(id : Int32, label : String) : String
      put_text(label) + put_id(id)
    end
  {% else %}
    {% raise "unsupported schema" %}
  {% end %}
end
serializer("id:u16,label:text")
def must_reject(n : Int32, s : String)
  begin
    encode(n,s)
  rescue ArgumentError
    return
  end
  raise "accepted invalid row"
end
puts "build=1"
[0,1,255,256,65535].each do |n|
  ["","A","Hello,:","zz"].each do |s|
    puts "#{n},#{s.bytesize},#{encode(n,s).bytes.map { |b| b.to_s(16).rjust(2,'0') }.join}"
  end
end
must_reject(-1,"A")
must_reject(65536,"A")
must_reject(0,"abcdefghijklmnopq")
must_reject(1,"é")
