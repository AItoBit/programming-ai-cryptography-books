import ast
import json
from pathlib import Path
import random
import unittest

from calc import Invalid,lex,parse,show,value

ROOT=Path(__file__).resolve().parents[1]


def independent(node):
    if isinstance(node,ast.Constant) and isinstance(node.value,int):
        return str(node.value),node.value
    if isinstance(node,ast.BinOp):
        x,a=independent(node.left); y,b=independent(node.right)
        if isinstance(node.op,ast.Add):
            return f"(+ {x} {y})",a+b
        if isinstance(node.op,ast.Mult):
            return f"(* {x} {y})",a*b
    raise AssertionError(ast.dump(node))


def generated(rng,depth):
    if not depth or rng.random()<0.3:
        return str(rng.randrange(100))
    parts=[generated(rng,depth-1) for _ in range(rng.randrange(2,5))]
    joined=parts[0]
    for part in parts[1:]:
        joined+=rng.choice(["+", " + ", "*", " * "])+part
    return "("+joined+")" if rng.random()<0.55 else joined


class CalculatorTests(unittest.TestCase):
    def test_explicit_corpus(self):
        for item in json.loads((ROOT/"data/examples.json").read_text()):
            with self.subTest(item["source"]):
                if "error" in item:
                    with self.assertRaises(Invalid) as raised:
                        parse(item["source"])
                    self.assertEqual(raised.exception.position,item["error"])
                else:
                    t=parse(item["source"])
                    self.assertEqual((show(t),value(t)),(item["tree"],item["answer"]))

    def test_lex_positions(self):
        self.assertEqual(lex("12 +\t2"),[("12",0),("+",3),("2",5),("",6)])
        with self.assertRaisesRegex(Invalid,"character 5"):
            lex("12 + ٣")

    def test_generated_tree_and_value(self):
        rng=random.Random(20270101)
        for i in range(600):
            src=generated(rng,3)
            t=parse(src)
            self.assertEqual((show(t),value(t)),independent(ast.parse(src,mode="eval").body),(i,src))

    def test_bounds(self):
        self.assertEqual(value(parse("("*64+"1"+")"*64)),1)
        for src in ["("*65+"1"+")"*65,"1"+"+1"*200,"1"*10]:
            with self.assertRaises(Invalid):
                parse(src)


if __name__=="__main__":
    unittest.main()
