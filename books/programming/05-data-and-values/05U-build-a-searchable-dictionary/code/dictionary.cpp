#include <algorithm>
#include <array>
#include <chrono>
#include <fstream>
#include <iostream>
#include <memory>
#include <memory_resource>
#include <stdexcept>
#include <string>
#include <string_view>
#include <unordered_set>
#include <vector>

using Words = std::vector<std::string>;
using Clock = std::chrono::steady_clock;
class Counter : public std::pmr::memory_resource {
    void* do_allocate(std::size_t n,std::size_t align) override {
        auto* p=std::pmr::new_delete_resource()->allocate(n,align);
        live+=n;
        return p;
    }
    void do_deallocate(void* p,std::size_t n,std::size_t align) override {
        live-=n;
        std::pmr::new_delete_resource()->deallocate(p,n,align);
    }
    bool do_is_equal(const std::pmr::memory_resource& x) const noexcept override { return this==&x; }
public:
    std::size_t live=0;
};

class Index {
public:
    virtual ~Index()=default;
    virtual bool has(std::string_view key) const=0;
    virtual Words prefix(std::string_view key) const=0;
};

class Sorted final : public Index {
    std::pmr::vector<std::pmr::string> entries;
    auto bound(std::string_view key) const {
        return std::lower_bound(entries.begin(),entries.end(),key,
            [](const auto& word,std::string_view value){return std::string_view(word)<value;});
    }
public:
    Sorted(const Words& words,Counter* r):entries(r) {
        entries.reserve(words.size());
        for (const auto& w:words) entries.emplace_back(w);
        std::sort(entries.begin(),entries.end());
    }
    bool has(std::string_view key) const override {
        const auto i=bound(key);
        return i!=entries.end() && std::string_view(*i)==key;
    }
    Words prefix(std::string_view key) const override {
        Words out;
        for (auto i=bound(key);i!=entries.end() && std::string_view(*i).starts_with(key);++i)
            out.emplace_back(*i);
        return out;
    }
};

class Hash final : public Index {
    struct TextHash {
        using is_transparent=void;
        std::size_t operator()(std::string_view s) const { return std::hash<std::string_view>{}(s); }
    };
    std::pmr::unordered_set<std::pmr::string,TextHash,std::equal_to<>> entries;
public:
    Hash(const Words& words,Counter* r):entries(r) {
        entries.reserve(words.size());
        for (const auto& w:words) entries.emplace(w);
    }
    bool has(std::string_view key) const override { return entries.contains(key); }
    Words prefix(std::string_view key) const override {
        Words out;
        for (const auto& w:entries) if (std::string_view(w).starts_with(key)) out.emplace_back(w);
        std::sort(out.begin(),out.end());
        return out;
    }
};

class Trie final : public Index {
    struct Node { std::array<int,26> edge{}; bool terminal=false; };
    std::pmr::vector<Node> nodes;
    int seek(std::string_view key) const {
        int i=0;
        for (char c:key) {
            i=nodes[i].edge[c-'a'];
            if (i==0) return -1;
        }
        return i;
    }
    void walk(int i,std::string& word,Words& out) const {
        if (nodes[i].terminal) out.push_back(word);
        for (int j=0;j<26;++j) if (const int next=nodes[i].edge[j]) {
            word.push_back(static_cast<char>('a'+j));
            walk(next,word,out);
            word.pop_back();
        }
    }
public:
    Trie(const Words& words,Counter* r):nodes(r) {
        nodes.emplace_back();
        for (const auto& word:words) {
            int i=0;
            for (char c:word) {
                int next=nodes[i].edge[c-'a'];
                if (next==0) {
                    next=static_cast<int>(nodes.size());
                    nodes[i].edge[c-'a']=next;
                    nodes.emplace_back();
                }
                i=next;
            }
            nodes[i].terminal=true;
        }
    }
    bool has(std::string_view key) const override { const int i=seek(key); return i>=0 && nodes[i].terminal; }
    Words prefix(std::string_view key) const override {
        Words out;
        if (const int i=seek(key); i>=0) { std::string word(key); walk(i,word,out); }
        return out;
    }
};

Words read(const std::string& path,bool allowEmpty=false) {
    std::ifstream in(path);
    if (!in) throw std::runtime_error("cannot open "+path);
    Words values;
    for (std::string s;std::getline(in,s);) {
        if ((!allowEmpty && s.empty()) || s.size()>32 ||
           !std::all_of(s.begin(),s.end(),[](char c){return c>='a' && c<='z';}))
            throw std::runtime_error("expected at most 32 lowercase ASCII letters");
        values.push_back(s);
    }
    return values;
}

int run(int argc,char** argv) {
    if (argc!=6) return 2;
    auto words=read(argv[1]);
    std::sort(words.begin(),words.end());
    words.erase(std::unique(words.begin(),words.end()),words.end());
    const auto queries=read(argv[2],true), prefixes=read(argv[3],true);
    const std::string mode=argv[4], operation=argv[5];
    Counter memory;
    std::unique_ptr<Index> index;
    if (mode=="sorted") index=std::make_unique<Sorted>(words,&memory);
    else if (mode=="hash") index=std::make_unique<Hash>(words,&memory);
    else if (mode=="trie") index=std::make_unique<Trie>(words,&memory);
    else return 2;
    if (operation=="check") {
        for (const auto& q:queries) std::cout<<index->has(q)<<'\n';
        for (const auto& p:prefixes) {
            for (const auto& w:index->prefix(p)) std::cout<<w<<',';
            std::cout<<'\n';
        }
    } else if (operation=="bench") {
        for (int run=1;run<=7;++run) {
            std::size_t hits=0, matches=0;
            auto start=Clock::now();
            for (const auto& q:queries) hits+=index->has(q);
            auto split=Clock::now();
            for (const auto& p:prefixes) matches+=index->prefix(p).size();
            auto end=Clock::now();
            std::cout<<mode<<','<<run<<','<<memory.live<<','
                <<std::chrono::duration_cast<std::chrono::nanoseconds>(split-start).count()<<','
                <<std::chrono::duration_cast<std::chrono::nanoseconds>(end-split).count()<<','
                <<hits<<','<<matches<<'\n';
        }
    } else return 2;
    return 0;
}


int main(int argc,char** argv) {
    try { return run(argc,argv); }
    catch (const std::exception& failure) {
        std::cerr << failure.what() << '\n';
        return 2;
    }
}
