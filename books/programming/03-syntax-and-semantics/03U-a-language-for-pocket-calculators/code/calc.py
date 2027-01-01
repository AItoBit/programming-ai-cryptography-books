"""Regex lexing, recursive descent, and a tree interpreter for natural arithmetic."""
from dataclasses import dataclass
import argparse
import re

TOKEN = re.compile(r"(?P<int>[0-9]+)|(?P<op>[+*()])|(?P<space>[ \t\r\n]+)")
LIMIT = 400
DEPTH = 64


class Invalid(ValueError):
    def __init__(self, message, position):
        super().__init__(f"{message} at character {position}")
        self.position = position


def lex(source):
    i = 0
    tokens = []
    while i < len(source):
        m = TOKEN.match(source, i)
        if m is None:
            raise Invalid("unexpected character",i)
        if m.lastgroup != "space":
            if len(tokens) >= LIMIT:
                raise Invalid("too many tokens",i)
            if m.lastgroup == "int" and len(m[0]) > 9:
                raise Invalid("literal exceeds nine digits",i)
            tokens.append((m[0],i))
        i = m.end()
    tokens.append(("",len(source)))
    return tokens


@dataclass(frozen=True)
class Bin:
    op: str
    left: object
    right: object


class Parser:
    def __init__(self, tokens):
        self.tokens = tokens
        self.index = 0

    def take(self, value):
        if self.tokens[self.index][0] == value:
            self.index += 1
            return True
        return False

    def chain(self, part, op, depth):
        value = part(depth)
        while self.take(op):
            value = Bin(op,value,part(depth))
        return value

    def expression(self, depth):
        return self.chain(self.term,"+",depth)

    def term(self, depth):
        return self.chain(self.factor,"*",depth)

    def factor(self, depth):
        token,i = self.tokens[self.index]
        if self.take("("):
            if depth >= DEPTH:
                raise Invalid("nesting limit",i)
            tree = self.expression(depth+1)
            if not self.take(")"):
                raise Invalid("expected closing parenthesis",self.tokens[self.index][1])
            return tree
        if token and "0" <= token[0] <= "9":
            self.index += 1
            return int(token)
        raise Invalid("expected integer or parenthesis",i)


def parse(text):
    parser = Parser(lex(text))
    root = parser.expression(0)
    if parser.tokens[parser.index][0] != "":
        raise Invalid("trailing token",parser.tokens[parser.index][1])
    return root


def show(t):
    if isinstance(t,int):
        return str(t)
    return f"({t.op} {show(t.left)} {show(t.right)})"


def value(t):
    if isinstance(t,int):
        return t
    a,b = value(t.left),value(t.right)
    return a+b if t.op=="+" else a*b


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("expression")
    args=p.parse_args()
    try:
        t=parse(args.expression)
    except Invalid as e:
        p.exit(2,f"{e}\n")
    print(show(t))
    print(value(t))


if __name__=="__main__":
    main()
