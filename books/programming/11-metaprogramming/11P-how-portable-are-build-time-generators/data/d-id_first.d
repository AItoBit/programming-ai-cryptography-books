import std.format : format;
import std.stdio : writeln;

string putId(int n) {
    if(n<0 || n>65535) throw new Exception("id range");
    return [cast(char)(n>>8),cast(char)(n&255)].idup;
}
string putText(string s) {
    if(s.length>16) throw new Exception("label width");
    foreach(c;s) if(c>127) throw new Exception("label ASCII");
    return cast(char)s.length ~ s;
}
string render(string spec) pure {
    switch(spec) {
        case "id:u16,label:text": return "string encode(int id,string label){return putId(id) ~ putText(label);}";
        case "label:text,id:u16": return "string encode(int id,string label){return putText(label) ~ putId(id);}";
        default: return "";
    }
}
enum source = render("id:u16,label:text");
static assert(source.length>0,"unsupported schema");
mixin(source);

void mustReject(int id,string label) {
    try { encode(id,label); }
    catch(Exception e) { return; }
    throw new Exception("accepted invalid row");
}
void main() {
    writeln("build=1");
    foreach(n;[0,1,255,256,65535]) foreach(s;["","A","Hello,:","zz"]) {
        string hex;
        foreach(c;encode(n,s)) hex~=format("%02x",cast(ubyte)c);
        writeln(n,",",s.length,",",hex);
    }
    mustReject(-1,"A");
    mustReject(65536,"A");
    mustReject(0,"abcdefghijklmnopq");
    mustReject(1,"é");
}
